import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Recuperar Contraseña',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const RecuperarPasswordScreen(),
    );
  }
}
class RecuperarPasswordScreen extends StatefulWidget {
  const RecuperarPasswordScreen({super.key});

  @override
  State<RecuperarPasswordScreen> createState() => _RecuperarPasswordScreenState();
}

class _RecuperarPasswordScreenState extends State<RecuperarPasswordScreen> {
  final String baseUrl = 'http://localhost:3000/api';
  //http://localhost:3000/api
  //http://10.0.2.2:3000/api

  final _correoController = TextEditingController();
  final _codigoController = TextEditingController();
  final _nuevaPassController = TextEditingController();

  int _pasoActual = 1;
  bool _cargando = false;

  Future<void> _solicitarCodigo() async {
    if (_correoController.text.trim().isEmpty) {
      _mostrarSnackBar('Ingresa tu correo electrónico', Colors.orange);
      return;
    }

    setState(() => _cargando = true);

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/solicitar-codigo'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'correo': _correoController.text.trim()}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['ok'] == true) {
        _mostrarSnackBar(data['mensaje'], Colors.green);
        setState(() => _pasoActual = 2);
      } else {
        _mostrarSnackBar(data['mensaje'] ?? 'Error al solicitar el código', Colors.red);
      }
    } catch (e) {
      _mostrarSnackBar('Error de conexión con el servidor backend', Colors.red);
} finally {
      setState(() => _cargando = false);
    }
  }

  Future<void> _restablecerPassword() async {
    if (_codigoController.text.trim().isEmpty || _nuevaPassController.text.trim().isEmpty) {
      _mostrarSnackBar('Completa todos los campos obligatorios', Colors.orange);
      return;
    }

    setState(() => _cargando = true);

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/restablecer-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'correo': _correoController.text.trim(),
          'codigo': _codigoController.text.trim(),
          'nuevaPassword': _nuevaPassController.text.trim(),
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['ok'] == true) {
        _mostrarSnackBar(data['mensaje'], Colors.green);
        setState(() {
          _pasoActual = 1;
          _correoController.clear();
          _codigoController.clear();
          _nuevaPassController.clear();
        });
      } else {
        _mostrarSnackBar(data['mensaje'] ?? 'Error al cambiar contraseña', Colors.red);
      }
    } catch (e) {
      _mostrarSnackBar('Error de conexión con el servidor backend', Colors.red);
    } finally {
      setState(() => _cargando = false);
    }
  }

  void _mostrarSnackBar(String mensaje, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recuperación de Contraseña'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: SingleChildScrollView(
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: _pasoActual == 1 ? _buildPaso1() : _buildPaso2(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaso1() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.mark_email_read_outlined, size: 64, color: Colors.indigo),
        const SizedBox(height: 16),
        const Text(
          '¿Olvidaste tu contraseña?',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
const SizedBox(height: 8),
        const Text(
          'Ingresa tu correo registrado para recibir el código de verificación.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _correoController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Correo Electrónico',
            prefixIcon: Icon(Icons.email),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _cargando ? null : _solicitarCodigo,
            child: _cargando
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Enviar Código'),
          ),
        ),
      ],
    );
  }

  Widget _buildPaso2() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.lock_reset, size: 64, color: Colors.indigo),
        const SizedBox(height: 16),
        const Text(
          'Verificación de Código',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Ingresa el código enviado a ${_correoController.text}',
textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _codigoController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: const InputDecoration(
            labelText: 'Código de 6 dígitos',
            prefixIcon: Icon(Icons.pin),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _nuevaPassController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Nueva Contraseña',
            prefixIcon: Icon(Icons.lock),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _cargando ? null : _restablecerPassword,
            child: _cargando
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Cambiar Contraseña'),
          ),
        ),
        TextButton(
          onPressed: () => setState(() => _pasoActual = 1),
          child: const Text('Volver al paso anterior'),
        )
      ],
    );
  }
}
