import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/booking_service.dart';
import 'theme.dart';
import 'widgets/brochure.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    MyApp(auth: FirebaseAuthService(), bookings: FirestoreBookingService()),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.auth, required this.bookings});

  final AuthService auth;
  final BookingService bookings;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aahwanam Elite Grand',
      debugShowCheckedModeBanner: false,
      theme: buildBrochureTheme(),
      home: StreamBuilder<AppUser?>(
        stream: auth.userChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const BrochureScaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final user = snapshot.data;
          if (user == null) return LoginScreen(auth: auth);
          return HomeScreen(user: user, auth: auth, bookings: bookings);
        },
      ),
    );
  }
}
