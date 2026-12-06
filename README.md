# Mon Campus – FST Sidi Bouzid

Application mobile Flutter (Android) pour centraliser la vie du campus à la Faculté des Sciences et Techniques de Sidi Bouzid.

## Fonctionnalités
- **3 espaces** : Étudiant / Administration / Club (ACM, EVOX, AIR-FST)
- **Étudiant** : emploi du temps par groupe, annonces, salles (consultation), assistant IA, demandes d’adhésion aux clubs
- **Club** : publier/modifier/supprimer ses annonces, envoyer des demandes à l’administration, gérer les demandes d’adhésion
- **Administration** : gestion des annonces, gestion des salles, traitement des demandes des clubs
- **Authentification** : Firebase Auth (lien de vérification email) + profils Firestore
- **Données campus** : salles/annonces/demandes synchronisées via Firestore (mode officiel)

## Comptes de démonstration
- Étudiant : `sara@fst.tn` / `123456`
- Administration : `admin@fst.tn` / `admin123`
- Clubs : `acm@fst.tn` / `acm123`, `evox@fst.tn` / `evox123`, `airfst@fst.tn` / `air123`

## Lancer le projet
```bash
flutter pub get
flutter run
```

## Configuration Firebase (mode officiel)
La configuration est dans `lib/config/auth_config.dart`.
À activer côté Firebase Console :
- Authentication > Email/Password
- Firestore Database (collections : `users`, `announcements`, `rooms`, `club_requests`, `club_join_requests`)

## Build APK
```bash
flutter build apk --release
```
