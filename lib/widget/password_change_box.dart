import 'package:flutter/material.dart';
import 'package:synkra_app/services/api_client.dart';

//https://www.appsdeveloperblog.com/alert-dialog-with-a-text-field-in-flutter/

class PasswordDialogBox extends StatefulWidget {
  const PasswordDialogBox({super.key});

  @override
  State<PasswordDialogBox> createState() => _PasswordDialogBox();
}

class _PasswordDialogBox extends State<PasswordDialogBox> {
  final _actualController = TextEditingController();
  final _nuevaController = TextEditingController();
  final _repetirController = TextEditingController();
  bool _obscureText = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _actualController.dispose();
    _nuevaController.dispose();
    _repetirController.dispose();
    super.dispose();
  }

  Future<void> _cambiar() async {
    if (_loading) return;
    final actual = _actualController.text;
    final nueva = _nuevaController.text;

    if (actual.isEmpty || nueva.isEmpty) {
      setState(() => _error = 'Rellena todos los campos');
      return;
    }
    if (nueva.length < 8) {
      setState(() => _error = 'La nueva contraseña debe tener al menos 8 caracteres');
      return;
    }
    if (nueva != _repetirController.text) {
      setState(() => _error = 'Las contraseñas nuevas no coinciden');
      return;
    }
    if (nueva == actual) {
      setState(() => _error = 'La nueva contraseña debe ser distinta');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    // Se guardan antes del await para no usar el context después
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await ApiClient.instance.cambiarContrasena(actual, nueva);
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Contraseña cambiada correctamente')),
      );
    } on UnauthorizedException {
      // Token caducado: de vuelta al login
      navigator.pushNamedAndRemoveUntil('login_screen', (route) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      // Cualquier otro fallo (respuesta rara, error de red no previsto...)
      if (!mounted) return;
      setState(() {
        _error = 'Error inesperado: $e';
        _loading = false;
      });
    }
  }

  // Etiqueta fija (labelText) en vez de hintText: el hint desaparece al
  // escribir y el usuario ya no sabe qué campo está rellenando.
  InputDecoration _decoration(String label, {bool toggle = false}) {
    return InputDecoration(
      labelText: label,
      suffixIcon: toggle
          ? IconButton(
              tooltip: _obscureText ? 'Mostrar contraseñas' : 'Ocultar contraseñas',
              icon: Icon(
                _obscureText
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () => setState(() => _obscureText = !_obscureText),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      title: const Text("Cambiar contraseña"),
      contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _actualController,
              obscureText: _obscureText,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.password],
              decoration: _decoration("Contraseña actual", toggle: true),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nuevaController,
              obscureText: _obscureText,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              decoration: _decoration("Nueva contraseña").copyWith(
                helperText: 'Mínimo 8 caracteres',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _repetirController,
              obscureText: _obscureText,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              decoration: _decoration("Repite la nueva contraseña"),
              onSubmitted: (_) => _cambiar(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              // liveRegion: el lector de pantalla anuncia el error al aparecer
              Semantics(
                liveRegion: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline, size: 20, color: cs.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: TextStyle(color: cs.error, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      actions: <Widget>[
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(),
          child: const Text("Cancelar"),
        ),
        FilledButton(
          // Sin deshabilitar mientras carga (así el spinner blanco no queda
          // sobre gris); _cambiar() ya ignora los toques repetidos.
          onPressed: _cambiar,
          child: _loading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : const Text("Cambiar"),
        ),
      ],
    );
  }
}
