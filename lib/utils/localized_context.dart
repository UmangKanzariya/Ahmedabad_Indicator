import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../core/app_translations.dart';
import '../providers/transit_provider.dart';

/// Watches [TransitProvider.isGujarati] when a provider is mounted above [context],
/// safely falling back to [AppTranslations.isGujarati] in standalone widget tests.
bool watchIsGujarati(BuildContext context) {
  try {
    return context.select<TransitProvider, bool>((p) => p.isGujarati);
  } catch (_) {
    return AppTranslations.isGujarati;
  }
}
