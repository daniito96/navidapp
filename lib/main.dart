import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// 1. IMPORTAMOS LA PANTALLA DE LOGIN
import 'package:navidapp_family/screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mini Party',

      // 2. MEJORA VISUAL: Fondo negro puro para que combine con el candado
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),
      ),

      // 3. AQUÍ ESTÁ EL CAMBIO IMPORTANTE:
      // Arrancamos con el Login en vez de la selección de equipos
      home: const LoginScreen(),
    );
  }
}
