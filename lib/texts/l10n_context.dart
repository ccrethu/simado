import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';

/// `context.l10n`: the texts in the language of the person looking.
extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
