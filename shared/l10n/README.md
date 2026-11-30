# l10n

Spanish UI strings of monni. Every user-facing string goes through
`lib/arb/app_es.arb`; `flutter gen-l10n` turns it into `AppLocalizations`.

Spanish (`es`) is the only locale. Colombian regional data (`es_CO`) is not
needed yet: amounts use `MoneyFormat` from `core` (see below).

## Generated code

`lib/src/generated/` is gitignored. Create it after cloning and after every
ARB change:

```bash
dart run melos run gen
```

`flutter run` also regenerates it. `flutter pub get` does not, because this
package is a workspace member. CI runs `melos run gen` before analyze and test.

## Usage

```dart
import 'package:l10n/l10n.dart';

Text(context.l10n.homeScreenTitle);
```

The app registers `AppLocalizations.localizationsDelegates` and
`AppLocalizations.supportedLocales` in its `MaterialApp`. A widget test that
renders localized text does the same. Outside a widget,
`lookupAppLocalizations(const Locale('es'))` gives the same strings.

`design_system` never depends on this package: its components take plain
`String` parameters and the caller passes `context.l10n.x`.

## Keys

`<area><Screen><Element>` in lowerCamelCase.

- Area: the feature without `monni_` (`home`, `transactions`, `budget`,
  `recurring`, `categories`, `settings`), `shell` (bottom nav and the "+"),
  `app` (app-wide, like the title) or `common`.
- `common...` only when two or more features show the same text
  (`commonSave`).
- Examples: `transactionsNewScreenTitle`, `shellNavHome`.
- Every key has an `@key` entry with a `description` saying where the text
  appears. Generation fails without it.

`test/arb_test.dart` checks the convention, that no message is empty and that
every key has a description.

## Plurals, dates and amounts

Plurals use ICU syntax with an `int` placeholder:

```json
"transactionsListCount": "{count, plural, =0{Sin movimientos} =1{1 movimiento} other{{count} movimientos}}",
"@transactionsListCount": {
  "description": "Number of transactions in the list.",
  "placeholders": { "count": { "type": "int" } }
}
```

Dates use a `DateTime` placeholder with an intl `format`, for example
`yMMMMd` gives "30 de noviembre de 2026". Months are stored as `YYYY-MM`
strings: convert them to a `DateTime` before formatting.

Amounts never use a number format in the ARB. The placeholder is a `String`
and the caller passes `MoneyFormat().format(money)` from `core`, which writes
`$ 1.344.400`. intl's `es` currency format would put the symbol after the
number.
