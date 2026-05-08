import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart'; // <--- IMPORTANTE
import 'package:navidapp_family/screens/team_selection_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _passwordController = TextEditingController();

  // LA CLAVE MAESTRA
  final String _secretPass = "HOLA26";

  // 🔊 FUNCIÓN PARA REPRODUCIR EL PEO
  void _playFartSound() async {
    final player = AudioPlayer();
    try {
      await player.setVolume(1.0);
      await player.play(AssetSource('sonidos/peo_efecto.wav'));
    } catch (e) {
      debugPrint("Error audio: $e");
    }
  }

  // 🚫 MODAL DE REGAÑO CHILENO
  void _showScoldingDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.red.shade900, // Rojo furioso
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "¡SALE PA' ALLÁ! ✋💨",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.gavel, size: 50, color: Colors.amber),
            SizedBox(height: 20),
            Text(
              "¡Les dijimos clarito que no entraran hasta que nosotros avisáramos!",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 15),
            Text(
              "¿Qué son porfiados ah? \nEsperen la señal po'.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 10,
                ),
              ),
              child: const Text(
                "YA, PERDÓN",
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _attemptLogin() {
    FocusScope.of(context).unfocus();
    String input = _passwordController.text.trim().toUpperCase();

    if (input == _secretPass) {
      // ✅ CLAVE CORRECTA
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const TeamSelectionScreen()),
      );
    } else {
      // ❌ CLAVE INCORRECTA (O VACÍA)
      _playFartSound(); // 1. Suena el peo
      _showScoldingDialog(); // 2. Sale el regaño

      _passwordController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(30.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ICONO DE CANDADO
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amber, width: 3),
                    color: Colors.white10,
                  ),
                  child: const Icon(
                    Icons.lock_outline,
                    size: 60,
                    color: Colors.amber,
                  ),
                ),

                const SizedBox(height: 30),

                const Text(
                  "ACCESO RESTRINGIDO",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  "Ingresa la clave del evento",
                  style: TextStyle(color: Colors.grey),
                ),

                const SizedBox(height: 40),

                // CAMPO DE TEXTO
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    letterSpacing: 5,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white12,
                    hintText: "CLAVE",
                    hintStyle: const TextStyle(
                      color: Colors.white30,
                      letterSpacing: 1,
                      fontSize: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: const BorderSide(color: Colors.amber),
                    ),
                    prefixIcon: const Icon(
                      Icons.vpn_key,
                      color: Colors.white54,
                    ),
                  ),
                  onSubmitted: (_) => _attemptLogin(),
                ),

                const SizedBox(height: 30),

                // BOTÓN DE INGRESAR
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _attemptLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 5,
                    ),
                    child: const Text(
                      "DESBLOQUEAR",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                const Text(
                  "Familia Quilicura 2026",
                  style: TextStyle(color: Colors.white24, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
