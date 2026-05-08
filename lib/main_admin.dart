// lib/main_admin.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/admin_screen.dart'; // <--- Importamos el Admin Panel

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const MyAdminApp());
}

class MyAdminApp extends StatelessWidget {
  const MyAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Admin NavidApp',
      // theme: ThemeData.dark(), // Tema oscuro para que se vea bien en la TV
      debugShowCheckedModeBanner: false,
      home: const AdminScreen(),
    );
  }
}
