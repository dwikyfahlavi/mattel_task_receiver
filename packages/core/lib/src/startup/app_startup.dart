import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../config/app_config.dart';
import '../time/app_clock.dart';

/// The minimum done before the first frame (doc 18): binding and the
/// Indonesian and English date symbols. Everything else is lazy.
abstract final class AppStartup {
  static Future<void> initialize(AppEnvironment environment) async {
    WidgetsFlutterBinding.ensureInitialized();
    if (environment != AppEnvironment.current) {
      // main_<env>.dart and --flavor must agree, otherwise the app would talk
      // to another backend than its flavor says.
      throw StateError(
        'Entry point is ${environment.name} but the flavor is ${AppEnvironment.current.name}. '
        'Run with --flavor ${environment.name} -t lib/main_${environment.name}.dart.',
      );
    }
    for (final locale in JakartaTime.locales) {
      await initializeDateFormatting(locale);
    }
  }
}
