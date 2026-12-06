import '../models/schedule_models.dart';
import '../models/announcement.dart';
import '../models/campus_models.dart';

class DemoData {
  static DateTime get _now => DateTime.now();
  static DateTime _day(int addDays, int hour, int minute) {
    final d = _now.add(Duration(days: addDays));
    return DateTime(d.year, d.month, d.day, hour, minute);
  }

  static final List<Course> courses = [
    const Course(
      id: 'c1',
      title: 'Développement Mobile',
      teacher: 'M. Ben Ali',
      room: 'A1',
      group: 'L2 SI',
      dayOfWeek: DateTime.monday,
      start: '09:00',
      end: '10:30',
      type: 'Cours',
    ),
    const Course(
      id: 'c2',
      title: 'Base de données',
      teacher: 'Mme Trabelsi',
      room: 'B3',
      group: 'L2 SI',
      dayOfWeek: DateTime.monday,
      start: '11:00',
      end: '12:30',
      type: 'TD',
    ),
    const Course(
      id: 'c3',
      title: 'Réseaux',
      teacher: 'M. Gharbi',
      room: 'A2',
      group: 'L2 SI',
      dayOfWeek: DateTime.tuesday,
      start: '08:30',
      end: '10:00',
      type: 'Cours',
    ),
    const Course(
      id: 'c4',
      title: 'Java EE',
      teacher: 'Mme Kacem',
      room: 'Lab 1',
      group: 'L2 SI',
      dayOfWeek: DateTime.tuesday,
      start: '10:15',
      end: '11:45',
      type: 'TP',
    ),
    const Course(
      id: 'c5',
      title: 'Systèmes d’exploitation',
      teacher: 'M. Jlassi',
      room: 'A1',
      group: 'L2 SI',
      dayOfWeek: DateTime.wednesday,
      start: '09:00',
      end: '10:30',
      type: 'Cours',
    ),
    const Course(
      id: 'c6',
      title: 'Anglais technique',
      teacher: 'Mme Saidi',
      room: 'B2',
      group: 'L2 SI',
      dayOfWeek: DateTime.wednesday,
      start: '13:30',
      end: '15:00',
      type: 'TD',
    ),
    const Course(
      id: 'c7',
      title: 'Génie logiciel',
      teacher: 'M. Mabrouk',
      room: 'A2',
      group: 'L2 SI',
      dayOfWeek: DateTime.thursday,
      start: '10:00',
      end: '11:30',
      type: 'Cours',
    ),
    const Course(
      id: 'c8',
      title: 'Probabilités',
      teacher: 'Mme Hmida',
      room: 'B1',
      group: 'L2 SI',
      dayOfWeek: DateTime.friday,
      start: '08:30',
      end: '10:00',
      type: 'Cours',
    ),
  ];

  static List<Exam> exams() => [
        Exam(
          id: 'e1',
          title: 'Examen JEE',
          dateTime: _day(1, 11, 0),
          room: 'B3',
          group: 'L2 SI',
          note: 'Apporter la carte étudiant',
        ),
        Exam(
          id: 'e2',
          title: 'Examen Base de données',
          dateTime: _day(3, 9, 0),
          room: 'A1',
          group: 'L2 SI',
          note: 'Chapitre 1 à 5',
        ),
        Exam(
          id: 'e3',
          title: 'Examen Réseaux',
          dateTime: _day(6, 14, 0),
          room: 'A2',
          group: 'L2 SI',
          note: 'Calculatrice autorisée',
        ),
      ];

