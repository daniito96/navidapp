// --- WIDGET NUEVO PARA EL EFECTO DE TEMBLOR ---
import 'package:flutter/material.dart';

class ShakingImage extends StatefulWidget {
  final String imagePath;
  final VoidCallback onTap;

  const ShakingImage({super.key, required this.imagePath, required this.onTap});

  @override
  State<ShakingImage> createState() => _ShakingImageState();
}

// Usamos SingleTickerProviderStateMixin para las animaciones
// REEMPLAZA TODA LA CLASE _ShakingImageState POR ESTO:

class _ShakingImageState extends State<ShakingImage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      // CAMBIO 1: Hacemos la animación más lenta (150ms en vez de 60ms)
      // Esto reduce drásticamente la carga gráfica.
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    // CAMBIO 2: Reducimos un poquito el ángulo del temblor (de 0.03 a 0.02)
    _animation = Tween<double>(begin: -0.02, end: 0.02).animate(_controller);
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    // CAMBIO 3: Frenamos el controlador antes de matarlo. Vital para evitar fugas.
    _controller.stop();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: RotationTransition(
        turns: _animation,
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
              widget.imagePath,
              height: 280,
              width: 280,
              fit: BoxFit.cover,
              // CAMBIO 4: Volvemos a poner el errorBuilder por seguridad máxima
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 280,
                  width: 280,
                  color: Colors.grey,
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error, color: Colors.red, size: 40),
                      Text("Error de imagen", style: TextStyle(fontSize: 10)),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
