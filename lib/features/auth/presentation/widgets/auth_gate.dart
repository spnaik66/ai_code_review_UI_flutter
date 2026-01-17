import 'package:cyberpunk/features/auth/data/auth_service.dart';
import 'package:cyberpunk/features/auth/presentation/pages/login_screen.dart';
import 'package:cyberpunk/features/kanban/presentation/pages/kanban_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService().authStateChanges,
      builder: (context, snapshot) {
        // Checking initial state
        if (snapshot.connectionState == ConnectionState.waiting) {
           // We can render a splash screen or loading spinner here
           return const Scaffold(
             body: Center(child: CircularProgressIndicator()),
           );
        }

        if (snapshot.hasData) {
          return const KanbanScreen();
        }

        return const LoginScreen();
      },
    );
  }
}
