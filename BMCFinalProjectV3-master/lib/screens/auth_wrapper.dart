// Part 1: Imports
import 'package:ecommerce_app/screens/home_screen.dart';
import 'package:ecommerce_app/screens/login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Part 2: Widget Definition
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    print('🔄 AuthWrapper building...');

    // 1. We use a StreamBuilder to listen for auth changes
    return StreamBuilder<User?>(
      // 2. This is the stream from Firebase
      stream: FirebaseAuth.instance.authStateChanges(),

      // 3. The builder runs every time the auth state changes
      builder: (context, snapshot) {
        print('📊 Auth Stream - Connection: ${snapshot.connectionState}');
        print('📊 Auth Stream - HasData: ${snapshot.hasData}');
        print('📊 Auth Stream - Data: ${snapshot.data}');
        print('📊 Auth Stream - Error: ${snapshot.error}');

        // 4. If the snapshot is still loading, show a spinner
        if (snapshot.connectionState == ConnectionState.waiting) {
          print('⏳ Showing loading spinner...');
          return const Scaffold(
            backgroundColor: Colors.greenAccent, // Match your theme
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  SizedBox(height: 20),
                  Text(
                    'Loading...',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          );
        }

        // 5. If the snapshot has data, a user is logged in
        if (snapshot.hasData) {
          print('✅ User logged in, navigating to HomeScreen');
          return const HomeScreen(); // Show the home screen
        }

        // 6. If the snapshot has no data, no user is logged in
        print('🚪 No user, navigating to LoginScreen');
        return const LoginScreen(); // Show the login screen
      },
    );
  }
}