import 'package:flutter/material.dart';

import 'screens/splash_screen.dart';
import 'services/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(KtmConnectApp(state: AppState()));
}

class KtmConnectApp extends StatelessWidget {
  const KtmConnectApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KTM Connect',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: SplashScreen(state: state),
    );
  }
}
