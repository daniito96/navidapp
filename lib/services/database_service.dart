import 'package:firebase_database/firebase_database.dart';

class DatabaseService {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  // Stream para escuchar el estado del juego (WAITING, RUNNING...)
  Stream<String> get gameStatusStream {
    return _db.child('game_state/status').onValue.map((event) {
      return event.snapshot.value.toString();
    });
  }

  // Función simple para probar escritura (Opcional)
  Future<void> setStatus(String newStatus) async {
    await _db.child('game_state/status').set(newStatus);
  }
}
