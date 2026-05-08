import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
// 1. IMPORTACIONES NUEVAS
import 'package:confetti/confetti.dart';
import 'package:audioplayers/audioplayers.dart';

class SniperScreen extends StatefulWidget {
  final String teamId;
  const SniperScreen({super.key, required this.teamId});

  @override
  State<SniperScreen> createState() => _SniperScreenState();
}

class _SniperScreenState extends State<SniperScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  // 2. CONTROLADOR DE CONFETI
  late ConfettiController _confettiController;

  bool _gameOver = false;

  @override
  void initState() {
    super.initState();
    // Inicializamos confeti (3 segundos)
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );

    // La barra se moverá de izquierda a derecha en 0.9 segundos
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      lowerBound: 0.0,
      upperBound: 1.0,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    _confettiController.dispose(); // Limpieza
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

  void _stopAndCheck() async {
    if (_gameOver) return;

    _controller.stop();
    setState(() => _gameOver = true);

    final value = _controller.value;
    // Zona ganadora: Entre 45% y 55%
    final bool isHit = value >= 0.45 && value <= 0.55;

    final ref = FirebaseDatabase.instance.ref('teams/${widget.teamId}');

    if (isHit) {
      // ✅ GANÓ: CONFETI + NIVEL
      _confettiController.play();

      await ref.update({'current_level': ServerValue.increment(1)});
      if (mounted) {
        _showResultDialog("¡TIRO PERFECTO! 🎯", Colors.green, true);
      }
    } else {
      // ❌ FALLÓ: SONIDO + QUITAR VIDA
      _playFartSound();

      await ref.update({'lives': ServerValue.increment(-1)});
      if (mounted) {
        _showResultDialog("¡FALLASTE! 💥 (-1 Vida)", Colors.red, false);
      }
    }
  }

  void _showResultDialog(String title, Color color, bool success) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Text(title, style: TextStyle(color: color)),
        content: Text(
          success
              ? "Has acertado al blanco."
              : "Inténtalo de nuevo con más calma.",
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (success) {
                Navigator.pop(context);
              } else {
                // Reiniciar juego
                setState(() => _gameOver = false);
                _controller.repeat(reverse: true);
              }
            },
            child: Text(success ? "CONTINUAR" : "REINTENTAR"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Francotirador 🎯"),
        automaticallyImplyLeading: false,
        backgroundColor:
            Colors.transparent, // Transparente para ver el fondo negro
      ),
      // 3. USAMOS STACK
      body: Stack(
        children: [
          // A. EL JUEGO (Centrado)
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "Detén la barra en la ZONA VERDE",
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
              const SizedBox(height: 50),

              // ÁREA DE JUEGO
              Center(
                child: Container(
                  width: 300,
                  height: 50,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Stack(
                    children: [
                      // Zona Verde
                      Align(
                        alignment: Alignment.center,
                        child: Container(
                          width: 30,
                          color: Colors.green.withOpacity(0.5),
                        ),
                      ),
                      // Indicador Móvil
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          return Positioned(
                            left: _controller.value * (300 - 10),
                            top: 0,
                            bottom: 0,
                            child: Container(width: 10, color: Colors.amber),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 80),

              // BOTÓN DE DISPARO
              GestureDetector(
                onTap: _stopAndCheck,
                child: Container(
                  padding: const EdgeInsets.all(30),
                  decoration: const BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.red, blurRadius: 20)],
                  ),
                  child: const Icon(Icons.stop, size: 50, color: Colors.white),
                ),
              ),
            ],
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
              gravity: 0.2, // Cae un poco más rápido
            ),
          ),
        ],
      ),
    );
  }
}
