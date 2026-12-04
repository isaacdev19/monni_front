/// Route of the transactions tab.
const String transactionsRoute = '/transactions';

/// Route of the register-transaction screen.
const String newTransactionRoute = '/transactions/new';

/// Path pattern of the edit-transaction screen; `app` registers it and
/// reads `id`.
const String transactionEditPath = '/transactions/:id/edit';

/// Route that edits the transaction [id], e.g. `/transactions/abc/edit`.
String transactionEditRoute(String id) =>
    '/transactions/${Uri.encodeComponent(id)}/edit';
