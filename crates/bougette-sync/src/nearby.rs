//! The member's other devices on the local network: a device announces
//! itself there by mDNS while the app runs, serves the member's other
//! devices, and keeps the list of those it sees, to sync with them without
//! a server or an address to type (doc/scope.md: synchronisation en réseau
//! local).
//!
//! Only the member's own devices look for each other: they announce under
//! a service name derived from the member's identifier (`service`), so
//! other people's devices on the network neither see nor answer them. The
//! name is a hash, which doesn't reveal the identifier. Nothing leaves the
//! local network.
//!
//! A server announces itself the same way, under a name derived from its
//! own identifier (`server_service`): a device at home whose stored
//! address no longer answers finds it there (`find_server`).

use std::collections::BTreeSet;
use std::sync::{Arc, Mutex};
use std::time::Duration;

use bougette_store::Store;
use bougette_store::crypto::{hex, sha256};
use iroh::{Endpoint, EndpointAddr, EndpointId};
use iroh_mdns_address_lookup::{DiscoveryEvent, MdnsAddressLookup};
// `StreamExt` adds `.next()` to streams, as `Iterator` does to iterators.
use n0_future::StreamExt;
use tokio::task::JoinHandle;

use crate::net::{self, OwnDevices};
use crate::{Summary, SyncError, lock};

/// The mDNS service name of `member`'s devices: `bg` and 12 hexadecimal
/// digits of a hash of the identifier. Short: a service name has at most
/// 15 characters (RFC 6335).
pub fn service(member: &str) -> String {
    let hash = sha256(&[b"bougette nearby", member.as_bytes()]);
    format!("bg{}", &hex(&hash)[..12])
}

/// The mDNS service name of the server `server`: `bs` and 12 hexadecimal
/// digits of a hash of its identifier, so only devices that know the
/// server look for it.
pub fn server_service(server: &EndpointId) -> String {
    let hash = sha256(&[b"bougette server", server.as_bytes()]);
    format!("bs{}", &hex(&hash)[..12])
}

/// Announces the server `endpoint` on the local network, as long as the
/// returned value lives: its devices at home find it by its identifier
/// even after its addresses change (another port, another IP).
pub fn announce_server(endpoint: &Endpoint) -> Result<MdnsAddressLookup, SyncError> {
    let mdns = MdnsAddressLookup::builder()
        .service_name(server_service(&endpoint.id()))
        .build(endpoint.id())
        .map_err(|error| SyncError::Network(error.to_string()))?;
    // Added to the endpoint, which hands it its addresses to announce, and
    // announces them again when they change.
    endpoint
        .address_lookup()
        .map_err(|error| SyncError::Network(error.to_string()))?
        .add(mdns.clone());
    Ok(mdns)
}

/// Looks for the server `server` on the local network for up to `wait`,
/// without announcing anything: its current addresses, if it answers.
pub async fn find_server(
    endpoint: &Endpoint,
    server: EndpointId,
    wait: Duration,
) -> Option<EndpointAddr> {
    let mdns = MdnsAddressLookup::builder()
        .service_name(server_service(&server))
        .advertise(false)
        .build(endpoint.id())
        .ok()?;
    let mut events = mdns.subscribe().await;
    // `timeout` gives up on the inner future after `wait`; `.ok()?` turns
    // giving up into `None`.
    tokio::time::timeout(wait, async {
        while let Some(event) = events.next().await {
            if let DiscoveryEvent::Discovered { endpoint_info, .. } = event
                && endpoint_info.endpoint_id == server
            {
                return Some(endpoint_info.into_endpoint_addr());
            }
        }
        None
    })
    .await
    .ok()?
}

/// This device on the local network, until dropped: it announces itself,
/// serves the member's other devices, and follows which are present.
pub struct Nearby {
    endpoint: Endpoint,
    /// The member's devices seen and not gone since.
    found: Arc<Mutex<BTreeSet<EndpointId>>>,
    // The background tasks: stopped when this is dropped (`Drop` below).
    tasks: Vec<JoinHandle<()>>,
}

