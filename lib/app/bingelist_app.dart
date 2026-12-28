import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/main/presentation/screens/main_screen.dart';

class BingeListApp extends StatelessWidget {
  const BingeListApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BingeList',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const MainScreen(),
    );
  }
}
