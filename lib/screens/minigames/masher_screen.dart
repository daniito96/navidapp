import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Para vibración
import 'package:firebase_database/firebase_database.dart';
// 1. IMPORTACIONES
import 'package:confetti/confetti.dart';
import 'package:audioplayers/audioplayers.dart';

class MasherScreen extends StatefulWidget {
  final String teamId;
  const MasherScreen({super.key, required this.teamId});

  @override
  State<MasherScreen> createState() => _MasherScreenState();
}

class _MasherScreenState extends State<MasherScreen>
    with SingleTickerProviderStateMixin {
  // 2. CONTROLADOR CONFETI
  late ConfettiController _confettiController;

  // CONFIGURACIÓN DE DIFICULTAD 🔥
  final int _targetTaps = 30; // Meta exacta
  final int _totalTime = 10; // Segundos disponibles

  int _currentTaps = 0;
  int _timeLeft = 10;

  // Estados del juego
  bool _showingInstructions = true; // Empieza mostrando instrucciones
  bool _gameActive = false;
  bool _gameOver = false;

  Timer? _timer;

  // Animación del botón
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _timeLeft = _totalTime;
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );

    // Configuración de la animación de "latido"
    _animController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 50),
          lowerBound: 0.0,
          upperBound: 0.1,
        )..addListener(() {
          setState(() {});
        });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animController.dispose();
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

  // 1. INICIAR EL JUEGO (Botón Empezar)
  void _startGame() {
    setState(() {
      _showingInstructions = false;
      _gameActive = true;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } else {
        _timer?.cancel();
        _checkTimeUp(); // Se acabó el tiempo
      }
    });
  }

  // 2. LÓGICA DE LOS TOQUES
  void _handleTap() {
    if (_gameOver || !_gameActive) return;

    // Animación y Vibración
    _animController.forward().then((_) => _animController.reverse());
    HapticFeedback.lightImpact();

    setState(() {
      _currentTaps++;
    });

    // REGLA DE ORO: Si se pasan de 30, pierden AL INSTANTE
    if (_currentTaps > _targetTaps) {
      _handleImmediateLoss();
    }
  }

  // Perdió por pasarse de 30
  void _handleImmediateLoss() async {
    _timer?.cancel();
    setState(() {
      _gameOver = true;
      _gameActive = false;
    });

    // ❌ FALLÓ: SONIDO Y VIBRACIÓN
    _playFartSound();
    HapticFeedback.heavyImpact();

    final ref = FirebaseDatabase.instance.ref('teams/${widget.teamId}');
    await ref.update({'lives': ServerValue.increment(-1)});

    if (mounted) {
      _showDialog(
        "¡TE PASASTE! 😱",
        "Hiciste $_currentTaps toques.\nEran solo $_targetTaps exactos.",
        false,
      );
    }
  }

  // Se acabó el tiempo
  void _checkTimeUp() async {
    setState(() {
      _gameOver = true;
      _gameActive = false;
    });

    final ref = FirebaseDatabase.instance.ref('teams/${widget.teamId}');
    bool success = _currentTaps == _targetTaps;

    if (success) {
      // ✅ GANÓ
      _confettiController.play();
      await ref.update({'current_level': ServerValue.increment(1)});
      if (mounted)
        _showDialog(
          "¡PRECISIÓN QUIRÚRGICA! 🎯",
          "30 exactos. Eres una máquina.",
          true,
        );
    } else {
      // ❌ PERDIÓ (Menos de 30)
      _playFartSound();
      await ref.update({'lives': ServerValue.increment(-1)});
      if (mounted)
        _showDialog(
          "Muy lento... 🐢",
          "Solo hiciste $_currentTaps toques.",
          false,
        );
    }
  }

  void _showDialog(String title, String content, bool success) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Text(
          title,
          style: TextStyle(color: success ? Colors.green : Colors.red),
        ),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Cierra Dialog
              if (success) {
                Navigator.pop(context); // Cierra Pantalla
              } else {
                // REINTENTAR: Vuelve a las instrucciones
                setState(() {
                  _gameOver = false;
                  _gameActive = false;
                  _showingInstructions = true;
                  _currentTaps = 0;
                  _timeLeft = _totalTime;
                });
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
    // Si estamos en modo instrucciones
    if (_showingInstructions) {
      return _buildInstructionsView();
    }

    // Si no, mostramos el juego CON STACK PARA EL CONFETI
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // A. JUEGO
          SafeArea(
            child: Column(
              children: [
                // Barra de Tiempo
                LinearProgressIndicator(
                  value: _timeLeft / _totalTime,
                  minHeight: 20,
                  color: _timeLeft <= 3 ? Colors.red : Colors.cyanAccent,
                  backgroundColor: Colors.grey[900],
                ),

                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "$_timeLeft",
                        style: const TextStyle(
                          fontSize: 80,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Text(
                        "SEGUNDOS",
                        style: TextStyle(color: Colors.white54),
                      ),

                      const Spacer(),

                      // EL BOTÓN GIGANTE
                      GestureDetector(
                        onTap: _handleTap,
                        child: Transform.scale(
                          scale: 1.0 - _animController.value,
                          child: Container(
                            width: 280,
                            height: 280,
                            decoration: BoxDecoration(
                              color: _getButtonColor(),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: _getButtonColor().withOpacity(0.6),
                                  blurRadius: 40,
                                  spreadRadius: 10,
                                ),
                              ],
                              border: Border.all(
                                color: _currentTaps == _targetTaps
                                    ? Colors.white
                                    : Colors.transparent,
                                width: _currentTaps == _targetTaps ? 10 : 0,
                              ),
                            ),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "$_currentTaps",
                                    style: const TextStyle(
                                      fontSize: 100,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  if (_currentTaps == _targetTaps)
                                    const Text(
                                      "¡STOP!",
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      const Spacer(),
                      Text(
                        "Meta: $_targetTaps exactos",
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // B. CONFETI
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

  Color _getButtonColor() {
    if (_currentTaps == _targetTaps) {
      return Colors.green;
    } else {
      double progress = _currentTaps / _targetTaps;
      return Color.lerp(Colors.orange, Colors.red, progress)!;
    }
  }

  Widget _buildInstructionsView() {
    return Scaffold(
      backgroundColor: Colors.deepPurple.shade900,
      appBar: AppBar(
        title: const Text("Instrucciones 📜"),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.touch_app, size: 80, color: Colors.amber),
            const SizedBox(height: 30),
            Text(
              "OBJETIVO: $_targetTaps TOQUES",
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 15),
            Text(
              "Tienes $_totalTime segundos.\n\n⚠️ CUIDADO: Si haces 31 toques, explotas y pierdes una vida.",
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, color: Colors.white70),
            ),
            const SizedBox(height: 50),
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                onPressed: _startGame,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.greenAccent,
                  foregroundColor: Colors.black,
                ),
                child: const Text(
                  "EMPEZAR",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
