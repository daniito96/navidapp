import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:navidapp_family/data/missions_data.dart';

// IMPORTS DE MINIJUEGOS (Tus imports siguen igual)
import 'package:navidapp_family/screens/minigames/equation_screen.dart';
import 'package:navidapp_family/screens/minigames/lip_reading_screen.dart';
import 'package:navidapp_family/screens/minigames/masher_screen.dart';
import 'package:navidapp_family/screens/minigames/safe_screen.dart';
import 'package:navidapp_family/screens/minigames/simon_screen.dart';
import 'package:navidapp_family/screens/minigames/snake_screen.dart';
import 'package:navidapp_family/screens/minigames/sniper_screen.dart';
import 'package:navidapp_family/screens/minigames/trivia_screen.dart';
import 'package:navidapp_family/screens/scanner_screen.dart';
import 'package:navidapp_family/screens/team_selection_screen.dart';
import 'package:navidapp_family/shared/shaking_imagen.dart';

class GameScreen extends StatefulWidget {
  final String teamId;

  const GameScreen({super.key, required this.teamId});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late DatabaseReference _myTeamRef;

  @override
  void initState() {
    super.initState();
    _myTeamRef = FirebaseDatabase.instance.ref('teams/${widget.teamId}');
  }

  // --- (TUS FUNCIONES DE LÓGICA SIGUEN IGUAL) ---
  void _showExitDialog() {
    final TextEditingController passCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "⚠ ZONA DE PELIGRO",
          style: TextStyle(color: Colors.red),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Si cambias de dupla, podrías perder progreso.\nIngresa la clave de administrador:",
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: passCtrl,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Clave secreta",
                hintStyle: const TextStyle(color: Colors.white30),
                filled: true,
                fillColor: Colors.black,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CANCELAR"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              if (passCtrl.text.trim() == "mochila007") {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TeamSelectionScreen(),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Clave incorrecta 🚫"),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text(
              "SALIR DE DUPLA",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _scanFinalQR() async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const ScannerScreen()),
    );

    if (code == null) return;

    if (code == "FINAL_PARTY") {
      final int finishTime = DateTime.now().millisecondsSinceEpoch;
      final ref = FirebaseDatabase.instance.ref();

      await ref.update({
        'game_state/winner_team': widget.teamId,
        'teams/${widget.teamId}/finished_at': finishTime,
        'teams/${widget.teamId}/current_level': 999,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("¡META ALCANZADA! 🏁 Mira la pantalla"),
            backgroundColor: Colors.purple,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } else {
      _showPrankDialog();
    }
  }

  void _showPrankDialog() async {
    final player = AudioPlayer();
    try {
      await player.setVolume(1.0);
      await player.play(AssetSource('sonidos/gemido.wav'));
    } catch (e) {
      debugPrint("Error reproduciendo broma: $e");
    }

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.red.shade900,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "¡CÓDIGO INCORRECTO!",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Toca el poto para cerrar...",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 20),

            // --- CAMBIO: IMAGEN ESTÁTICA (MÁS SEGURO) ---
            GestureDetector(
              onTap: () {
                // Al tocar: parar sonido y cerrar
                player.stop();
                player.dispose();
                Navigator.pop(context);
              },
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 4),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 15,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.asset(
                    'assets/poto_peludo.jpg',
                    height: 280,
                    width: 280,
                    fit: BoxFit.cover,
                    // Mantenemos el errorBuilder por si acaso no encuentra la foto
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 280,
                        width: 280,
                        color: Colors.grey,
                        child: const Icon(Icons.broken_image, size: 50),
                      );
                    },
                  ),
                ),
              ),
            ),
            // -------------------------------------------
          ],
        ),
      ),
    );
  }

  // --- AQUÍ EMPIEZA EL CAMBIO VISUAL (BUILD) ---
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        extendBodyBehindAppBar: true, // Para que el gradiente suba
        appBar: AppBar(
          title: const Text(
            "Misión Año Nuevo 🎄",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          backgroundColor: Colors.transparent, // Transparente
          elevation: 0,
          automaticallyImplyLeading: false,
          actions: [
            IconButton(
              icon: const Icon(Icons.exit_to_app, color: Colors.white70),
              onPressed: _showExitDialog,
            ),
          ],
        ),
        body: Container(
          // 1. FONDO CON GRADIENTE CIBERNÉTICO
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF10002B), // Morado muy oscuro
                Color(0xFF240046),
                Color(0xFF000000), // Negro
              ],
            ),
          ),
          child: StreamBuilder(
            stream: _myTeamRef.onValue,
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                return const Center(
                  child: CircularProgressIndicator(color: Colors.amber),
                );
              }

              final data =
                  snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
              final String name = data['name'];
              final int lives = data['lives'];
              final int currentLevel = data['current_level'];
              final bool isDead = data['is_dead'] ?? false;

              if (lives <= 0 || isDead) {
                return _buildGameOverScreen();
              }

              return SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Estilizado
                      _buildHeader(name, lives),

                      const Spacer(flex: 1),

                      // Tarjeta de Misión Central
                      _buildMissionCard(currentLevel),

                      const Spacer(flex: 2),

                      // Botón de Escáner Grande
                      if (currentLevel <= getTotalLevels())
                        _buildScanButton(currentLevel),

                      const SizedBox(height: 20),

                      // Botón de "Me equivoqué" discreto
                      Center(
                        child: TextButton.icon(
                          onPressed: null,
                          label: Text(
                            "",
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.3),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // HEADER ESTILO HUD (HEADS-UP DISPLAY)
  Widget _buildHeader(String name, int lives) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05), // Vidrio oscuro
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Nombre del Equipo
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "AGENTE:",
                  style: TextStyle(
                    color: Colors.cyanAccent,
                    fontSize: 10,
                    letterSpacing: 2,
                  ),
                ),
                Text(
                  name.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Contador de Vidas
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.2),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.favorite, color: Colors.redAccent, size: 20),
                const SizedBox(width: 8),
                Text(
                  "$lives",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // TARJETA DE MISIÓN ESTILO "EXPEDIENTE SECRETO"
  Widget _buildMissionCard(int level) {
    int totalLevels = getTotalLevels();

    if (level > totalLevels) {
      // 🏆 TARJETA DORADA FINAL
      return Container(
        padding: const EdgeInsets.all(25),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Colors.amber, Colors.orangeAccent],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: Colors.amber.withOpacity(0.4),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          children: [
            const Icon(Icons.emoji_events, size: 70, color: Colors.white),
            const SizedBox(height: 15),
            const Text(
              "¡MISIÓN CUMPLIDA!",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                shadows: [Shadow(blurRadius: 5, color: Colors.black26)],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 15),
            const Text(
              "Dirígete donde Dani y Mity.\nTe falta el último QR.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 25),
            ElevatedButton.icon(
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text("ESCANEAR FINAL"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 15,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 10,
              ),
              onPressed: _scanFinalQR,
            ),
          ],
        ),
      );
    }

    // 🕵️‍♂️ TARJETA DE MISIÓN NORMAL
    final mission = getMissionForTeam(widget.teamId, level);

    if (mission == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.cyanAccent),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E2C), // Fondo tarjeta oscuro
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.cyanAccent.withOpacity(0.5), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.cyanAccent.withOpacity(0.1),
            blurRadius: 15,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header de la tarjeta
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.cyanAccent.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(25),
                topRight: Radius.circular(25),
              ),
            ),
            child: Text(
              "Adivinanza #00$level",
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.cyanAccent,
                fontWeight: FontWeight.bold,
                letterSpacing: 3,
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(25.0),
            child: Column(
              children: [
                Icon(
                  Icons.lock_person,
                  size: 50,
                  color: Colors.cyanAccent.withOpacity(0.8),
                ),
                const SizedBox(height: 20),
                const Text(
                  "OBJETIVO DETECTADO",
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  mission.riddle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    height: 1.4,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // BOTÓN DE ACCIÓN PRINCIPAL (GRADIENTE)
  Widget _buildScanButton(int currentLevel) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF00C6FF), Color(0xFF0072FF)], // Azul eléctrico
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0072FF).withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () async {
            // ... (TU LÓGICA DE ESCANEO ORIGINAL) ...
            final mission = getMissionForTeam(widget.teamId, currentLevel);
            if (mission == null) return;

            final scannedCode = await Navigator.push<String>(
              context,
              MaterialPageRoute(builder: (context) => const ScannerScreen()),
            );

            if (scannedCode == null) return;

            if (scannedCode == mission.qrCode) {
              Widget nextScreen;
              switch (mission.minigame) {
                case MinigameType.trivia:
                  nextScreen = TriviaScreen(teamId: widget.teamId);
                  break;
                case MinigameType.sniper:
                  nextScreen = SniperScreen(teamId: widget.teamId);
                  break;
                case MinigameType.simon:
                  nextScreen = SimonScreen(teamId: widget.teamId);
                  break;
                case MinigameType.safe:
                  nextScreen = SafeScreen(teamId: widget.teamId);
                  break;
                case MinigameType.math:
                  nextScreen = EquationScreen(teamId: widget.teamId);
                  break;
                case MinigameType.masher:
                  nextScreen = MasherScreen(teamId: widget.teamId);
                  break;
                case MinigameType.snake:
                  nextScreen = SnakeScreen(teamId: widget.teamId);
                  break;
                case MinigameType.lipreading:
                  nextScreen = LipReadingScreen(teamId: widget.teamId);
                  break;
                default:
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Juego no implementado")),
                  );
                  return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => nextScreen),
              );
            } else {
              _showPrankDialog();
            }
          },
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.qr_code_2, size: 30, color: Colors.white),
                SizedBox(width: 10),
                Text(
                  "ESCANEAR PISTA",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGameOverScreen() {
    return Container(
      color: const Color(0xFF2C0303), // Rojo muy oscuro
      width: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 100,
            color: Colors.red.shade400,
          ),
          const SizedBox(height: 20),
          const Text(
            "GAME OVER",
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              "Se quedaron sin vidas.\nCorran donde Dani y Mity para negociar más vidas.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                color: Colors.white.withOpacity(0.8),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
