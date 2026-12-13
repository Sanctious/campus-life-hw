import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/l10n_ext.dart';
import 'core/router/app_router.dart';
import 'core/router/routes.dart';
import 'core/theme/app_theme.dart';
import 'data/providers.dart';
import 'features/lock/lock_controller.dart';

/// Root widget: MaterialApp.router with theme, locale, and app-level
/// listeners (lock on background, notification taps).
class CampusLifeApp extends ConsumerStatefulWidget {
  const CampusLifeApp({super.key});

  @override
  ConsumerState<CampusLifeApp> createState() => _CampusLifeAppState();
}

class _CampusLifeAppState extends ConsumerState<CampusLifeApp> {
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<String>? _taps;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => ref.read(lockControllerProvider.notifier).onBackground(),
      onShow: () => ref.read(lockControllerProvider.notifier).onForeground(),
    );
    _taps = ref.read(notificationServiceProvider).taps.listen(_openPayload);
  }

  void _openPayload(String payload) {
    final route = Routes.forPayload(payload);
    if (route == null || !ref.read(bootedProvider)) return;
    ref.read(routerProvider).push(route);
  }

  @override
  void dispose() {
    _taps?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final router = ref.watch(routerProvider);
    final persian = settings.isPersian;
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.l10n.appName,
      routerConfig: router,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.light(persian: persian),
      darkTheme: AppTheme.dark(persian: persian),
      themeMode: settings.themeMode,
      // Layouts are verified up to 1.3× text scale.
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        // No AppBar is used, so set the status-bar icon colour explicitly.
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
              .copyWith(statusBarColor: Colors.transparent),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}
