import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/data/services/presentation/screens/auth_gate.dart';
import '../features/main/presentation/screens/providers/watchlist_provider.dart';

class BingeListApp extends StatelessWidget {
  const BingeListApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => WatchlistProvider(),
      child: MaterialApp(
        title: 'BingeList',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const AuthGate(),
      ),
    );
  }
}
