import 'dart:async';

import 'package:final_project_app/services/auth_service.dart';
import 'package:flutter/widgets.dart';

/// Keeps the signed-in user's online flag in sync with the app lifecycle.
///
/// Without this, a user who force-closes the app stays "online" forever, which
/// is the single most common complaint about home-grown chat apps.
class PresenceService with WidgetsBindingObserver {
  PresenceService(this._authService);

  final AuthService _authService;
  Timer? _heartbeat;
  bool _started = false;

  /// How often `lastSeen` is refreshed while the app is in the foreground.
  static const Duration heartbeatInterval = Duration(minutes: 2);

  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _setOnline(true);
    _heartbeat = Timer.periodic(heartbeatInterval, (_) => _setOnline(true));
  }

  void stop() {
    if (!_started) return;
    _started = false;
    _heartbeat?.cancel();
    _heartbeat = null;
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _setOnline(true);
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _setOnline(false);
    }
  }

  void _setOnline(bool isOnline) {
    final uid = _authService.currentUserId;
    if (uid == null) return;
    unawaited(_authService.updateUserOnlineStatus(uid, isOnline));
  }
}