impl Nearby {
    /// Starts announcing and serving, for `store`'s member. Needs a tokio
    /// runtime, which runs the background tasks.
    pub async fn start(store: Arc<Mutex<Store>>) -> Result<Nearby, SyncError> {
        // One statement each: the lock is released at the `;`.
        let key = net::secret_key(&mut lock(&store))?;
        let member = lock(&store).member()?;
        let endpoint = net::endpoint(key, 0).await?;
        let mdns = MdnsAddressLookup::builder()
            .service_name(service(&member))
            .build(endpoint.id())
            .map_err(|error| SyncError::Network(error.to_string()))?;
        // The endpoint also uses it to find a device's addresses by its
        // identifier, when connecting to it.
        endpoint
            .address_lookup()
            .map_err(|error| SyncError::Network(error.to_string()))?
            .add(mdns.clone());
        let found = Arc::new(Mutex::new(BTreeSet::new()));
        // Subscribed now: only what is seen from now on is reported.
        let mut events = mdns.subscribe().await;
        let seen = Arc::clone(&found);
        let watch = tokio::spawn(async move {
            // Keeps the lookup alive as long as the task runs.
            let _mdns = mdns;
            while let Some(event) = events.next().await {
                // `lock` returns a guard; a poisoned lock still holds a
                // valid set (see `crate::lock`).
                let mut seen = seen.lock().unwrap_or_else(|e| e.into_inner());
                match event {
                    DiscoveryEvent::Discovered { endpoint_info, .. } => {
                        seen.insert(endpoint_info.endpoint_id);
                    }
                    DiscoveryEvent::Expired { endpoint_id } => {
                        seen.remove(&endpoint_id);
                    }
                    // `#[non_exhaustive]`: later versions may add events.
                    _ => {}
                }
            }
        });
        let responder = Arc::new(OwnDevices { store, member });
        let serve = tokio::spawn(net::serve(endpoint.clone(), responder, |_| {}));
        Ok(Nearby {
            endpoint,
            found,
            tasks: vec![watch, serve],
        })
    }

    /// The member's devices present on the local network; if none yet,
    /// waits up to `wait` for one to appear.
    pub async fn devices(&self, wait: Duration) -> Vec<EndpointId> {
        let step = Duration::from_millis(250);
        let mut waited = Duration::ZERO;
        loop {
            let found: Vec<EndpointId> = self
                .found
                .lock()
                .unwrap_or_else(|e| e.into_inner())
                .iter()
                .copied()
                .collect();
            if !found.is_empty() || waited >= wait {
                return found;
            }
            tokio::time::sleep(step).await;
            waited += step;
        }
    }

    /// Syncs with each device present (waiting up to `wait` for one);
    /// returns the totals. A device that fails is skipped: it may have
    /// just left.
    pub async fn sync(&self, store: &Mutex<Store>, wait: Duration) -> Summary {
        let mut total = Summary {
            sent: 0,
            received: 0,
        };
        for device in self.devices(wait).await {
            // Its addresses come from the mDNS lookup.
            if let Ok(summary) =
                net::sync_with(&self.endpoint, store, EndpointAddr::new(device)).await
            {
                total.sent += summary.sent;
                total.received += summary.received;
            }
        }
        total
    }
}

impl Drop for Nearby {
    /// Stops announcing and serving: like a destructor, run when the
    /// value goes out of scope.
    fn drop(&mut self) {
        for task in &self.tasks {
            task.abort();
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use bougette_core::budget::Budget;
    use bougette_core::money::Currency;

    #[test]
    fn a_members_devices_share_a_short_service_name() {
        assert_eq!(service("alice"), service("alice"));
        assert_ne!(service("alice"), service("bob"));
        assert_eq!(service("alice").len(), 14);
        let server = iroh::SecretKey::generate().public();
        assert_eq!(server_service(&server).len(), 14);
        assert_ne!(server_service(&server), service(&server.to_string()));
    }

    /// A device finds its server on the local network by its identifier.
    /// Not run by default, like the test below (no network in a sandbox).
    #[tokio::test(flavor = "multi_thread")]
    #[ignore]
    async fn a_device_finds_its_server_by_its_identifier() {
        let server = net::endpoint(iroh::SecretKey::generate(), 0).await.unwrap();
        let _announced = announce_server(&server).unwrap();
        let device = net::endpoint(iroh::SecretKey::generate(), 0).await.unwrap();
        let found = find_server(&device, server.id(), Duration::from_secs(10))
            .await
            .unwrap();
        assert_eq!(found.id, server.id());
        assert!(found.ip_addrs().count() > 0);
    }

    /// Two devices of one member find each other and sync, by multicast
    /// on this machine's network. Not run by default: a build sandbox has
    /// no network for it (`cargo test -- --ignored` to run it).
    #[tokio::test(flavor = "multi_thread")]
    #[ignore]
    async fn two_devices_of_a_member_find_each_other_and_sync() {
        let mut phone = Store::open_in_memory().unwrap();
        let budget = phone.create(Budget::new("Home", Currency::EUR)).unwrap();
        let mut laptop = Store::open_in_memory().unwrap();
        laptop
            .adopt_identity(phone.identity_seed().unwrap())
            .unwrap();
        let phone = Arc::new(Mutex::new(phone));
        let laptop = Arc::new(Mutex::new(laptop));
        let _phone_nearby = Nearby::start(Arc::clone(&phone)).await.unwrap();
        let laptop_nearby = Nearby::start(Arc::clone(&laptop)).await.unwrap();
        let summary = laptop_nearby.sync(&laptop, Duration::from_secs(10)).await;
        assert!(summary.received > 0);
        assert_eq!(
            lock(&laptop).load(budget.id).unwrap().map(|b| b.name),
            Some("Home".to_string())
        );
    }
}
