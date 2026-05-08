import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Para HapticFeedback
import 'package:firebase_database/firebase_database.dart';
// 1. IMPORTACIONES NUEVAS
import 'package:confetti/confetti.dart';
import 'package:audioplayers/audioplayers.dart';

class SafeScreen extends StatefulWidget {
  final String teamId;
  const SafeScreen({super.key, required this.teamId});

  @override
  State<SafeScreen> createState() => _SafeScreenState();
}

class _SafeScreenState extends State<SafeScreen> {
  // 2. CONTROLADOR DE CONFETI
  late ConfettiController _confettiController;

  double _currentValue = 0;
  late int _secretNumber;
  String _feedbackText = "Desliza para buscar...";
  Color _feedbackColor = Colors.grey;
  bool _isUnlocked = false;

  @override
  void initState() {
    super.initState();
    // Inicializamos confeti
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );

    // Generamos número secreto entre 10 y 90
    _secretNumber = Random().nextInt(81) + 10;
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  // FUNCIÓN SONIDO ERROR
  void _playFartSound() async {
    final player = AudioPlayer();
    try {
      await player.play(AssetSource('sonidos/peo_efecto.wav'));
    } catch (e) {
      debugPrint("Error audio: $e");
    }
  }

  void _onSliderChanged(double value) {
    setState(() {
      _currentValue = value;
    });

    final int valInt = value.toInt();
    final int difference = (valInt - _secretNumber).abs();

    // Lógica de "Frío / Caliente" y Vibración
    if (difference == 0) {
      // ✅ ENCONTRADO
      if (!_isUnlocked) {
        HapticFeedback.heavyImpact(); // Vibración fuerte
        setState(() {
          _feedbackText = "¡CLACK! 🔓";
          _feedbackColor = Colors.greenAccent;
          _isUnlocked = true;
        });
      }
    } else if (difference <= 5) {
      // 🔥 MUY CERCA
      HapticFeedback.selectionClick();
      setState(() {
        _feedbackText = "Hirviendo... 🔥";
        _feedbackColor = Colors.orange;
        _isUnlocked = false;
      });
    } else if (difference <= 15) {
      // ☀️ CERCA
      setState(() {
        _feedbackText = "Tibio...";
        _feedbackColor = Colors.yellow;
        _isUnlocked = false;
      });
    } else {
      // ❄️ LEJOS
      setState(() {
        _feedbackText = "Frío ❄️";
        _feedbackColor = Colors.blueGrey;
        _isUnlocked = false;
      });
    }
  }

  void _tryToOpen() async {
    final ref = FirebaseDatabase.instance.ref('teams/${widget.teamId}');

    // Doble chequeo por seguridad
    if ((_currentValue.toInt() - _secretNumber).abs() == 0) {
      // ✅ GANÓ: Confeti y Nivel
      _confettiController.play();

      await ref.update({'current_level': ServerValue.increment(1)});
      if (mounted) _showResult(true);
    } else {
      // ❌ FALLÓ: Sonido y Quitar Vida
      _playFartSound();
      HapticFeedback.vibrate();

      await ref.update({'lives': ServerValue.increment(-1)});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("¡La cerradura no cede! (-1 Vida) 💨"),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _showResult(bool success) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("¡CERRADURA ABIERTA! 🔓"),
        content: const Text("Avanza al siguiente nivel."),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text("CONTINUAR"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey[900],
      appBar: AppBar(
        title: const Text("Caja Fuerte 🔐"),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      // 3. USAMOS STACK
      body: Stack(
        children: [
          // A. CONTENIDO DEL JUEGO
          Padding(
            padding: const EdgeInsets.all(30.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Círculo visual de la caja fuerte
                Container(
                  height: 200,
                  width: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _isUnlocked ? Colors.greenAccent : Colors.grey,
                      width: 8,
                    ),
                    color: Colors.black26,
                  ),
                  child: Center(
                    child: Text(
                      _isUnlocked ? "${_currentValue.toInt()}" : "?",
                      style: TextStyle(
                        fontSize: 80,
                        fontWeight: FontWeight.bold,
                        color: _isUnlocked
                            ? Colors.greenAccent
                            : Colors.white24,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                Text(
                  _feedbackText,
                  style: TextStyle(
                    fontSize: 28,
                    color: _feedbackColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),
                const Text(
                  "Desliza la barra suavemente para buscar la combinación",
                  style: TextStyle(color: Colors.white54, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),

                // EL SLIDER MAGICO
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 20,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 15,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 30,
                    ),
                  ),
                  child: Slider(
                    value: _currentValue,
                    min: 0,
                    max: 100,
                    activeColor: _feedbackColor,
                    inactiveColor: Colors.black45,
                    onChanged: _onSliderChanged,
                  ),
                ),

                const Spacer(),

                // BOTÓN DE ABRIR
                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton.icon(
                    onPressed: _isUnlocked ? _tryToOpen : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.greenAccent,
                      foregroundColor: Colors.black,
                      disabledBackgroundColor: Colors.white10,
                      disabledForegroundColor: Colors.white30,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    icon: Icon(_isUnlocked ? Icons.lock_open : Icons.lock),
                    label: Text(
                      _isUnlocked ? "ABRIR CAJA" : "BLOQUEADO",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),

          // B. CONFETI (Arriba de todo)
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                Colors.green,
                Colors.blue,
                Colors.pink,
                Colors.orange,
                Colors.purple,
              ],
              numberOfParticles: 50,
              gravity: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
