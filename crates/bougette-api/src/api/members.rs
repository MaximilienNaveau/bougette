//! Members, the server and recovery, for the app: the same operations as
//! the command-line client (`bougette_sync::client`), worded by the app.

use bougette_core::id::BudgetId;
use std::collections::HashMap;

use bougette_store::crypto::RECOVERY_COST;
use bougette_store::{Event, Role};
use bougette_sync::Summary;
use bougette_sync::client::Client;

use std::sync::{Arc, PoisonError};
use std::time::Duration;

use bougette_sync::client::failed;
use bougette_sync::nearby::Nearby;

use super::{App, local_time, stored};

/// The server this device joined.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ServerInfo {
    pub address: String,
    pub username: String,
}

/// What a sync did: changes sent, and new changes received.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SyncSummary {
    pub sent: u32,
    pub received: u32,
}

/// What a member may do in a budget (GLOSSARY.md: Role).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MemberRole {
    Admin,
    Editor,
    Reader,
}

/// A member of a budget.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MemberRow {
    pub id: String,
    /// Their display name, once they've written it.
    pub name: Option<String>,
    pub role: MemberRole,
    /// Whether it's the member using this device.
    pub me: bool,
}

/// What a notification is about (doc/scope.md: Notifications internes).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum NoticeKind {
    /// An amount this member wrote was overwritten by `who`.
    AmountChanged,
    /// `who` joined the budget.
    Joined,
    /// `who` left the budget, or was removed from it.
    Left,
    /// This member's role is now `role`.
    RoleChanged,
    /// This member was removed from the budget.
    Removed,
    /// `who` archived the budget: read only.
    Archived,
    /// `who` brought the budget back from the archive.
    Unarchived,
    /// `who` deleted the budget for good.
    Deleted,
}

/// A notification as the app shows it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NoticeRow {
    pub kind: NoticeKind,
    /// The budget's name, empty if this device can no longer read it.
    pub budget: String,
    pub currency: String,
    /// `2026-11-24T14:05`, where the user is.
    pub time: String,
    /// The member it is about: their name, or the start of their
    /// identifier. Empty for a role change or a removal.
    pub who: String,
    /// For a changed amount: the line's name, or the transaction's
    /// category and date; the amount before and after, in cents.
    pub subject: String,
    pub before: i64,
    pub after: i64,
    /// For a role change, the new role.
    pub role: Option<MemberRole>,
    pub read: bool,
}

/// A QR code: `size` × `size` squares, row by row, `true` for dark.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct QrMatrix {
    pub size: u32,
    pub dark: Vec<bool>,
}

/// `text` as a QR code, to show a device code or an invitation for
/// another device to scan.
pub fn qr_code(text: String) -> Result<QrMatrix, String> {
    let code = qrcode::QrCode::new(text.as_bytes()).map_err(|error| error.to_string())?;
    Ok(QrMatrix {
        size: u32::try_from(code.width()).unwrap_or(0),
        dark: code
            .to_colors()
            .into_iter()
            .map(|color| color == qrcode::Color::Dark)
            .collect(),
    })
}

/// The text of the QR code in a camera frame, if one can be read: a
/// greyscale image `width` × `height`, row by row, each row `stride`
/// bytes long (a camera may pad its rows). On Android, the frame's
/// brightness plane (Y).
pub fn decode_qr(width: u32, height: u32, stride: u32, luma: Vec<u8>) -> Option<String> {
    let (width, height, stride) = (width as usize, height as usize, stride as usize);
    if stride < width || luma.len() < stride * height.saturating_sub(1) + width {
        return None; // not the frame described
    }
    let mut image =
        rqrr::PreparedImage::prepare_from_greyscale(width, height, |x, y| luma[y * stride + x]);
    // The first grid that decodes; a frame usually has one.
    image
        .detect_grids()
        .into_iter()
        .find_map(|grid| grid.decode().ok().map(|(_, text)| text))
}

