import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme.dart';
import 'auth/auth_state.dart';
import 'auth/app_router.dart';
import 'state/app_state.dart';

void main() {
  debugPrint('MAIN DART IS RUNNING');

  final auth = AuthState();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(create: (_) => AppState()),
      ],
      child: NutriWiseApp(router: AppRouter(auth)),
    ),
  );
}

class NutriWiseApp extends StatelessWidget {
  final AppRouter router;
  const NutriWiseApp({super.key, required this.router});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NutriWise',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      initialRoute: '/login',
      onGenerateRoute: router.generate,
    );
  }
}
