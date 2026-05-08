import 'dart:math';

import 'package:flutter/widgets.dart';

// Tipos de minijuegos
enum MinigameType {
  trivia,
  sniper,
  simon,
  safe,
  math,
  masher,
  snake,
  lipreading,
}

class Mission {
  final int level;
  final String riddle;
  final String qrCode;
  final MinigameType minigame;

  const Mission({
    required this.level,
    required this.riddle,
    required this.qrCode,
    required this.minigame,
  });
}

// ---------------------------------------------------------------------------
// POOL DE MISIONES
// ---------------------------------------------------------------------------
final List<Map<String, dynamic>> _rawMissions = [
  {
    "riddle":
        "Soy frío por dentro, tengo luz y guardo tu comida bien fresca. ❄️",
    "qrCode": "TRIVIA_01",
    "minigame": MinigameType.trivia,
  },
  {
    "riddle": "Doy vueltas y vueltas, me mareo para que tú estés limpio. 👕",
    "qrCode": "SNIPER_02",
    "minigame": MinigameType.sniper,
  },
  {
    "riddle": "En mí se come, se juega y se conversa. ¿Quién soy? 🍽️",
    "qrCode": "SIMON_03",
    "minigame": MinigameType.simon,
  },
  {
    "riddle":
        "En la pared de la escalera estoy colgado, muestro fotos del pasado 🖼️",
    "qrCode": "CAJA_04",
    "minigame": MinigameType.safe,
  },
  {
    "riddle":
        "Primer piso, soy un juego sobre imagenes abstractas, muy dificil",
    "qrCode": "MATH_05",
    "minigame": MinigameType.math,
  },
  {
    "riddle":
        "Acompañado de cubiertos, mi función es sostener comida, pero no para humanos",
    "qrCode": "MASH_06",
    "minigame": MinigameType.masher,
  },
  {
    "riddle":
        "Caigo desde arriba y te dejo limpiecito, estoy en el segundo piso ¿Qué soy?",
    "qrCode": "SNAKE_07",
    "minigame": MinigameType.snake,
  },
  {
    "riddle":
        "Estoy en la primera pieza, guardo sueños y secretos, esponjosa soy 🛌",
    "qrCode": "LIP_08",
    "minigame": MinigameType.lipreading,
  },
];

// ---------------------------------------------------------------------------
// FUNCIÓN INTELIGENTE CORREGIDA (Aleatoriedad Caótica) 🎲
// ---------------------------------------------------------------------------
Mission? getMissionForTeam(String teamId, int level) {
  // 1. GENERACIÓN DE SEMILLA CAÓTICA
  // Le agregamos un texto "raro" al ID para que el hash cambie drásticamente.
  // Ej: "team_1" -> "team_1_SALSA_PICANTE_2026"
  String chaoticId = "${teamId}_SALSA_PICANTE_2026";

  // Usamos hashCode para convertir ese texto en un número entero único
  int seed = chaoticId.hashCode;

  final random = Random(seed);

  // 2. Barajamos la lista
  List<Map<String, dynamic>> teamMissions = List.from(_rawMissions);
  teamMissions.shuffle(random);

  // --- DEBUG EN CONSOLA ---
  // Esto te servirá para ver en la terminal qué le tocó a cada uno
  if (level == 1) {
    debugPrint("🎲 CONFIGURANDO JUEGO PARA: $teamId");
    debugPrint("   Semilla generada: $seed");
    debugPrint("   Misión 1: ${teamMissions[0]['qrCode']}");
    debugPrint("   Misión 2: ${teamMissions[1]['qrCode']}");
  }
  // ------------------------

  if (level > teamMissions.length) return null;

  final data = teamMissions[level - 1];

  return Mission(
    level: level,
    riddle: data['riddle'],
    qrCode: data['qrCode'],
    minigame: data['minigame'],
  );
}

int getTotalLevels() {
  return _rawMissions.length;
}