impl App {
    /// The notifications, latest first.
    pub fn notifications(&self) -> Result<Vec<NoticeRow>, String> {
        let store = self.lock();
        let notifications = store.notifications().map_err(stored)?;
        // Each budget's name and currency, looked up once.
        let mut budgets: HashMap<String, (String, String)> = HashMap::new();
        let mut rows = Vec::new();
        for notification in notifications {
            if !budgets.contains_key(&notification.budget) {
                let found = match notification.budget.parse() {
                    Ok(id) => store.load(BudgetId(id)).map_err(stored)?,
                    Err(_) => None,
                };
                let (name, currency) = found.map_or((String::new(), "EUR".to_string()), |b| {
                    (b.name.clone(), b.currency().code().to_string())
                });
                budgets.insert(notification.budget.clone(), (name, currency));
            }
            let (budget, currency) = budgets[&notification.budget].clone();
            let (kind, subject, before, after, role) = match notification.event {
                Event::AmountChanged {
                    subject,
                    before,
                    after,
                } => (NoticeKind::AmountChanged, subject, before, after, None),
                Event::Joined => (NoticeKind::Joined, String::new(), 0, 0, None),
                Event::Left => (NoticeKind::Left, String::new(), 0, 0, None),
                Event::RoleChanged(role) => (
                    NoticeKind::RoleChanged,
                    String::new(),
                    0,
                    0,
                    Some(member_role(role)),
                ),
                Event::Removed => (NoticeKind::Removed, String::new(), 0, 0, None),
                Event::Archived => (NoticeKind::Archived, String::new(), 0, 0, None),
                Event::Unarchived => (NoticeKind::Unarchived, String::new(), 0, 0, None),
                // Its name is gone with it: kept in the notification.
                Event::Deleted(name) => (NoticeKind::Deleted, name, 0, 0, None),
            };
            // A deleted budget can't be read: named by the notification.
            let budget = if budget.is_empty() && kind == NoticeKind::Deleted {
                subject.clone()
            } else {
                budget
            };
            rows.push(NoticeRow {
                kind,
                budget,
                currency,
                time: local_time(notification.millis),
                who: notification.who,
                subject,
                before,
                after,
                role,
                read: notification.read,
            });
        }
        Ok(rows)
    }

    /// How many notifications are not read yet: the bell's counter.
    pub fn unread_notifications(&self) -> Result<u32, String> {
        let count = self.lock().unread().map_err(stored)?;
        Ok(u32::try_from(count).unwrap_or(u32::MAX))
    }

    /// Marks every notification read, once they've been shown.
    pub fn mark_notifications_read(&self) -> Result<(), String> {
        self.lock().mark_read().map_err(stored)
    }

    /// The server this device joined, if any.
    pub fn server(&self) -> Result<Option<ServerInfo>, String> {
        let store = self.lock();
        let address = store.setting("server").map_err(stored)?;
        let username = store.setting("username").map_err(stored)?;
        Ok(address.map(|address| ServerInfo {
            address,
            username: username.unwrap_or_default(),
        }))
    }

    /// How this member appears to the others, if set.
    pub fn name(&self) -> Result<Option<String>, String> {
        self.lock().setting("name").map_err(stored)
    }

    /// Sets how this member appears to the others, in every budget.
    pub fn set_name(&self, name: String) -> Result<(), String> {
        self.lock().set_name(&name).map_err(stored)
    }

    /// Joins the server at `address` with the operator's invitation, then
    /// syncs.
    pub fn join_server(
        &self,
        address: String,
        token: String,
        username: String,
    ) -> Result<SyncSummary, String> {
        self.online(async |client| client.join(&address, &token, &username).await)
            .map(summary)
    }

