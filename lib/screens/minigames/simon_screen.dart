import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
// 1. IMPORTACIONES NUEVAS
import 'package:confetti/confetti.dart';
import 'package:audioplayers/audioplayers.dart';

class SimonScreen extends StatefulWidget {
  final String teamId;
  const SimonScreen({super.key, required this.teamId});

  @override
  State<SimonScreen> createState() => _SimonScreenState();
}

class _SimonScreenState extends State<SimonScreen> {
  // CONTROLADOR DE CONFETI 🎉
  late ConfettiController _confettiController;

  // CONFIGURACIÓN VISUAL "PÍCARA" 🔞
  final List<Map<String, dynamic>> _simonButtons = [
    {'color': Colors.red, 'image': 'assets/simon/pene.png'},
    {'color': Colors.blue, 'image': 'assets/simon/ostra.png'},
    {'color': Colors.green, 'image': 'assets/simon/tetas.png'},
    {'color': Colors.amber, 'image': 'assets/simon/testiculos.png'},
  ];

  final int _sequenceLength = 4;

  List<int> _sequence = [];
  List<int> _playerSequence = [];
  int? _activeLightIndex;
  bool _isPlayerTurn = false;
  String _message = "Memoriza...";

  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    // 2. INICIALIZAR CONFETI (3 segundos de fiesta)
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
  }

  @override
  void dispose() {
    _confettiController.dispose(); // Limpiar memoria
    super.dispose();
  }

  void _startGame() {
    setState(() {
      _hasStarted = true;
    });
    _startRound();
  }

  void _startRound() async {
    await Future.delayed(const Duration(seconds: 1));
    _generateSequence();
    _playSequence();
  }

  void _generateSequence() {
    _sequence.clear();
    _playerSequence.clear();
    final rng = Random();
    for (int i = 0; i < _sequenceLength; i++) {
      _sequence.add(rng.nextInt(4));
    }
  }

  Future<void> _playSequence() async {
    setState(() {
      _isPlayerTurn = false;
      _message = "👀 Cacha los monos...";
    });

    for (int index in _sequence) {
      await Future.delayed(const Duration(milliseconds: 500));
      setState(() => _activeLightIndex = index);
      await Future.delayed(const Duration(milliseconds: 600));
      setState(() => _activeLightIndex = null);
    }

    setState(() {
      _isPlayerTurn = true;
      _message = "¡Dale, juégatela! 👆";
    });
  }

  void _onColorTap(int index) async {
    if (!_isPlayerTurn) return;

    setState(() => _activeLightIndex = index);
    Future.delayed(const Duration(milliseconds: 200), () {
      setState(() => _activeLightIndex = null);
    });

    _playerSequence.add(index);

    final int step = _playerSequence.length - 1;

    if (_playerSequence[step] != _sequence[step]) {
      _handleGameOver(false);
      return;
    }

    if (_playerSequence.length == _sequence.length) {
      _handleGameOver(true);
    }
  }

  Future<void> _handleGameOver(bool success) async {
    setState(() => _isPlayerTurn = false);

    final ref = FirebaseDatabase.instance.ref('teams/${widget.teamId}');

    if (success) {
      // ✅ GANÓ: CONFETI + NIVEL
      _confettiController.play();

      await ref.update({'current_level': ServerValue.increment(1)});
      if (mounted)
        _showDialog(
          "¡WENA CHORO! 🐓",
          "Te las mandaste. Pasaste de nivel.",
          true,
        );
    } else {
      // ❌ PERDIÓ: SONIDO DE PEO + QUITAR VIDA
      _playFartSound(); // <--- Reproduce el sonido

      await ref.update({'lives': ServerValue.increment(-1)});
      if (mounted)
        _showDialog(
          "¡WE*NASTE! 🤦‍♂️",
          "Te fuiste a la B. Pierdes una vida.",
          false,
        );
    }
  }

  // FUNCIÓN PARA EL SONIDO GRACIOSO
  void _playFartSound() async {
    final player = AudioPlayer();
    try {
      await player.play(AssetSource('sonidos/peo_efecto.wav'));
    } catch (e) {
      debugPrint("Error reproduciendo sonido: $e");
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
                _startRound();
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
      backgroundColor: Colors.grey[900],
      appBar: AppBar(
        title: const Text("Memorice Pícaro 🌚"),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      // 3. USAMOS STACK PARA QUE EL CONFETI ESTÉ ENCIMA
      body: Stack(
        children: [
          // CONTENIDO DEL JUEGO (Centrado)
          SizedBox(
            width: double.infinity,
            child: _hasStarted ? _buildGameUI() : _buildInstructionsUI(),
          ),

          // WIDGET DE CONFETI (Alineado arriba al centro)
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
              numberOfParticles: 50, // Cantidad de papelitos
              gravity: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionsUI() {
    return Padding(
      padding: const EdgeInsets.all(30.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.touch_app, size: 80, color: Colors.amber),
          const SizedBox(height: 30),
          const Text(
            "INSTRUCCIONES",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            "1. Memoriza la secuencia de imágenes que se iluminan.\n\n"
            "2. Repítela en el orden exacto.\n\n"
            "3. ¡No te equivoques o pierdes una vida!",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, color: Colors.white70, height: 1.5),
          ),
          const SizedBox(height: 50),
          SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.greenAccent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              onPressed: _startGame,
              child: const Text(
                "¡ESTOY LISTO!",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameUI() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          _message,
          style: const TextStyle(
            fontSize: 24,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 50),

        SizedBox(
          height: 350,
          width: 350,
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 20,
              mainAxisSpacing: 20,
            ),
            itemCount: 4,
            itemBuilder: (context, index) {
              return _buildSimonButton(index);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSimonButton(int index) {
    final item = _simonButtons[index];
    final color = item['color'] as Color;
    final imagePath = item['image'] as String;
    final isActive = _activeLightIndex == index;

    return GestureDetector(
      onTapDown: (_) => _onColorTap(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        decoration: BoxDecoration(
          color: isActive ? color : color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? Colors.white : Colors.white12,
            width: 4,
          ),
          boxShadow: isActive
              ? [BoxShadow(color: color, blurRadius: 40, spreadRadius: 2)]
              : [],
        ),
        padding: const EdgeInsets.all(20),
        child: Center(
          child: AnimatedScale(
            scale: isActive ? 1.1 : 0.9,
            duration: const Duration(milliseconds: 100),
            child: Image.asset(
              imagePath,
              color: isActive ? null : Colors.black.withOpacity(0.5),
              colorBlendMode: isActive ? null : BlendMode.srcIn,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}