  static List<CampusAnnouncement> announcements() => [
        CampusAnnouncement(
          id: 'a1',
          title: 'Examen JEE déplacé en salle B3',
          body:
              'L’examen JEE de demain est déplacé en salle B3. Merci d’arriver 15 minutes avant le début.',
          category: 'Examens',
          date: _now.subtract(const Duration(minutes: 20)),
          isImportant: true,
        ),
        CampusAnnouncement(
          id: 'a2',
          title: 'Atelier Flutter - Club Dev',
          body:
              'Un atelier Flutter aura lieu mercredi à 16h au Lab 1. Inscription gratuite pour les étudiants FST.',
          category: 'Clubs',
          date: _now.subtract(const Duration(hours: 3)),
        ),
        CampusAnnouncement(
          id: 'a3',
          title: 'Maintenance réseau',
          body:
              'Une maintenance réseau est prévue jeudi de 12h à 14h. Le Wi-Fi peut être interrompu.',
          category: 'Administration',
          date: _now.subtract(const Duration(days: 1, hours: 2)),
        ),
        CampusAnnouncement(
          id: 'a4',
          title: 'Bibliothèque ouverte samedi',
          body:
              'La bibliothèque sera ouverte samedi de 9h à 13h pour la période de révision.',
          category: 'Campus',
          date: _now.subtract(const Duration(days: 2)),
        ),
      ];

  static List<CampusRoom> rooms = [
    const CampusRoom(
      id: 'r1',
      name: 'A1',
      building: 'Bloc A',
      capacity: 40,
      isFree: true,
      nextSlot: 'Libre jusqu’à 12:30',
      features: ['Projecteur', 'Tableaux'],
    ),
    const CampusRoom(
      id: 'r2',
      name: 'A2',
      building: 'Bloc A',
      capacity: 35,
      isFree: false,
      nextSlot: 'Occupée jusqu’à 11:45',
      features: ['Projecteur'],
    ),
    const CampusRoom(
      id: 'r3',
      name: 'B3',
      building: 'Bloc B',
      capacity: 30,
      isFree: true,
      nextSlot: 'Libre jusqu’à 14:00',
      features: ['Climatisation', 'Prises'],
    ),
    const CampusRoom(
      id: 'r4',
      name: 'Lab 1',
      building: 'Laboratoires',
      capacity: 24,
      isFree: false,
      nextSlot: 'Occupée jusqu’à 13:00',
      features: ['PC', 'Projecteur'],
    ),
    const CampusRoom(
      id: 'r5',
      name: 'B2',
      building: 'Bloc B',
      capacity: 28,
      isFree: true,
      nextSlot: 'Libre toute la matinée',
      features: ['Tableaux', 'Prises'],
    ),
  ];

  static final List<FaqItem> faq = [
    FaqItem(
      question: 'Où est mon examen de demain ?',
      answer: 'Ton prochain examen est l’Examen JEE, demain à 11:00 en salle B3.',
      keywords: ['examen', 'demain', 'où', 'ou', 'jee', 'salle'],
    ),
    FaqItem(
      question: 'Quelles salles sont libres ?',
      answer:
          'Les salles actuellement libres sont A1, B3 et B2. Ouvre l’onglet Salles pour voir les détails.',
      keywords: ['salle', 'libre', 'réviser', 'reviser', 'disponible'],
    ),
    FaqItem(
      question: 'Quel est mon prochain cours ?',
      answer:
          'Consulte l’onglet Emploi du temps : la section “Aujourd’hui” affiche tes prochains cours et rappels.',
      keywords: ['cours', 'prochain', 'emploi', 'temps', 'aujourd'],
    ),
    FaqItem(
      question: 'Comment contacter l’administration ?',
      answer:
          'Pour l’administration, consulte le bureau de scolarité de la FST Sidi Bouzid aux horaires ouvrables ou vérifie les annonces du campus.',
      keywords: ['administration', 'scolarité', 'scolarite', 'contact', 'bureau'],
    ),
    FaqItem(
      question: 'Quand est la bibliothèque ouverte ?',
      answer:
          'La bibliothèque est ouverte samedi de 9h à 13h pendant la période de révision, selon la dernière annonce.',
      keywords: ['bibliothèque', 'bibliotheque', 'ouverte', 'horaire', 'samedi'],
    ),
  ];
}


