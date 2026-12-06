import 'package:flutter/material.dart';
import '../data/club_data.dart';
import '../config/auth_config.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final ValueChanged<AppUser> onLoggedIn;
  const LoginScreen({super.key, required this.onLoggedIn});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String _role = 'student'; // student | admin | club
  String _selectedClubId = ClubData.clubs.first.id;
  bool _hidePassword = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final email = _role == 'club'
        ? (ClubData.byId(_selectedClubId)?.email ?? '')
        : _email.text;
    final res = await AuthService.login(
      email: email,
      password: _password.text,
      role: _role,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (res.user == null) {
      setState(() => _error = res.error ?? 'Connexion impossible.');
      return;
    }
    widget.onLoggedIn(res.user!);
  }

  Future<void> _openRegister() async {
    final user = await Navigator.of(context).push<AppUser>(
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
    if (user != null && mounted) widget.onLoggedIn(user);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _brandHeader(),
                  const SizedBox(height: 22),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('Connexion',
                                style: TextStyle(
                                    fontSize: 22, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 4),
                            const Text(
                              'Choisis ton espace : étudiant, administration ou club.',
                              style: TextStyle(color: AppColors.muted),
                            ),
                            const SizedBox(height: 16),
                            _roleSelector(),
                            const SizedBox(height: 16),
                            if (_role == 'club') _clubSelector() else _emailField(),
                            const SizedBox(height: 12),
                            _passwordField(),
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              _errorBox(),
                            ],
                            const SizedBox(height: 18),
                            FilledButton(
                              onPressed: _loading ? null : _login,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.black,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 15),
                              ),
                              child: _loading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white))
                                  : const Text('Se connecter'),
                            ),
                            if (_role != 'club') ...[
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _openRegister,
                                icon: const Icon(Icons.person_add_alt_1),
                                label: const Text('Créer un nouveau compte'),
                                style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),
                            _demoHint(),
                          ],
                        ),
                      ),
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

  Widget _brandHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.yellow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Image.asset(ClubData.fstLogoAsset, fit: BoxFit.contain),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mon Campus',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: AppColors.black)),
                Text('FST Sidi Bouzid • Étudiant, Administration, Club',
                    style: TextStyle(color: AppColors.black, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _roleSelector() {
    return Row(
      children: [
        Expanded(child: _roleCard('Étudiant', Icons.school_outlined, 'student', AppColors.blue)),
        const SizedBox(width: 8),
        Expanded(child: _roleCard('Administration', Icons.admin_panel_settings_outlined, 'admin', AppColors.pink)),
        const SizedBox(width: 8),
        Expanded(child: _roleCard('Club', Icons.groups_2_outlined, 'club', const Color(0xFF7A4DFF))),
      ],
    );
  }

  Widget _roleCard(String label, IconData icon, String value, Color color) {
    final selected = _role == value;
    return InkWell(
      onTap: () => setState(() => _role = value),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: selected ? color : const Color(0xFFE3E3E3),
              width: selected ? 2 : 1),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? color : AppColors.muted, size: 22),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? color : AppColors.black,
                    fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _clubSelector() {
    return DropdownButtonFormField<String>(
      value: _selectedClubId,
      decoration: const InputDecoration(
        labelText: 'Nom du club',
        prefixIcon: Icon(Icons.groups_2_outlined),
      ),
      items: ClubData.clubs
          .map((c) => DropdownMenuItem(
                value: c.id,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.white,
                      backgroundImage: AssetImage(c.logoAsset),
                    ),
                    const SizedBox(width: 10),
                    Text(c.name),
                  ],
                ),
              ))
          .toList(),
      onChanged: (v) => setState(() => _selectedClubId = v ?? _selectedClubId),
    );
  }

  Widget _emailField() {
    return TextFormField(
      controller: _email,
      keyboardType: TextInputType.emailAddress,
      decoration: const InputDecoration(
        labelText: 'Email',
        prefixIcon: Icon(Icons.mail_outline),
      ),
      validator: (v) =>
          (v == null || !v.contains('@')) ? 'Entre un email valide' : null,
    );
  }

  Widget _passwordField() {
    return TextFormField(
      controller: _password,
      obscureText: _hidePassword,
      decoration: InputDecoration(
        labelText: 'Mot de passe',
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          onPressed: () => setState(() => _hidePassword = !_hidePassword),
          icon: Icon(_hidePassword
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined),
        ),
      ),
      validator: (v) =>
          (v == null || v.length < 4) ? 'Mot de passe trop court' : null,
      onFieldSubmitted: (_) => _login(),
    );
  }

  Widget _errorBox() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(_error!,
          style: const TextStyle(color: AppColors.danger, fontSize: 13)),
    );
  }

  Widget _demoHint() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Comptes de démonstration',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 4),
          const Text('Étudiant : sara@fst.tn / 123456',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const Text('Administration : admin@fst.tn / admin123',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const Text('Clubs : ACM / EVOX / AIR-FST (acm123 / evox123 / air123)',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 6),
          Text(AuthConfig.firebaseConfigured
              ? 'Nouveau compte : vérification par lien email (compte utilisable sur un autre téléphone).'
              : (AuthConfig.bindToSingleDevice
                  ? 'Nouveau compte : vérification par code email + lié à un seul appareil.'
                  : 'Nouveau compte : vérification par code/lien email (mode officiel pour multi-téléphone).'),
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      ),
    );
  }
}