    /// Syncs with the server. (Not `sync`: a keyword in Dart.)
    /// Also syncs with this member's devices nearby (see `start_nearby`):
    /// without a server, waiting a few seconds for one to appear.
    pub fn sync_now(&self) -> Result<SyncSummary, String> {
        let has_server = self.server()?.is_some();
        let mut total = if has_server {
            self.online(async |client| client.sync().await)?
        } else {
            Summary {
                sent: 0,
                received: 0,
            }
        };
        let nearby = self.nearby.lock().unwrap_or_else(PoisonError::into_inner);
        match nearby.as_ref() {
            Some(nearby) => {
                let wait = Duration::from_secs(if has_server { 0 } else { 3 });
                let found = self.runtime.block_on(nearby.sync(&self.store, wait));
                total.sent += found.sent;
                total.received += found.received;
            }
            // Nowhere to sync with.
            None if !has_server => return Err("no server yet: join one first".into()),
            None => {}
        }
        Ok(summary(total))
    }

    /// Starts announcing this device on the local network and serving the
    /// member's other devices there, while the app runs; again after the
    /// device was linked to another member. Fails without a network.
    pub fn start_nearby(&self) -> Result<(), String> {
        let started = self
            .runtime
            .block_on(Nearby::start(Arc::clone(&self.store)))
            .map_err(failed)?;
        // The previous one, if any, stops when replaced (dropped).
        *self.nearby.lock().unwrap_or_else(PoisonError::into_inner) = Some(started);
        Ok(())
    }

    /// The secret code that makes a new device one of this member's.
    pub fn device_code(&self) -> Result<String, String> {
        self.online(async |client| client.device_code())
    }

    /// Makes this new device one of the member's, with a device code.
    pub fn link_device(&self, code: String) -> Result<(), String> {
        self.online(async |client| client.link(&code).await.map(|_| ()))?;
        // Now another member's device: announce it as such.
        let started = self
            .nearby
            .lock()
            .unwrap_or_else(PoisonError::into_inner)
            .is_some();
        if started {
            self.start_nearby()?;
        }
        Ok(())
    }

    /// An invitation to `budget` with `role`, valid `days` days: the text
    /// to give the newcomer.
    pub fn invite(&self, budget: String, role: MemberRole, days: u32) -> Result<String, String> {
        self.online(async |client| client.invite(&budget, store_role(role), days.into()).await)
    }

    /// Asks to join a budget with an invitation, as `username` on a server
    /// this device hasn't joined yet.
    pub fn accept(&self, invitation: String, username: Option<String>) -> Result<(), String> {
        self.online(async |client| client.accept(&invitation, username.as_deref()).await)
    }

    /// Whether a recovery phrase locks a backup on the server.
    pub fn has_recovery(&self) -> Result<bool, String> {
        Ok(self
            .lock()
            .setting("recovery-key")
            .map_err(stored)?
            .is_some())
    }

    /// Locks a backup on the server with `phrase`, or with one drawn now
    /// and returned, to write down.
    pub fn set_up_recovery(&self, phrase: Option<String>) -> Result<Option<String>, String> {
        self.online(async |client| {
            client
                .set_up_recovery(phrase.as_deref(), RECOVERY_COST)
                .await
        })
    }

    /// Gets everything back on this new device with a new invitation from
    /// the operator and the recovery phrase.
    pub fn recover(
        &self,
        address: String,
        token: String,
        username: String,
        phrase: String,
    ) -> Result<SyncSummary, String> {
        self.online(async |client| client.recover(&address, &token, &username, &phrase).await)
            .map(summary)
    }

    /// The members of `budget`, Admins first.
    pub fn members(&self, budget: String) -> Result<Vec<MemberRow>, String> {
        let id = self.load(&budget)?.id;
        let mut store = self.lock();
        let me = store.member().map_err(stored)?;
        Ok(store
            .members(id)
            .map_err(stored)?
            .into_iter()
            .map(|member| MemberRow {
                me: member.id == me,
                id: member.id,
                name: member.name,
                role: member_role(member.role),
            })
            .collect())
    }

    /// This member's role in `budget`.
    pub fn my_role(&self, budget: String) -> Result<Option<MemberRole>, String> {
        let id = budget_id(&budget)?;
        Ok(self.lock().role(id).map_err(stored)?.map(member_role))
    }

