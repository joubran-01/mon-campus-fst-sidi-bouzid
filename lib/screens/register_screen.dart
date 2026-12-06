import 'package:flutter/material.dart';

import '../config/auth_config.dart';
import '../data/schedule_data.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  String _role = 'student';
  String _groupId = ScheduleData.groups.first.id;
  bool _loading = false;
  bool _sent = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; _info = null; });
    final group = ScheduleData.byId(_groupId) ?? ScheduleData.groups.first;
    final res = await AuthService.startRegistration(
      name: _name.text,
      email: _email.text,
      password: _password.text,
      role: _role,
      groupId: _role == 'student' ? group.id : '',
      groupName: _role == 'student' ? group.name : '',
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _sent = res.ok;
      _error = res.error;
      _info = res.ok
          ? (res.emailLinkSent
              ? "Lien de vérification envoyé à ${res.email}. Ouvrez le lien dans votre email, puis revenez ici et appuyez sur \"J'ai vérifié mon email\"."
              : "Compte créé (mode démo). Vous pouvez vous connecter.")
          : null;
    });
  }

  Future<void> _resend() async {
    setState(() { _loading = true; _error = null; });
    final res = await AuthService.resendVerificationEmailForCurrent();
    if (!mounted) return;
    setState(() { _loading = false; _error = res.error; if (res.ok) _info = "Nouveau lien envoyé à ${res.email}."; });
  }

  Future<void> _confirm() async {
    setState(() { _loading = true; _error = null; });
    final res = await AuthService.confirmRegistration('');
    if (!mounted) return;
    setState(() => _loading = false);
    if (res.user != null) {
      Navigator.of(context).pop(res.user);
      return;
    }
    setState(() => _error = res.error ?? 'Vérification impossible.');
  }

  @override
  Widget build(BuildContext context) {
    final official = AuthConfig.useOfficialAuth;
    return Scaffold(
      appBar: AppBar(title: const Text('Créer un compte')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Inscription', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 6),
                        Text(
                          official
                              ? "Compte officiel : vérification par lien email (fonctionne sur un autre téléphone)."
                              : "Mode démo local (sans serveur).",
                          style: const TextStyle(color: AppColors.muted),
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: _name,
                          decoration: const InputDecoration(labelText: 'Nom complet', prefixIcon: Icon(Icons.badge_outlined)),
                          enabled: !_sent,
                          validator: (v) => (v == null || v.trim().length < 3) ? 'Nom trop court' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
                          enabled: !_sent,
                          validator: (v) => (v == null || !v.contains('@')) ? 'Email invalide' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _password,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Mot de passe', prefixIcon: Icon(Icons.lock_outline)),
                          enabled: !_sent,
                          validator: (v) => (v == null || v.length < 6) ? 'Minimum 6 caractères' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirmPassword,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Confirmer le mot de passe', prefixIcon: Icon(Icons.lock_outline)),
                          enabled: !_sent,
                          validator: (v) => v != _password.text ? 'Les mots de passe ne correspondent pas' : null,
                        ),
                        const SizedBox(height: 16),
                        const Text('Type de compte', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'student', label: Text('Étudiant'), icon: Icon(Icons.school_outlined)),
                            ButtonSegment(value: 'admin', label: Text('Administration'), icon: Icon(Icons.admin_panel_settings_outlined)),
                          ],
                          selected: {_role},
                          onSelectionChanged: _sent ? null : (s) => setState(() => _role = s.first),
                        ),
                        if (_role == 'student') ...[
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            value: _groupId,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Groupe / filière', prefixIcon: Icon(Icons.class_outlined)),
                            items: [
                              for (final g in ScheduleData.groups)
                                DropdownMenuItem(value: g.id, child: Text(g.name, overflow: TextOverflow.ellipsis)),
                            ],
                            onChanged: _sent ? null : (v) => setState(() => _groupId = v ?? _groupId),
                          ),
                        ],
                        const SizedBox(height: 14),
                        if (_info != null) _box(_info!, AppColors.success),
                        if (_error != null) _box(_error!, AppColors.danger),
                        if (_info != null || _error != null) const SizedBox(height: 10),
                        if (!_sent)
                          FilledButton(
                            onPressed: _loading ? null : _send,
                            child: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Créer mon compte'),
                          )
                        else ...[
                          FilledButton(
                            onPressed: _loading ? null : _confirm,
                            child: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text("J'ai vérifié mon email / Continuer"),
                          ),
                          const SizedBox(height: 8),
                          Row(children: [
                            TextButton(onPressed: _loading ? null : _resend, child: const Text('Renvoyer le lien')),
                            const Spacer(),
                            TextButton(onPressed: _loading ? null : () async { await AuthService.cancelPendingRegistration(); if (mounted) setState(() { _sent=false; _info=null; _error=null; }); }, child: const Text('Modifier')),
                          ]),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _box(String text, Color color) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: 0.25))),
        child: Text(text, style: TextStyle(color: color, fontSize: 13)),
      );
}
