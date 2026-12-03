/// Route of the new fixed expense screen. `app` registers it.
const String recurringNewRoute = '/recurring/new';

/// Path pattern of the edit screen; `app` registers it and reads `id`.
const String recurringEditPath = '/recurring/:id/edit';

/// Route that edits the fixed expense [id], e.g. `/recurring/abc/edit`.
String recurringEditRoute(String id) =>
    '/recurring/${Uri.encodeComponent(id)}/edit';
