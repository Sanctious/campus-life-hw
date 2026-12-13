import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../data/providers.dart';

/// Whether the app is currently locked (SCR_Sup_06).
final lockControllerProvider = StateNotifierProvider<LockController, bool>(
  (ref) => LockController(ref),
);

class LockController extends StateNotifier<bool> {
  LockController(this._ref) : super(_ref.read(settingsProvider).lockEnabled);

  final Ref _ref;
  DateTime? _backgroundSince;

  bool get _enabled {
    final s = _ref.read(settingsProvider);
    return s.lockEnabled && s.pinHash != null;
  }

  void unlock() => state = false;

  void lockNow() {
    if (_enabled) state = true;
  }

  void onBackground() => _backgroundSince ??= DateTime.now();

  /// Re-locks only after a real absence, so the image/file pickers and the
  /// share sheet (which also background the app) don't trigger the lock.
  void onForeground() {
    final since = _backgroundSince;
    _backgroundSince = null;
    if (since != null && DateTime.now().difference(since) > AppDefaults.relockAfter) {
      lockNow();
    }
  }
}

/// True once the splash finished opening the DB and scheduling reminders.
final bootedProvider = StateProvider<bool>((ref) => false);
