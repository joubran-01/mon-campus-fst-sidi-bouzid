import 'package:flutter/material.dart';
import 'app_shell.dart';
import 'data/club_data.dart';
import 'screens/admin_screen.dart';
import 'screens/club_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'theme/app_colors.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AppUser? _user;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    AuthService.currentUser().then((user) {
      if (!mounted) return;
      setState(() {
        _user = user;
        _loading = false;
      });
    });
  }

  void _setUser(AppUser user) => setState(() => _user = user);

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    setState(() => _user = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFEAEAEA)),
                ),
                child: Image.asset(ClubData.fstLogoAsset, fit: BoxFit.contain),
              ),
              const SizedBox(height: 16),
              const Text('Mon Campus',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              const Text('FST Sidi Bouzid',
                  style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 18),
              const CircularProgressIndicator(),
            ],
          ),
        ),
      );
    }

    final user = _user;
    if (user == null) return LoginScreen(onLoggedIn: _setUser);
    if (user.isAdmin) return AdminScreen(user: user, onLogout: _logout);
    if (user.isClub) return ClubScreen(user: user, onLogout: _logout);
    return AppShell(user: user, onLogout: _logout);
  }
}
