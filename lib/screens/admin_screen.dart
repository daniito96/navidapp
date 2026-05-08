import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:video_player/video_player.dart';
import 'package:audioplayers/audioplayers.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final DatabaseReference _ref = FirebaseDatabase.instance.ref();

  bool _celebrationActive = false;
  String? _lastWinnerId;
  bool _audioEnabled = false;

  // Memoria de ganadores para la cola automática
  final Set<String> _processedWinners = {};
  bool _isFirstLoad = true;

  final int totalLevels = 8;

  @override
  Widget build(BuildContext context) {
    // -----------------------------------------------------------
    // 1. PANTALLA DE BLOQUEO
    // -----------------------------------------------------------
    if (!_audioEnabled) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1A237E), Colors.black],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.tv, size: 100, color: Colors.cyanAccent),
                const SizedBox(height: 30),
                const Text(
                  "MONITOR DE TV",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                    shadows: [Shadow(color: Colors.cyan, blurRadius: 20)],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  "Toca para activar el sistema de sonido",
                  style: TextStyle(color: Colors.white70, fontSize: 18),
                ),
                const SizedBox(height: 50),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyanAccent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 50,
                      vertical: 25,
                    ),
                    elevation: 20,
                    shadowColor: Colors.cyanAccent,
                  ),
                  icon: const Icon(Icons.power_settings_new, size: 30),
                  label: const Text(
                    "INICIAR SISTEMA",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    setState(() => _audioEnabled = true);
                    // Warmup audio
                    try {
                      final p = AudioPlayer();
                      p.setVolume(0.0);
                      p.play(AssetSource('sonidos/sirena.mp3')).then((_) async {
                        await Future.delayed(const Duration(milliseconds: 100));
                        p.stop();
                        p.dispose();
                      });
                    } catch (e) {
                      debugPrint("Error warmup: $e");
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    // -----------------------------------------------------------
    // 2. PANEL DE CONTROL (CON STREAMBUILDER GLOBAL)
    // -----------------------------------------------------------
    // Movemos el StreamBuilder AQUÍ para que el AppBar tenga acceso a los datos
    return StreamBuilder(
      stream: _ref.onValue,
      builder: (context, snapshot) {
        // Pantalla de carga si no hay datos aun
        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
          return const Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: CircularProgressIndicator(color: Colors.cyanAccent),
            ),
          );
        }

        final data = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
        final teamsMap = data['teams'] as Map<dynamic, dynamic>;
        final teamsList = teamsMap.entries.toList();

        // Orden visual
        teamsList.sort((a, b) => a.key.toString().compareTo(b.key.toString()));

        // --- LÓGICA DE RANKING ---
        final finishedTeams = teamsList
            .where((e) => (e.value['finished_at'] ?? 0) > 0)
            .toList();

        // Ordenar por tiempo (Ranking 1, 2, 3...)
        finishedTeams.sort(
          (a, b) => (a.value['finished_at'] as int).compareTo(
            b.value['finished_at'] as int,
          ),
        );

        Map<String, int> rankings = {};
        for (int i = 0; i < finishedTeams.length; i++) {
          rankings[finishedTeams[i].key] = i + 1;
        }

        // --- LÓGICA AUTOMÁTICA (COLA) ---
        if (_isFirstLoad) {
          for (var team in finishedTeams) {
            _processedWinners.add(team.key);
          }
          _isFirstLoad = false;
        }

        if (!_celebrationActive) {
          for (var team in finishedTeams) {
            if (!_processedWinners.contains(team.key)) {
              _processedWinners.add(team.key);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                final winnerName = team.value['name'];
                final rank = rankings[team.key] ?? 1;
                _showCelebrationModal(winnerName, rank);
              });
              break;
            }
          }
        }

        // --- UI PRINCIPAL ---
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            centerTitle: true,
            title: const Text(
              "🏆 TABLERO DE POSICIONES 🏆",
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 28,
                letterSpacing: 2,
                color: Colors.white,
                shadows: [Shadow(color: Colors.black, blurRadius: 10)],
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              // 🚨 BOTÓN DE EMERGENCIA (MANUAL)
              // Solo aparece si hay alguien que haya terminado
              if (finishedTeams.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(right: 15),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.campaign,
                      color: Colors.amber,
                      size: 30,
                    ),
                    tooltip: "Forzar celebración del último",
                    onPressed: () {
                      // BUSCAMOS AL ÚLTIMO QUE LLEGÓ (Mayor timestamp)
                      // finishedTeams está ordenado por menor tiempo (ranking).
                      // Pero para "el último que llegó", necesitamos reordenar o buscar el max.

                      final lastArrival = finishedTeams.reduce(
                        (curr, next) =>
                            (curr.value['finished_at'] as int) >
                                (next.value['finished_at'] as int)
                            ? curr
                            : next,
                      );

                      final name = lastArrival.value['name'];
                      final rank = rankings[lastArrival.key] ?? 0;

                      // Lanzamos la fiesta manual
                      _showCelebrationModal(name, rank);
                    },
                  ),
                ),

              // 🔄 BOTÓN DE RESET
              Container(
                margin: const EdgeInsets.only(right: 20),
                decoration: const BoxDecoration(
                  color: Colors.white24,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  onPressed: _showResetDialog,
                  tooltip: "Resetear Juego",
                ),
              ),
            ],
          ),
          body: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.2,
                colors: [Color(0xFF280659), Color(0xFF000000)],
              ),
            ),
            child: _buildTeamsGrid(teamsList, rankings),
          ),
        );
      },
    );
  }

  Widget _buildTeamsGrid(
    List<MapEntry<dynamic, dynamic>> teamsList,
    Map<String, int> rankings,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 100, 20, 20),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 1.4,
          crossAxisSpacing: 25,
          mainAxisSpacing: 25,
        ),
        itemCount: teamsList.length,
        itemBuilder: (context, index) {
          final teamId = teamsList[index].key;
          final teamData = teamsList[index].value;
          final int? rank = rankings[teamId];
          return _buildTeamCard(teamId, teamData, rank);
        },
      ),
    );
  }

  Widget _buildTeamCard(String teamId, dynamic teamData, int? rank) {
    final String name = teamData['name'];
    final int lives = teamData['lives'];
    final int level = teamData['current_level'];
    final bool isDead = lives <= 0 || (teamData['is_dead'] ?? false);
    final bool isFinished = rank != null;

    Color glowColor = Colors.cyanAccent;
    Color gradientStart = Colors.blueGrey.shade900.withOpacity(0.6);
    Color gradientEnd = Colors.black54;

    if (isDead) {
      glowColor = Colors.redAccent;
      gradientStart = const Color(0xFF450000).withOpacity(0.8);
    } else if (isFinished) {
      if (rank == 1) {
        glowColor = Colors.amber;
        gradientStart = const Color(0xFF503000).withOpacity(0.8);
      } else {
        glowColor = Colors.tealAccent;
      }
    } else if (level > totalLevels) {
      glowColor = Colors.orangeAccent;
      gradientStart = const Color(0xFF502500).withOpacity(0.8);
    }

    double progress = (level - 1) / totalLevels.toDouble();
    if (progress > 1.0) progress = 1.0;

    String statusText;
    if (isDead)
      statusText = "ELIMINADOS 💀";
    else if (level > totalLevels)
      statusText = "¡BUSCANDO META! 🏃";
    else
      statusText = "Nivel $level / $totalLevels";

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: glowColor.withOpacity(0.6), width: 2),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [gradientStart, gradientEnd],
        ),
        boxShadow: [
          BoxShadow(
            color: glowColor.withOpacity(0.3),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              flex: 2,
              child: Center(
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    shadows: [Shadow(color: Colors.black, blurRadius: 5)],
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.favorite,
                  color: isDead ? Colors.grey : Colors.redAccent,
                  size: 28,
                ),
                const SizedBox(width: 8),
                Text(
                  "$lives",
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const Spacer(),
            if (isFinished) ...[
              _buildRankBadge(rank!, glowColor),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    statusText,
                    style: TextStyle(
                      color: glowColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.white10,
                  color: glowColor,
                  minHeight: 18,
                ),
              ),
            ],
            if (isDead) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.medical_services, size: 18),
                  label: const Text("REVIVIR"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(12),
                  ),
                  onPressed: () => _reviveTeam(teamId),
                ),
              ),
            ] else
              const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _buildRankBadge(int rank, Color color) {
    String emoji = "🏅";
    String text = "$rank° LUGAR";
    if (rank == 1) {
      emoji = "🏆";
      text = "1er LUGAR";
    } else if (rank == 2) {
      emoji = "🥈";
      text = "2do LUGAR";
    } else if (rank == 3) {
      emoji = "🥉";
      text = "3er LUGAR";
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color, width: 1),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 40)),
          Text(
            text,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  void _reviveTeam(String teamId) {
    _ref.child('teams/$teamId').update({'lives': 3, 'is_dead': false});
  }

  void _showCelebrationModal(String teamName, int rank) {
    setState(() => _celebrationActive = true);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CelebrationWidget(teamName: teamName, rank: rank),
    ).then((_) {
      setState(() => _celebrationActive = false);
    });
  }

  void _showResetDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        title: const Text(
          "¿Reiniciar Juego?",
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          "Se borrarán todos los progresos.",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CANCELAR"),
          ),
          TextButton(
            onPressed: () async {
              await _ref.child('game_state').update({
                'status': 'WAITING',
                'winner_team': '',
              });
              setState(() {
                _processedWinners.clear();
              }); // Limpiar cola
              final teamsSnapshot = await _ref.child('teams').get();
              if (teamsSnapshot.exists) {
                final teams = teamsSnapshot.value as Map<dynamic, dynamic>;
                teams.forEach((key, value) {
                  _ref.child('teams/$key').set({
                    'name': value['name'],
                    'lives': 15,
                    'current_level': 1,
                    'is_dead': false,
                  });
                });
              }
              if (mounted) Navigator.pop(context);
            },
            child: const Text(
              "RESETEAR",
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// CLASE DEL MODAL DE FIESTA
// ---------------------------------------------------------
class CelebrationWidget extends StatefulWidget {
  final String teamName;
  final int rank;
  const CelebrationWidget({
    super.key,
    required this.teamName,
    required this.rank,
  });

  @override
  State<CelebrationWidget> createState() => _CelebrationWidgetState();
}

class _CelebrationWidgetState extends State<CelebrationWidget> {
  VideoPlayerController? _videoController;
  late AudioPlayer _audioPlayer;
  Timer? _closeTimer;

  @override
  void initState() {
    super.initState();
    _initMedia();
  }

  void _initMedia() async {
    _audioPlayer = AudioPlayer();
    try {
      await _audioPlayer.play(AssetSource('sonidos/sirena.mp3'));
      await _audioPlayer.setVolume(1.0);
    } catch (e) {
      debugPrint("Error Audio: $e");
    }

    final controller = VideoPlayerController.asset(
      'assets/videos/baile_random.mp4',
    );
    await controller.initialize().then((_) {
      if (mounted) {
        setState(() {
          _videoController = controller;
          _videoController!.setVolume(1.0);
          _videoController!.play();
          _videoController!.setLooping(true);
        });
      }
    });

    _closeTimer = Timer(const Duration(seconds: 15), () {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _audioPlayer.dispose();
    _closeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String rankText = "${widget.rank}° LUGAR";
    Color rankColor = Colors.white;
    if (widget.rank == 1) {
      rankText = "¡PRIMER LUGAR! 🏆";
      rankColor = Colors.amber;
    }

    bool isVideoReady =
        _videoController != null && _videoController!.value.isInitialized;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isVideoReady)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _videoController!.value.size.width,
                  height: _videoController!.value.size.height,
                  child: VideoPlayer(_videoController!),
                ),
              ),
            )
          else
            const Center(child: CircularProgressIndicator(color: Colors.amber)),

          Positioned(
            bottom: 80,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.85),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: rankColor, width: 4),
                boxShadow: [
                  BoxShadow(color: rankColor, blurRadius: 20, spreadRadius: 2),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    rankText,
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: rankColor,
                    ),
                  ),
                  Text(
                    widget.teamName.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 60,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
