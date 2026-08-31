import 'package:final_project_app/firebase_options.dart';
import 'package:final_project_app/screens/splash_screen.dart';
import 'package:final_project_app/services/auth_service.dart';
import 'package:final_project_app/services/call_log_service.dart';
import 'package:final_project_app/services/presence_service.dart';
import 'package:final_project_app/services/settings_service.dart';
import 'package:final_project_app/services/storage_service.dart';
import 'package:final_project_app/utils/app_theme.dart';
import 'package:final_project_app/utils/constants.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:zego_uikit/zego_uikit.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit_signaling_plugin/zego_uikit_signaling_plugin.dart';
import 'package:zego_zimkit/zego_zimkit.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Settings are read before the first frame so the app opens straight into
  // the user's chosen theme instead of flashing the wrong one.
  final settings = await SettingsService.load();

  await _initRealtimeSdk();

  final authService = AuthService();
  final presenceService = PresenceService(authService)..start();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        Provider.value(value: authService),
        Provider.value(value: presenceService),
        Provider(create: (_) => CallLogService()),
        Provider(create: (_) => StorageService()),
      ],
      child: const MyApp(),
    ),
  );
}

/// Boots the Zego chat/call SDK.
///
/// Skipped entirely when credentials are missing so the app still opens; the
/// UI shows an explanatory banner instead of failing on a blank screen.
Future<void> _initRealtimeSdk() async {
  if (!AppConstants.isZegoConfigured) {
    debugPrint(AppConstants.zegoNotConfigured);
    return;
  }

  await ZIMKit().init(
    appID: AppConstants.zegoAppID,
    appSign: AppConstants.zegoAppSign,
  );

  ZegoUIKitPrebuiltCallInvitationService().setNavigatorKey(navigatorKey);

  await ZegoUIKit().initLog();
  ZegoUIKitPrebuiltCallInvitationService().useSystemCallingUI([
    ZegoUIKitSignalingPlugin(),
  ]);
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<SettingsService>().themeMode;

    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: AppConstants.appName,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: const SplashScreen(),
    );
  }
}
