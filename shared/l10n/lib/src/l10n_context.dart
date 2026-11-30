import 'package:flutter/widgets.dart';
import 'package:l10n/src/generated/app_localizations.dart';

/// Short access to the UI strings: `context.l10n.homeScreenTitle`.
extension L10nContext on BuildContext {
  /// The [AppLocalizations] of this context. Needs the app's
  /// `localizationsDelegates` (see `AppLocalizations.localizationsDelegates`).
  AppLocalizations get l10n => AppLocalizations.of(this);
}
