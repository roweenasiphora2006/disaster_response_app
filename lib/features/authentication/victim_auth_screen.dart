import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../demo/goalpara_screen.dart';

const String _apiBase = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8000',
);

class VictimAuthScreen extends StatefulWidget {
  const VictimAuthScreen({super.key});

  @override
  State<VictimAuthScreen> createState() => _VictimAuthScreenState();
}

class _VictimAuthScreenState extends State<VictimAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _bloodGroup = TextEditingController(text: 'O+');
  final _password = TextEditingController();
  final _contactName = TextEditingController();
  final _contactPhone = TextEditingController();
  final _relationship = TextEditingController();
  bool _registerMode = false;
  bool _loading = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _bloodGroup.dispose();
    _password.dispose();
    _contactName.dispose();
    _contactPhone.dispose();
    _relationship.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await http
        .post(
          Uri.parse('$_apiBase$path'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 12));

    final decoded = jsonDecode(response.body);
    final result = Map<String, dynamic>.from(decoded as Map);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(result['error'] ?? 'Request failed.');
    }
    return result;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (_registerMode) {
        await _post('/auth/register', {
          'name': _name.text.trim(),
          'phone': _phone.text.trim(),
          'blood_group': _bloodGroup.text.trim(),
          'password': _password.text,
          'contact_name': _contactName.text.trim(),
          'contact_phone': _contactPhone.text.trim(),
          'relationship': _relationship.text.trim(),
        });
      }

      final login = await _post('/auth/login', {
        'phone': _phone.text.trim(),
        'password': _password.text,
      });
      final token = login['token']?.toString();
      if (token == null || token.isEmpty) {
        throw Exception('Login succeeded but no session token was returned.');
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => GoalparaScreen(rescuer: false, authToken: token),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType keyboard = TextInputType.text,
    bool obscure = false,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        obscureText: obscure,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator:
            validator ??
            (value) => (value == null || value.trim().isEmpty)
                ? 'Please enter $label'
                : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xff123b5d);
    return Scaffold(
      appBar: AppBar(title: const Text('Victim Access')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.health_and_safety, size: 58, color: navy),
                  const SizedBox(height: 12),
                  Text(
                    _registerMode ? 'Create victim account' : 'Victim login',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold, color: navy),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _registerMode
                        ? 'Add your details and an emergency contact.'
                        : 'Sign in to access the Goalpara rescue exercise.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  if (_registerMode) ...[_field(_name, 'Full name')],
                  _field(
                    _phone,
                    'Phone number',
                    keyboard: TextInputType.phone,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter your phone number'
                        : null,
                  ),
                  if (_registerMode) ...[
                    _field(_bloodGroup, 'Blood group'),
                    _field(_contactName, 'Emergency contact name'),
                    _field(
                      _contactPhone,
                      'Emergency contact phone',
                      keyboard: TextInputType.phone,
                    ),
                    _field(_relationship, 'Relationship'),
                  ],
                  TextFormField(
                    controller: _password,
                    obscureText: _hidePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => _hidePassword = !_hidePassword),
                        icon: Icon(
                          _hidePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Enter your password';
                      if (_registerMode && v.length < 6) {
                        return 'Use at least 6 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  if (_error != null) ...[
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                  ],
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: navy,
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_registerMode ? 'Register & continue' : 'Login'),
                  ),
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => setState(() {
                            _registerMode = !_registerMode;
                            _error = null;
                          }),
                    child: Text(
                      _registerMode
                          ? 'Already registered? Login'
                          : 'New victim? Create an account',
                    ),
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
