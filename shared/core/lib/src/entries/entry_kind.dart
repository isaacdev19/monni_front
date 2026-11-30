/// Whether money goes out or comes in.
///
/// Used by categories, transactions and recurring items. Amounts are always
/// positive; the kind gives the sign.
///
/// The database stores the value [name] as text (`expense`, `income`).
/// Renaming a value breaks rows already saved: add a migration first.
enum EntryKind {
  /// Money that goes out.
  expense,

  /// Money that comes in.
  income,
}
