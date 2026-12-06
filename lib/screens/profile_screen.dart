import 'package:flutter/material.dart';
import '../data/club_data.dart';
import '../data/schedule_data.dart';
import '../config/auth_config.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends StatelessWidget {
  final AppUser user;
  final VoidCallback onLogout;

  const ProfileScreen({super.key, required this.user, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final group = ScheduleData.byId(user.groupId);
    final initial = user.name.trim().isEmpty
        ? '?'
        : user.name.trim().substring(0, 1).toUpperCase();
    final roleLabel = user.isAdmin
        ? 'Administration'
        : user.isClub
            ? 'Club'
            : 'Étudiant';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionTitle(title: 'Profil', subtitle: 'Informations du compte'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor:
                      user.isAdmin ? AppColors.pink : AppColors.yellow,
                  child: Text(initial,
                      style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: AppColors.black)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name,
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800)),
                      Text(user.email,
                          style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                ),
                if (user.isClub && user.clubLogoAsset.isNotEmpty)
                  SizedBox(width: 44, height: 44, child: Image.asset(user.clubLogoAsset, fit: BoxFit.contain)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(leading: const Icon(Icons.badge_outlined), title: const Text('Type de compte'), subtitle: Text(roleLabel)),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.groups_outlined), title: const Text('Classe / Groupe'), subtitle: Text(user.isAdmin ? 'Toutes les classes' : user.isClub ? user.clubName : (group?.name ?? user.groupName))),
              const Divider(height: 1),
              ListTile(leading: Icon(user.emailVerified ? Icons.verified_user_outlined : Icons.mark_email_unread_outlined), title: const Text('Vérification email'), subtitle: Text(user.emailVerified ? 'Email vérifié' : 'Email non vérifié')),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.phonelink_lock_outlined), title: const Text('Sécurité appareil'), subtitle: Text(!AuthConfig.bindToSingleDevice ? 'Multi-appareil autorisé (selon configuration serveur)' : (user.deviceId.isEmpty ? 'Compte démo (non lié)' : 'Compte lié à cet appareil uniquement'))),
              const Divider(height: 1),
              const ListTile(leading: Icon(Icons.notifications_outlined), title: Text('Rappels'), subtitle: Text('Notifications locales 15 min avant cours/examens')),
              const Divider(height: 1),
              const ListTile(leading: Icon(Icons.info_outline), title: Text('Version'), subtitle: Text('Mon Campus - Hackathon FST Sidi Bouzid')),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Image.asset(ClubData.fstLogoAsset, width: 36, height: 36),
                const SizedBox(width: 10),
                const Expanded(child: Text('À propos', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
              ]),
              const SizedBox(height: 10),
              const Text(
                'Mon Campus centralise les emplois du temps officiels de toutes les classes, les annonces (administration et clubs), les salles libres, les demandes des clubs et un assistant pour simplifier la vie étudiante à la FST.',
                style: TextStyle(color: AppColors.muted, height: 1.35),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () async {
            final navigator = Navigator.of(context);
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Se déconnecter ?'),
                content: const Text('Tu devras te reconnecter pour accéder à l’app.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Se déconnecter')),
                ],
              ),
            );
            if (confirm == true) {
              navigator.pop();
              onLogout();
            }
          },
          icon: const Icon(Icons.logout),
          label: const Text('Se déconnecter'),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, padding: const EdgeInsets.symmetric(vertical: 14)),
        ),
      ],
    );
  }
}

