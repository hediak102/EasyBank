import 'package:flutter/material.dart';

import '../../account/screens/account_request_screen.dart';

class TemporaryIdentificationScreen extends StatefulWidget {
  const TemporaryIdentificationScreen({super.key});

  @override
  State<TemporaryIdentificationScreen> createState() =>
      _TemporaryIdentificationScreenState();
}

class _TemporaryIdentificationScreenState
    extends State<TemporaryIdentificationScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _continue() {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AccountRequestScreen(
          email: _email.text.trim(),
          password: _password.text,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('EasyBank')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Accéder à votre demande',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Utilisez les informations d’un compte déjà créé.'),
            const SizedBox(height: 24),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Adresse e-mail'),
            ),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Mot de passe'),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _continue, child: const Text('Continuer')),
          ],
        ),
      ),
    );
  }
}
