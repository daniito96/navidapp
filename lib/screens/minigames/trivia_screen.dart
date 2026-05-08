import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
// 1. IMPORTACIONES
import 'package:confetti/confetti.dart';
import 'package:audioplayers/audioplayers.dart';

class TriviaScreen extends StatefulWidget {
  final String teamId;

  const TriviaScreen({super.key, required this.teamId});

  @override
  State<TriviaScreen> createState() => _TriviaScreenState();
}

class _TriviaScreenState extends State<TriviaScreen> {
  // CONTROLADOR DE CONFETI 🎉
  late ConfettiController _confettiController;

  // CONFIGURACIÓN DE LAS PREGUNTAS
  final List<Map<String, dynamic>> _questions = [
    {
      "question": "Cuando pequeño se quería “portar bien”",
      "options": ["Cata", "Javi", "Damy"],
      "correct": "Damy",
    },
    {
      "question": "¿Quién es conocido como Don Pinga?",
      "options": ["Lucas", "Beto", "Vitolo"],
      "correct": "Lucas",
    },
    {
      "question": "¿Quién es el mejor maestro Pokemon en la familia?",
      "options": ["Vitoco", "Seba", "Jou"],
      "correct": "Seba",
    },
    {
      "question": "¿Cuántos perfumes tiene Victor Loyola?",
      "options": ["10", "25", "Más de 50"],
      "correct": "Más de 50",
    },
    {
      "question": "Es seco jugando Fortnite",
      "options": ["Javi", "Cata", "Kita"],
      "correct": "Javi",
    },
    {
      "question": "Te trata como “gordito”, “gordita”, “bello” o “bella”",
      "options": ["Denisse", "Yaya", "Cata"],
      "correct": "Cata",
    },
    {
      "question": "Maneja sólo autos automáticos y usa lentes",
      "options": ["Victor", "Denisse", "Lucas"],
      "correct": "Denisse",
    },
    {
      "question": "Famosa por ser mala Loba en el juego",
      "options": ["Kita", "Beto", "Joshua"],
      "correct": "Kita",
    },
    {
      "question": "Le carga hacer clases a los pendejos",
      "options": ["Denisse", "Jou", "Lucas"],
      "correct": "Jou",
    },
    {
      "question": "Famosa por sus mantas navideñas",
      "options": ["Cata", "Kita", "Yaya"],
      "correct": "Yaya",
    },
  ];

  int _currentIndex = 0;
  final Map<int, String> _userAnswers = {};

  @override
  void initState() {
    super.initState();
    // Inicializamos el controlador para que dure 3 segundos explotando
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
  }

  @override
  void dispose() {
    _confettiController.dispose(); // Limpiar memoria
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

  void _selectOption(String option) {
    setState(() {
      _userAnswers[_currentIndex] = option;
    });
  }

  void _nextQuestion() {
    if (_userAnswers[_currentIndex] == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Debes seleccionar una opción")),
      );
      return;
    }

    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
      });
    } else {
      _finishQuiz();
    }
  }

  void _finishQuiz() async {
    int wrongAnswers = 0;

    for (int i = 0; i < _questions.length; i++) {
      String correct = _questions[i]['correct'];
      String? selected = _userAnswers[i];
      if (selected != correct) {
        wrongAnswers++;
      }
    }

    final ref = FirebaseDatabase.instance.ref('teams/${widget.teamId}');

    if (wrongAnswers >= 2) {
      // ❌ FALLÓ
      _playFartSound(); // <--- SONIDO AGREGADO AQUÍ

      await ref.update({'lives': ServerValue.increment(-1)});
      if (mounted) {
        _showResultDialog(
          "¡FALLASTE! 💔",
          "Tuviste $wrongAnswers errores. Se permiten máximo 1.\nPierdes una vida.",
          false,
        );
      }
    } else {
      // ✅ APROBÓ
      _confettiController.play();

      await ref.update({'current_level': ServerValue.increment(1)});
      if (mounted) {
        _showResultDialog(
          "¡EXCELENTE! 🎉",
          "Conocimiento familiar aprobado.\n(Errores: $wrongAnswers)",
          true,
        );
      }
    }
  }

  void _showResultDialog(String title, String content, bool success) {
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
                  _currentIndex = 0;
                  _userAnswers.clear();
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
    final currentQuestion = _questions[_currentIndex];
    final List<String> options = currentQuestion['options'];

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.deepPurple.shade900,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "Trivia Familiar (${_currentIndex + 1}/${_questions.length})",
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        automaticallyImplyLeading: false,
      ),
      body: Stack(
        children: [
          // 🌌 Fondo con gradiente
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF38106A),
                  Color(0xFF64007A),
                  Color(0xFF45006A),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          // 🎆 Contenido
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22.0),
            child: Column(
              children: [
                const SizedBox(height: 100),

                // 📊 Barra superior de progreso
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    minHeight: 12,
                    value: (_currentIndex + 1) / _questions.length,
                    color: Colors.amber,
                    backgroundColor: Colors.white24,
                  ),
                ),
                const SizedBox(height: 40),

                // 🃏 Tarjeta de pregunta
                Container(
                  padding: const EdgeInsets.all(28),
                  margin: const EdgeInsets.only(bottom: 30),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(25),
                    color: Colors.white.withOpacity(.10),
                    border: Border.all(color: Colors.white24, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(.4),
                        blurRadius: 15,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    currentQuestion['question'],
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),

                // 🔘 Opciones
                ...options.map((opt) => _buildOption(opt)).toList(),

                const Spacer(),

                // ▶️ Botón siguiente animado
                SizedBox(
                  width: double.infinity,
                  height: 65,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        colors: [
                          _userAnswers[_currentIndex] != null
                              ? Colors.greenAccent
                              : Colors.white24,
                          _userAnswers[_currentIndex] != null
                              ? Colors.lightGreen
                              : Colors.white24,
                        ],
                      ),
                    ),
                    child: ElevatedButton(
                      onPressed: _nextQuestion,
                      style: ElevatedButton.styleFrom(
                        splashFactory: NoSplash.splashFactory,
                        shadowColor: Colors.transparent,
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.black,
                      ),
                      child: Text(
                        _currentIndex == _questions.length - 1
                            ? "🎉 FINALIZAR"
                            : "SIGUIENTE ➜",
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),

          // 🎉 Confetti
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
              numberOfParticles: 80,
              gravity: 0.09,
            ),
          ),
        ],
      ),
    );
  }

  // 🟣 opción personalizada
  Widget _buildOption(String option) {
    final isSelected = _userAnswers[_currentIndex] == option;

    return GestureDetector(
      onTap: () => _selectOption(option),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: isSelected ? Colors.amber : Colors.white.withOpacity(.08),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.white24,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: Colors.amber.withOpacity(.5),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Center(
          child: Text(
            option,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.black : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
