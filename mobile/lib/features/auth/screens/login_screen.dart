import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../../../core/constants/api_constants.dart';
import '../../admin/screens/admin_requests_screen.dart';
import '../../home/screens/client_home_screen.dart';
import '../../transactions/providers/deposit_provider.dart';
import '../data/login_result.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isAdmin = false;
  bool _hidePassword = true;
  bool _loading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<LoginResult> _login() async {
    try {
      final credentials = base64Encode(
        utf8.encode(
          '${_identifierController.text.trim()}:${_passwordController.text}',
        ),
      );
      final response = await http
          .get(
            Uri.parse('${ApiConstants.baseUrl}/api/auth/me'),
            headers: {
              'Authorization': 'Basic $credentials',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        if (body is! Map<String, dynamic> ||
            (body['role'] != 'CLIENT' && body['role'] != 'ADMIN')) {
          return LoginResult.failure(
            'Le serveur a renvoyé un rôle utilisateur invalide.',
          );
        }
        return LoginResult.success(body['role'] as String);
      }
      if (response.statusCode == 401) {
        return LoginResult.failure('Identifiant ou mot de passe incorrect.');
      }
      return LoginResult.failure('Impossible de vous connecter. Réessayez.');
    } on TimeoutException {
      return LoginResult.failure('Le serveur met trop de temps à répondre.');
    } on http.ClientException {
      return LoginResult.failure(
        'Impossible de contacter le serveur. Vérifiez que le backend est démarré.',
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final result = await _login();
    if (!mounted) return;
    setState(() => _loading = false);

    if (!result.isSuccess) {
      setState(() => _errorMessage = result.message);
      return;
    }

    final expectedRole = _isAdmin ? 'ADMIN' : 'CLIENT';
    if (result.role != expectedRole) {
      setState(
        () => _errorMessage = _isAdmin
            ? 'Ce compte n’est pas administrateur.'
            : 'Ce compte est administrateur. Sélectionnez Administrateur.',
      );
      return;
    }

    if (result.role == 'CLIENT') {
      final email = _identifierController.text.trim();
      context.read<DepositProvider>().setCredentials(
        email: email,
        password: _passwordController.text,
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ClientHomeScreen(
            email: email,
            password: _passwordController.text,
          ),
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => AdminRequestsScreen(
            identifier: _identifierController.text.trim(),
            password: _passwordController.text,
          ),
        ),
      );
    }
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF4F7F5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final identifierLabel = _isAdmin
        ? 'Adresse e-mail ou matricule'
        : 'Adresse e-mail';
    return Scaffold(
      backgroundColor: const Color(0xFF0E8A5D),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Card(
              margin: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'EasyBank',
                        style: TextStyle(
                          color: Color(0xFF0E8A5D),
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 32),
                      const Text(
                        'Heureux de vous revoir',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isAdmin
                            ? 'Connectez-vous à votre espace administrateur.'
                            : 'Connectez-vous pour accéder à votre espace.',
                        style: const TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 24),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('Client')),
                          ButtonSegment(
                            value: true,
                            label: Text('Administrateur'),
                          ),
                        ],
                        selected: {_isAdmin},
                        onSelectionChanged: (value) {
                          setState(() {
                            _isAdmin = value.first;
                            _errorMessage = null;
                          });
                        },
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _identifierController,
                        keyboardType: _isAdmin
                            ? TextInputType.text
                            : TextInputType.emailAddress,
                        decoration: _decoration(identifierLabel),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? '$identifierLabel obligatoire.'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _hidePassword,
                        decoration: _decoration('Mot de passe').copyWith(
                          suffixIcon: IconButton(
                            icon: Icon(
                              _hidePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () =>
                                setState(() => _hidePassword = !_hidePassword),
                          ),
                        ),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Le mot de passe est obligatoire.'
                            : null,
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ],
                      const SizedBox(height: 22),
                      FilledButton(
                        onPressed: _loading ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0E8A5D),
                          minimumSize: const Size.fromHeight(50),
                        ),
                        child: _loading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text('Se connecter'),
                      ),
                      if (!_isAdmin) ...[
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () =>
                              Navigator.of(context).pushNamed('/register'),
                          child: const Text('Créer un compte'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
