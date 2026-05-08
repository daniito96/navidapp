import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
// 1. IMPORTACIONES
import 'package:confetti/confetti.dart';
import 'package:audioplayers/audioplayers.dart';

class SnakeScreen extends StatefulWidget {
  final String teamId;
  const SnakeScreen({super.key, required this.teamId});

  @override
  State<SnakeScreen> createState() => _SnakeScreenState();
}

enum SnakeDirection { UP, DOWN, LEFT, RIGHT }

class _SnakeScreenState extends State<SnakeScreen> {
  // 2. CONTROLADOR CONFETI
  late ConfettiController _confettiController;

  // CONFIGURACIÓN DE LA GRILLA
  final int rowSize = 10;
  final int totalSquares = 150;

  // META
  final int winningScore = 5;

  List<int> snakePos = [0, 1, 2];
  int foodPos = 55;
  int currentScore = 0;
  var currentDirection = SnakeDirection.DOWN;
  bool gameHasStarted = false;

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    _initGame();
  }

  @override
  void dispose() {
    _timer?.cancel();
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

  void _initGame() {
    snakePos = [15, 14, 13];
    currentDirection = SnakeDirection.RIGHT;
    gameHasStarted = false;
    currentScore = 0;
    _generateNewFood();
  }

  void _generateNewFood() {
    final random = Random();
    while (true) {
      int newPos = random.nextInt(totalSquares);
      if (!snakePos.contains(newPos)) {
        foodPos = newPos;
        break;
      }
    }
  }

  void _startGame() {
    setState(() => gameHasStarted = true);
    _timer = Timer.periodic(const Duration(milliseconds: 300), (timer) {
      _moveSnake();
    });
  }

  void _moveSnake() {
    if (!mounted) return;

    setState(() {
      int newHead = snakePos.last;

      switch (currentDirection) {
        case SnakeDirection.RIGHT:
          if (snakePos.last % rowSize == 9) {
            _gameOver(false);
            return;
          }
          newHead = snakePos.last + 1;
          break;

        case SnakeDirection.LEFT:
          if (snakePos.last % rowSize == 0) {
            _gameOver(false);
            return;
          }
          newHead = snakePos.last - 1;
          break;

        case SnakeDirection.UP:
          if (snakePos.last < rowSize) {
            _gameOver(false);
            return;
          }
          newHead = snakePos.last - rowSize;
          break;

        case SnakeDirection.DOWN:
          if (snakePos.last + rowSize >= totalSquares) {
            _gameOver(false);
            return;
          }
          newHead = snakePos.last + rowSize;
          break;
      }

      if (snakePos.contains(newHead)) {
        _gameOver(false);
        return;
      }

      snakePos.add(newHead);

      if (newHead == foodPos) {
        currentScore++;
        if (currentScore >= winningScore) {
          _gameOver(true); // GANÓ
        } else {
          _generateNewFood();
        }
      } else {
        snakePos.removeAt(0);
      }
    });
  }

  void _gameOver(bool success) async {
    _timer?.cancel();

    final ref = FirebaseDatabase.instance.ref('teams/${widget.teamId}');

    if (success) {
      // ✅ GANÓ
      _confettiController.play();
      await ref.update({'current_level': ServerValue.increment(1)});
      if (mounted)
        _showDialog("¡QUÉ COMILÓN! 🍆", "Te comiste todas las conchas.", true);
    } else {
      // ❌ PERDIÓ
      _playFartSound();
      await ref.update({'lives': ServerValue.increment(-1)});
      if (mounted)
        _showDialog(
          "¡TE DESINFLASTE! 🥀",
          "Chocaste. Pierdes una vida.",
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
                  _initGame();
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
        title: const Text("La Viborita Pícara 🐍"),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
      ),
      // 3. STACK PARA EL CONFETI
      body: Stack(
        children: [
          // A. JUEGO
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Puntos: $currentScore / $winningScore",
                      style: const TextStyle(color: Colors.white, fontSize: 20),
                    ),
                    if (!gameHasStarted) const BlinkText(),
                  ],
                ),
              ),

              Expanded(
                child: GestureDetector(
                  onVerticalDragUpdate: (details) {
                    if (details.delta.dy > 0 &&
                        currentDirection != SnakeDirection.UP) {
                      currentDirection = SnakeDirection.DOWN;
                    } else if (details.delta.dy < 0 &&
                        currentDirection != SnakeDirection.DOWN) {
                      currentDirection = SnakeDirection.UP;
                    }
                    if (!gameHasStarted) _startGame();
                  },
                  onHorizontalDragUpdate: (details) {
                    if (details.delta.dx > 0 &&
                        currentDirection != SnakeDirection.LEFT) {
                      currentDirection = SnakeDirection.RIGHT;
                    } else if (details.delta.dx < 0 &&
                        currentDirection != SnakeDirection.RIGHT) {
                      currentDirection = SnakeDirection.LEFT;
                    }
                    if (!gameHasStarted) _startGame();
                  },
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: totalSquares,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: rowSize,
                    ),
                    itemBuilder: (context, index) {
                      if (snakePos.last == index) {
                        return Image.asset(
                          'assets/simon/pene_snake.png',
                          fit: BoxFit.contain,
                        );
                      } else if (snakePos.contains(index)) {
                        return Container(
                          margin: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.pinkAccent.shade100,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        );
                      } else if (foodPos == index) {
                        return Image.asset(
                          'assets/simon/vagina_snake.png',
                          fit: BoxFit.contain,
                        );
                      } else {
                        return Container(
                          margin: const EdgeInsets.all(1),
                          decoration: BoxDecoration(
                            color: Colors.grey[900],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ),

              const Padding(
                padding: EdgeInsets.only(bottom: 20),
                child: Text(
                  "Desliza el dedo para moverlo",
                  style: TextStyle(color: Colors.white54),
                ),
              ),
            ],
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
}

class BlinkText extends StatefulWidget {
  const BlinkText({super.key});
  @override
  State<BlinkText> createState() => _BlinkTextState();
}

class _BlinkTextState extends State<BlinkText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller,
      child: const Text(
        "DESLIZA PARA EMPEZAR",
        style: TextStyle(
          color: Colors.greenAccent,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
