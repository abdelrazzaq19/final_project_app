import 'package:flutter/material.dart';

class AppConstants {
  static const String appName = 'Flutter Chat';
  static const String appVersion = '1.0.0';

  /// Zego credentials from https://console.zegocloud.com/.
  ///
  /// Preferred: pass them at build time so they stay out of source control.
  ///   flutter run --dart-define=ZEGO_APP_ID=123 --dart-define=ZEGO_APP_SIGN=abc
  /// Otherwise paste them into [_localAppID] / [_localAppSign] below.
  static const int _envAppID = int.fromEnvironment('ZEGO_APP_ID');
  static const String _envAppSign = String.fromEnvironment('ZEGO_APP_SIGN');

  static const int _localAppID = 0;
  static const String _localAppSign = '';

  static const int zegoAppID = _envAppID != 0 ? _envAppID : _localAppID;
  static const String zegoAppSign = _envAppSign.length > 0
      ? _envAppSign
      : _localAppSign;

  /// Chat and calling are backed by Zego; without credentials those features
  /// cannot connect, so the UI degrades instead of failing silently.
  static bool get isZegoConfigured => zegoAppID != 0 && zegoAppSign.isNotEmpty;

  static const Color primaryColor = Color(0xFF6C63FF);
  static const Color secondaryColor = Color(0xFF22C55E);
  static const Color accentColor = Color(0xFFFF6584);
  static const Color backgroundColor = Color(0xFFF6F6FB);
  static const Color cardColor = Colors.white;
  static const Color textPrimaryColor = Color(0xFF212121);
  static const Color textSecondaryColor = Color(0xFF757575);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6C63FF), Color(0xFF8E7BFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  static const double paddingExtraLarge = 32.0;

  static const double borderRadiusSmall = 10.0;
  static const double borderRadiusMedium = 16.0;
  static const double borderRadiusLarge = 24.0;
  static const double borderRadiusCircular = 50.0;

  static const String usersCollection = 'users';
  static const String callsCollection = 'calls';

  static const int minPasswordLength = 6;
  static const int maxNameLength = 50;
  static const int maxBioLength = 160;

  static const String networkError =
      'Network error, Please check your connection';
  static const String unknownError =
      'Something went wrong, Please try again later';
  static const String emailInvalid = 'Please enter a valid email address';
  static const String passwordShort =
      'Password must be at least 6 characters';
  static const String fieldsEmpty = 'Please fill in all fields';
  static const String zegoNotConfigured =
      'Chat and calls are unavailable: Zego credentials are not set. '
      'Add ZEGO_APP_ID and ZEGO_APP_SIGN to enable them.';

  static const String loginSuccess = 'Login successful!';
  static const String signupSuccess = 'Account created successfully!';
  static const String logoutSuccess = 'Logged out successfully!';

  static const String defaultAvatar =
      'https://ui-avatars.com/api/?background=6C63FF&color=fff&name=';

  static const bool enableVideoCall = true;
  static const bool enableVoiceCall = true;
  static const bool enableScreenShare = false;
  static const bool enableChat = true;
}

String getUserAvatar(String name) {
  return '${AppConstants.defaultAvatar}${Uri.encodeComponent(name)}';
}

/// Compact "time ago" label used in lists (chats, calls, last seen).
String formatTimeStamp(DateTime dateTime) {
  final now = DateTime.now();
  final difference = now.difference(dateTime);

  if (difference.isNegative) return 'Just now';

  if (difference.inMinutes < 1) return 'Just now';
  if (difference.inHours < 1) return '${difference.inMinutes}m ago';
  if (difference.inDays < 1) return '${difference.inHours}h ago';
  if (difference.inDays == 1) return 'Yesterday';
  if (difference.inDays < 7) return '${difference.inDays}d ago';

  return '${_two(dateTime.day)}/${_two(dateTime.month)}/${dateTime.year}';
}

/// Longer form used on profile and call-detail screens.
String formatFullTimeStamp(DateTime dateTime) {
  return '${_two(dateTime.day)}/${_two(dateTime.month)}/${dateTime.year} '
      '${_two(dateTime.hour)}:${_two(dateTime.minute)}';
}

String formatDuration(Duration duration) {
  if (duration.inHours > 0) {
    return '${duration.inHours}:${_two(duration.inMinutes % 60)}'
        ':${_two(duration.inSeconds % 60)}';
  }
  return '${_two(duration.inMinutes)}:${_two(duration.inSeconds % 60)}';
}

String _two(int value) => value.toString().padLeft(2, '0');
