import 'package:flutter/material.dart';

// https://medium.com/@applelappala/show-hide-password-in-flutter-how-i-do-it-1000e94e7574

// La contrasena cambia de estado (visible/no visible)
class PasswordField extends StatefulWidget {
  // Controller opcional para poder leer lo escrito (p. ej. en el login)
  final TextEditingController? controller;
  final ValueChanged<String>? onSubmitted;

  const PasswordField({super.key, this.controller, this.onSubmitted});

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) {
    // El aspecto (borde, colores, etiqueta flotante) viene de AppTheme
    return TextField(
      controller: widget.controller,
      onSubmitted: widget.onSubmitted,
      obscureText: _obscureText,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.password],
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.lock_outline),
        labelText: 'Contraseña',
        suffixIcon: IconButton(
          // Dice qué hará el botón, no solo el icono (lectores de pantalla)
          tooltip: _obscureText ? 'Mostrar contraseña' : 'Ocultar contraseña',
          icon: Icon(
            _obscureText ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () {
            setState(() {
              _obscureText = !_obscureText;
            });
          },
        ),
      ),
    );
  }
}