    /// Gives `member` the role `role` in `budget` (an Admin only).
    pub fn set_role(&self, budget: String, member: String, role: MemberRole) -> Result<(), String> {
        let id = budget_id(&budget)?;
        self.lock()
            .set_role(id, &member, store_role(role))
            .map_err(stored)
    }

    /// Removes `member` from `budget` (an Admin only): they keep what they
    /// had, and get nothing new.
    pub fn remove_member(&self, budget: String, member: String) -> Result<(), String> {
        let id = budget_id(&budget)?;
        self.lock().remove(id, &member).map_err(stored)
    }

    /// This member leaves `budget`.
    pub fn leave(&self, budget: String) -> Result<(), String> {
        let id = budget_id(&budget)?;
        let mut store = self.lock();
        let me = store.member().map_err(stored)?;
        store.remove(id, &me).map_err(stored)
    }

    /// Runs a network operation: opens the device's connection, runs it,
    /// closes it, waiting for all that on this thread.
    // `AsyncFnOnce`: an async closure, called once. Its argument borrows
    // the client for the time of the call only (`for<'c>` is implied).
    fn online<T>(
        &self,
        operation: impl AsyncFnOnce(&Client<'_>) -> Result<T, String>,
    ) -> Result<T, String> {
        self.runtime.block_on(async {
            let client = Client::new(&self.store).await?;
            let result = operation(&client).await;
            client.close().await;
            result
        })
    }
}

fn summary(summary: Summary) -> SyncSummary {
    // More than 4 billion changes in one sync would be a bug.
    SyncSummary {
        sent: u32::try_from(summary.sent).unwrap_or(u32::MAX),
        received: u32::try_from(summary.received).unwrap_or(u32::MAX),
    }
}

fn budget_id(text: &str) -> Result<BudgetId, String> {
    text.parse()
        .map(BudgetId)
        .map_err(|_| format!("not a budget: {text}"))
}

fn member_role(role: Role) -> MemberRole {
    match role {
        Role::Admin => MemberRole::Admin,
        Role::Editor => MemberRole::Editor,
        Role::Reader => MemberRole::Reader,
    }
}

fn store_role(role: MemberRole) -> Role {
    match role {
        MemberRole::Admin => Role::Admin,
        MemberRole::Editor => Role::Editor,
        MemberRole::Reader => Role::Reader,
    }
}

#[cfg(test)]
mod tests {
    #[test]
    fn a_qr_code_drawn_is_read_back() {
        let text = "0123456789abcdef#server@192.168.1.10:4919";
        let code = super::qr_code(text.into()).unwrap();
        // Drawn 4 pixels a square, with a white margin of 4 squares, in
        // rows padded to a stride, as a camera frame.
        let (scale, margin) = (4usize, 4usize);
        let side = (code.size as usize + 2 * margin) * scale;
        let stride = side + 16;
        let mut luma = vec![255u8; stride * side];
        for y in 0..side {
            for x in 0..side {
                let (row, column) = (y / scale, x / scale);
                let inside = (margin..margin + code.size as usize).contains(&row)
                    && (margin..margin + code.size as usize).contains(&column);
                if inside && code.dark[(row - margin) * code.size as usize + column - margin] {
                    luma[y * stride + x] = 0;
                }
            }
        }
        let side = side as u32;
        assert_eq!(
            super::decode_qr(side, side, stride as u32, luma.clone()).as_deref(),
            Some(text)
        );
        // A blank frame, or one shorter than said: nothing.
        assert_eq!(
            super::decode_qr(side, side, stride as u32, vec![255; luma.len()]),
            None
        );
        assert_eq!(
            super::decode_qr(side, side, stride as u32, vec![0; 10]),
            None
        );
    }

    #[test]
    fn a_qr_code_is_a_square_of_squares() {
        let code = super::qr_code("abc#123".into()).unwrap();
        // The smallest QR code is 21 squares wide.
        assert_eq!(code.size, 21);
        assert_eq!(code.dark.len(), 21 * 21);
        // Its corners are finder patterns: dark.
        assert!(code.dark[0] && code.dark[20]);
    }
}
