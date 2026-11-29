//! Transactions: money that actually came in or went out.

use jiff::civil::Date;

use crate::id::{LineId, MemberId, PotId, TransactionId};
use crate::line::Kind;
use crate::money::Money;

/// One amount that actually came in or went out on a given date
/// (GLOSSARY.md: Transaction).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Transaction {
    pub id: TransactionId,
    pub date: Date,
    pub kind: Kind,
    /// Positive in the direction of `kind`. A negative cost is a refund:
    /// it lowers what was spent (doc/scope.md).
    pub amount: Money,
    /// Required: every transaction belongs to a category.
    pub category: String,
    /// Optional: the line this transaction realises, if it was planned.
    pub line: Option<LineId>,
    /// Optional: the pot this transaction puts money into or is paid from.
    pub pot: Option<PotMove>,
    /// Free text, e.g. "Engie, November".
    pub note: String,
    /// In a shared budget, the member who paid with their own money
    /// (GLOSSARY.md: Payer): an income paid by a member is their
    /// contribution, a cost paid by a member is an advance. `None`: the
    /// budget's joint money.
    pub payer: Option<MemberId>,
    /// In a shared budget, the member a cost was paid to, e.g. paying back
    /// their advances (GLOSSARY.md: Settlement). With a payer too, it is a
    /// payment from one member to the other (`is_direct_settlement`).
    pub payee: Option<MemberId>,
}

/// How a transaction moves money for a pot. Both are costs of the budget.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PotMove {
    /// An allocation: the money leaves the month's budget for the pot
    /// (GLOSSARY.md: Allocation). It counts as a cost of the month.
    Into(PotId),
    /// Spending paid from the pot, e.g. buying the bike: it lowers the
    /// pot's balance and does not count against the month's plan.
    PaidFrom(PotId),
}

impl Transaction {
    /// A payment from one member (the payer) straight to another (the
    /// payee), recorded in the shared budget to even out what each put
    /// in. The budget's money isn't involved: it shows only in the two
    /// members' personal budgets, as a cost and an income.
    pub fn is_direct_settlement(&self) -> bool {
        self.payer.is_some() && self.payee.is_some()
    }

    /// A new transaction with a fresh identifier, no pot and no note.
    pub fn new(
        date: Date,
        kind: Kind,
        amount: Money,
        category: impl Into<String>,
        line: Option<LineId>,
    ) -> Transaction {
        Transaction {
            id: TransactionId::new(),
            date,
            kind,
            amount,
            category: category.into(),
            line,
            pot: None,
            // `String::new()` is an empty string.
            note: String::new(),
            payer: None,
            payee: None,
        }
    }
}
