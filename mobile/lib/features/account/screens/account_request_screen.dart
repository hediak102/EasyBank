import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/account_repository.dart';

class AccountRequestScreen extends StatefulWidget {
  final String email;
  final String password;

  const AccountRequestScreen({
    super.key,
    required this.email,
    required this.password,
  });

  @override
  State<AccountRequestScreen> createState() => _AccountRequestScreenState();
}

class _AccountRequestScreenState extends State<AccountRequestScreen> {
  final _repository = AccountRepository();
  final _picker = ImagePicker();
  XFile? _image;
  Uint8List? _imageBytes;
  String _type = 'COURANT';
  bool _loading = false;
  String? _message;
  bool _success = false;
  bool _acceptTerms = false;

  Future<void> _selectImage(ImageSource source) async {
    try {
      final image = await _picker.pickImage(source: source, imageQuality: 85);
      if (image == null) return;
      final bytes = await image.readAsBytes();
      setState(() {
        _image = image;
        _imageBytes = bytes;
        _message = null;
      });
    } catch (_) {
      setState(
        () => _message = 'Impossible de sélectionner la photo de la CIN.',
      );
    }
  }

  Future<void> _submit() async {
    if (_imageBytes == null || _image == null) {
      setState(() => _message = 'La photo de la CIN est obligatoire.');
      return;
    }
    setState(() {
      _loading = true;
      _message = null;
    });
    final result = await _repository.requestAccount(
      email: widget.email,
      password: widget.password,
      typeCompte: _type,
      imageBytes: _imageBytes!,
      imageName: _image!.name,
    );
    if (!mounted) return;
    if (result.isSuccess) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _loading = false;
      _success = result.isSuccess;
      _message = result.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F6),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Text(
                        'Ouvrir un compte',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Votre compte vous attend.',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Demandez un compte courant ou épargne. Un administrateur examinera votre dossier.',
                    style: TextStyle(color: Colors.black54, height: 1.4),
                  ),
                  const SizedBox(height: 24),
                  DropdownButtonFormField<String>(
                    initialValue: _type,
                    decoration: const InputDecoration(
                      labelText: 'Type de compte',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'COURANT',
                        child: Text('Compte courant · DT'),
                      ),
                      DropdownMenuItem(
                        value: 'EPARGNE',
                        child: Text('Compte épargne · DT'),
                      ),
                    ],
                    onChanged: (value) => setState(() => _type = value!),
                  ),
                  const SizedBox(height: 16),
                  if (_imageBytes == null)
                    OutlinedButton.icon(
                      onPressed: () => _selectImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Prendre une photo de la CIN'),
                    )
                  else
                    Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            _imageBytes!,
                            height: 170,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            TextButton.icon(
                              onPressed: () =>
                                  _selectImage(ImageSource.gallery),
                              icon: const Icon(Icons.refresh),
                              label: const Text('Remplacer'),
                            ),
                            TextButton.icon(
                              onPressed: () => setState(() {
                                _image = null;
                                _imageBytes = null;
                              }),
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Supprimer'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  TextButton.icon(
                    onPressed: () => _selectImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Choisir une image dans la galerie'),
                  ),
                  if (_message != null)
                    Text(
                      _message!,
                      style: TextStyle(
                        color: _success ? Colors.green : Colors.red,
                      ),
                    ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _acceptTerms,
                    onChanged: (value) =>
                        setState(() => _acceptTerms = value ?? false),
                    title: const Text(
                      "J'accepte les conditions du compte et la vérification de mon identité.",
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _loading || !_acceptTerms ? null : _submit,
                    child: _loading
                        ? const CircularProgressIndicator()
                        : const Text('Demander l’ouverture'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
