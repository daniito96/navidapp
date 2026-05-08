import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:firebase_database/firebase_database.dart';
// 1. IMPORTACIONES
import 'package:confetti/confetti.dart';
import 'package:audioplayers/audioplayers.dart';

class LipReadingScreen extends StatefulWidget {
  final String teamId;
  const LipReadingScreen({super.key, required this.teamId});

  @override
  State<LipReadingScreen> createState() => _LipReadingScreenState();
}

class _LipReadingScreenState extends State<LipReadingScreen> {
  late VideoPlayerController _controller;
  late Future<void> _initializeVideoPlayerFuture;

  // 2. CONTROLADOR DE CONFETI
  late ConfettiController _confettiController;

  // CONFIGURACIÓN DE LOS VIDEOS Y RESPUESTAS
  final List<Map<String, dynamic>> _challenges = [
    {
      'video': 'assets/videos/melonconvino.mov',
      'options': ['Melón con Vino', 'Melon con Pico', 'Me lo convido'],
      'correct': 'Melón con Vino',
    },
    {
      'video': 'assets/videos/sopaipilla.mov',
      'options': ['Sopaipilla', 'Zapatilla', 'Sus pastillas'],
      'correct': 'Sopaipilla',
    },
    {
      'video': 'assets/videos/piscola.mov',
      'options': ['Piscola', 'Pistola', 'Picola'],
      'correct': 'Piscola',
    },
  ];

  late Map<String, dynamic> _currentChallenge;
  bool _gameOver = false;

  @override
  void initState() {
    super.initState();
    // Inicializar confeti
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    _setupGame();
  }

  void _setupGame() {
    final rng = Random();
    _currentChallenge = _challenges[rng.nextInt(_challenges.length)];

    List<String> options = List<String>.from(_currentChallenge['options']);
    options.shuffle();
    _currentChallenge['options'] = options;

    _controller = VideoPlayerController.asset(_currentChallenge['video']);
    _initializeVideoPlayerFuture = _controller.initialize().then((_) {
      _controller.setVolume(0.0); // Mute
      _controller.setLooping(true);
      _controller.play();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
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

  void _checkAnswer(String selected) async {
    if (_gameOver) return;

    setState(() => _gameOver = true);
    _controller.pause();

    final ref = FirebaseDatabase.instance.ref('teams/${widget.teamId}');
    final isCorrect = selected == _currentChallenge['correct'];

    if (isCorrect) {
      // ✅ GANÓ
      _confettiController.play(); // 🎉

      await ref.update({'current_level': ServerValue.increment(1)});
      if (mounted)
        _showDialog("¡LEÍSTE LA MENTE! 🧠", "Era exactamente eso.", true);
    } else {
      // ❌ PERDIÓ
      _playFartSound(); // 💨

      await ref.update({'lives': ServerValue.increment(-1)});
      if (mounted)
        _showDialog(
          "¡NADA QUE VER! 🤦‍♂️",
          "La palabra era: ${_currentChallenge['correct']}",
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
              Navigator.pop(context);
              if (success) {
                Navigator.pop(context);
              } else {
                setState(() {
                  _gameOver = false;
                  _controller.dispose();
                  _setupGame();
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
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Lee mis Labios 👄"),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
      ),
      // 3. STACK PARA EL CONFETI
      body: Stack(
        children: [
          // A. CONTENIDO DEL JUEGO
          Column(
            children: [
              // ZONA DE VIDEO
              Expanded(
                flex: 3,
                child: Center(
                  child: FutureBuilder(
                    future: _initializeVideoPlayerFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.done) {
                        return AspectRatio(
                          aspectRatio: _controller.value.aspectRatio,
                          child: VideoPlayer(_controller),
                        );
                      } else {
                        // Spinner de carga mientras decodifica el video
                        return const CircularProgressIndicator(
                          color: Colors.white,
                        );
                      }
                    },
                  ),
                ),
              ),

              const SizedBox(height: 20),
              const Text(
                "¿QUÉ ESTÁ DICIENDO?",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),

              // ZONA DE OPCIONES
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ListView.separated(
                    itemCount: _currentChallenge['options'].length,
                    separatorBuilder: (_, __) => const SizedBox(height: 15),
                    itemBuilder: (context, index) {
                      final option = _currentChallenge['options'][index];
                      return SizedBox(
                        height: 60,
                        child: ElevatedButton(
                          onPressed: () => _checkAnswer(option),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: Text(
                            option,
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),

          // B. CONFETI (Encima)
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
