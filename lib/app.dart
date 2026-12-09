import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'ui/home/home_shell.dart';

class StingyApp extends StatelessWidget {
  const StingyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Stingy',
      theme: AppTheme.dark,
      home: const HomeShell(),
    );
  }
}
