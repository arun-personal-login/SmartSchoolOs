import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/ui.dart';

class LoginScreen extends StatefulWidget {
  final ApiService api;
  final void Function(AuthUser user) onSignedIn;
  const LoginScreen({super.key, required this.api, required this.onSignedIn});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  String _role = 'Parent';
  bool _register = false;
  bool _busy = false;
  String? _error;

  static const _roles = ['Parent','Student','Teacher'];

  @override
  void dispose() { _name.dispose(); _email.dispose(); _phone.dispose(); _password.dispose(); super.dispose(); }

  Future<void> _submit() async {
    setState(() { _busy = true; _error = null; });
    try {
      final user = _register
          ? await widget.api.register(name: _name.text.trim(), email: _email.text.trim(), phone: _phone.text.trim(), password: _password.text, role: _role)
          : await widget.api.login(_email.text.trim(), _password.text);
      widget.onSignedIn(user);
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('ApiException: ', ''); });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = const Color(0xFF4F46E5);
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Container(width: 52, height: 52, decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF4F46E5), Color(0xFFC026D3)]),
                borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.auto_stories, color: Colors.white)),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('SmartSchool OS', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: kInk)),
                Text('Sign in to your school workspace', style: TextStyle(color: kMuted)),
              ])),
            ]),
            const SizedBox(height: 20),
            SectionCard(title: _register ? 'Create account' : 'Sign in', child: Column(children: [
              if (_register) ...[
                TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full name', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(controller: _phone, decoration: const InputDecoration(labelText: 'Phone (optional)', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(value: _role, decoration: const InputDecoration(labelText: 'Role', border: OutlineInputBorder()),
                  items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                  onChanged: (v) => setState(() => _role = v ?? _role)),
                const SizedBox(height: 10),
              ],
              TextField(controller: _email, keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(controller: _password, obscureText: true,
                decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder())),
              if (_error != null) Padding(padding: const EdgeInsets.only(top: 10),
                child: Text(_error!, style: const TextStyle(color: kBad, fontWeight: FontWeight.w600))),
              const SizedBox(height: 14),
              SizedBox(width: double.infinity, child: ElevatedButton(
                onPressed: _busy ? null : _submit,
                style: ElevatedButton.styleFrom(backgroundColor: c, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                child: Text(_busy ? 'Please wait…' : (_register ? 'Create account' : 'Sign in'),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              )),
              const SizedBox(height: 8),
              TextButton(onPressed: () => setState(() { _register = !_register; _error = null; }),
                child: Text(_register ? 'Already have an account? Sign in' : 'New here? Create an account')),
              const SizedBox(height: 6),
              const Text('Admin-managed accounts can also be created from User Management. Default seeded admin: admin@smartschool.local / Admin@123 (change after first login).',
                style: TextStyle(fontSize: 11, color: kMuted), textAlign: TextAlign.center),
            ])),
          ],
        )),
      ))),
    );
  }
}
