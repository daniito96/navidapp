import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
// 1. IMPORTACIONES
import 'package:confetti/confetti.dart';
import 'package:audioplayers/audioplayers.dart';

class EquationScreen extends StatefulWidget {
  final String teamId;
  const EquationScreen({super.key, required this.teamId});

  @override
  State<EquationScreen> createState() => _EquationScreenState();
}

class _EquationScreenState extends State<EquationScreen> {
  // 2. CONTROLADOR CONFETI
  late ConfettiController _confettiController;

  // Valores secretos
  late int _valStar;
  late int _valHeart;
  late int _valBolt;
  late int _correctAnswer;

  // Ecuaciones visuales
  late int _resultRow1;
  late int _resultRow2;

  List<int> _options = [];
  Timer? _timer;
  int _timeLeft = 45;
  bool _gameOver = false;

  @override
  void initState() {
    super.initState();
    // Inicializar confeti
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    _generatePuzzle();
    _startTimer();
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

  void _generatePuzzle() {
    final rng = Random();
    _valStar = rng.nextInt(9) + 1;
    _valHeart = rng.nextInt(9) + 1;
    _valBolt = rng.nextInt(9) + 1;

    _resultRow1 = _valStar + _valStar;
    _resultRow2 = _valStar + _valHeart;
    _correctAnswer = _valStar + _valHeart + _valBolt;

    _generateOptions();
  }

  void _generateOptions() {
    final rng = Random();
    Set<int> optionSet = {};
    optionSet.add(_correctAnswer);

    while (optionSet.length < 3) {
      int offset = rng.nextInt(11) - 5;
      int fake = _correctAnswer + offset;
      if (fake > 0 && fake != _correctAnswer) {
        optionSet.add(fake);
      }
    }
    _options = optionSet.toList()..shuffle();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } else {
        _timer?.cancel();
        _handleResult(false, timeOut: true);
      }
    });
  }

  void _checkAnswer(int selectedValue) {
    if (_gameOver) return;

    if (selectedValue == _correctAnswer) {
      _handleResult(true);
    } else {
      _handleResult(false);
    }
  }

  void _handleResult(bool success, {bool timeOut = false}) async {
    _timer?.cancel();
    setState(() => _gameOver = true);

    final ref = FirebaseDatabase.instance.ref('teams/${widget.teamId}');

    if (success) {
      // ✅ GANÓ
      _confettiController.play();

      await ref.update({'current_level': ServerValue.increment(1)});
      if (mounted)
        _showDialog("¡ERES UN GENIO! 🧠", "Has completado la misión.", true);
    } else {
      // ❌ PERDIÓ
      _playFartSound();

      await ref.update({'lives': ServerValue.increment(-1)});
      String msg = timeOut
          ? "¡Se acabó el tiempo! ⏳"
          : "Cálculo incorrecto... 📉";
      if (mounted) _showDialog(msg, "Pierdes 1 vida.", false);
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
                  _timeLeft = 45;
                  _startTimer();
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
      backgroundColor: Colors.indigo.shade900,
      appBar: AppBar(
        title: const Text("Ecuación Loca 📐"),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      // 3. STACK PARA EL CONFETI
      body: Stack(
        children: [
          // CONTENIDO DEL JUEGO
          SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                // Timer
                LinearProgressIndicator(
                  value: _timeLeft / 45,
                  color: _timeLeft < 10 ? Colors.redAccent : Colors.cyanAccent,
                  backgroundColor: Colors.black26,
                ),
                Text(
                  "$_timeLeft seg",
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 30),

                // PISTAS
                _buildEquationRow(
                  [Icons.star, Icons.add, Icons.star],
                  _resultRow1,
                  Colors.amber,
                ),
                const SizedBox(height: 20),
                _buildEquationRow(
                  [Icons.star, Icons.add, Icons.favorite],
                  _resultRow2,
                  Colors.redAccent,
                ),
                const SizedBox(height: 20),

                // DATO REGALADO
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.bolt, size: 40, color: Colors.yellow),
                    const Text(
                      " = ",
                      style: TextStyle(fontSize: 30, color: Colors.white),
                    ),
                    Text(
                      "$_valBolt",
                      style: const TextStyle(
                        fontSize: 30,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                const Divider(height: 40, color: Colors.white24),

                // PREGUNTA
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.star, size: 40, color: Colors.amber),
                    const Text(
                      " + ",
                      style: TextStyle(fontSize: 30, color: Colors.white),
                    ),
                    const Icon(
                      Icons.favorite,
                      size: 40,
                      color: Colors.redAccent,
                    ),
                    const Text(
                      " + ",
                      style: TextStyle(fontSize: 30, color: Colors.white),
                    ),
                    const Icon(Icons.bolt, size: 40, color: Colors.yellow),
                    const Text(
                      " = ?",
                      style: TextStyle(
                        fontSize: 40,
                        color: Colors.cyanAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 50),

                // BOTONES
                if (_options.isNotEmpty)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: _options.map((option) {
                      return _buildOptionButton(option);
                    }).toList(),
                  ),
              ],
            ),
          ),

          // CONFETI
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

  Widget _buildOptionButton(int value) {
    return ElevatedButton(
      onPressed: () => _checkAnswer(value),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Colors.indigo.shade900,
        padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        elevation: 5,
      ),
      child: Text(
        "$value",
        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildEquationRow(List<dynamic> items, int result, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ...items.map((item) {
            if (item is IconData) {
              return Icon(
                item,
                size: 35,
                color: (item == Icons.add) ? Colors.white : iconColor,
              );
            }
            return Container();
          }),
          const Text(
            " = ",
            style: TextStyle(fontSize: 30, color: Colors.white),
          ),
          Text(
            "$result",
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
