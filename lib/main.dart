import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/target_provider.dart';
import 'screens/navigation_container.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TargetProvider()..init(),
      child: MaterialApp(
        title: 'Eltarget',
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        builder: (context, child) {
          return GestureDetector(
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            child: child,
          );
        },
        home: const NavigationContainer(),
      ),
    );
  }
}
