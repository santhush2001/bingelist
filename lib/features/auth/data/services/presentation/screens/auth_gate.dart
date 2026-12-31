import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:bingelist/features/auth/data/services/auth_service.dart';
import 'package:bingelist/features/main/presentation/screens/main_screen.dart';
import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';

import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        unawaited(
          context.read<WatchlistProvider>().setAuthenticatedUser(user?.uid),
        );

        return user == null ? const LoginScreen() : const MainScreen();
      },
    );
  }
}
