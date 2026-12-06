import '../data/demo_data.dart';
import '../data/schedule_data.dart';
import '../models/campus_models.dart';
import '../models/schedule_models.dart';
import '../services/announcement_store.dart';
import '../services/room_store.dart';

class AssistantService {
  static Future<String> answer(String input, {String? groupName}) async {
    final q = _normalize(input);
    if (q.isEmpty) {
      return 'Pose-moi une question sur les cours, examens, salles, annonces ou les démarches administratives.';
    }

    final group = ScheduleData.byName(groupName ?? '') ?? ScheduleData.groups.first;

    if (_hasAny(q, ['prochain cours', 'cours prochain', 'prochain seance', 'prochaine seance'])) {
      final next = _nextCourse(group.courses);
      if (next == null) return 'Je ne trouve pas de prochaine séance pour ${group.name}.';
      return 'Ton prochain cours (${group.name}) est "${next.title}" ${_dayName(next.dayOfWeek)} à ${next.start} en ${next.room}${next.teacher.isNotEmpty ? ' avec ${next.teacher}' : ''}.';
    }

    if (_hasAny(q, ['aujourdhui', 'aujourd hui', 'programme du jour', 'cours du jour', 'emploi du temps', 'planning'])) {
      final now = DateTime.now();
      final today = group.courses.where((c) => c.dayOfWeek == now.weekday).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
      if (today.isEmpty) {
        return 'Aucun cours prévu aujourd’hui pour ${group.name}. C’est un bon moment pour réviser ou trouver une salle libre.';
      }
      final lines = today.map((c) => '• ${c.start}-${c.end} : ${c.title} (${c.room})').join('\n');
      return 'Voici ton planning d’aujourd’hui pour ${group.name} :\n$lines';
    }

    if (q.contains('examen')) {
      final exams = DemoData.exams();
      if (_hasAny(q, ['demain'])) {
        final now = DateTime.now();
        final tomorrow = DateTime(now.year, now.month, now.day + 1);
        final match = exams.where((e) {
          final d = DateTime(e.dateTime.year, e.dateTime.month, e.dateTime.day);
          return d == tomorrow;
        }).toList();
        if (match.isNotEmpty) {
          final e = match.first;
          return 'Ton examen de demain est "${e.title}" à ${_hm(e.dateTime)} en salle ${e.room}. ${e.note}';
        }
        return 'Aucun examen prévu demain dans les données actuelles.';
      }
      final upcoming = exams.where((e) => e.dateTime.isAfter(DateTime.now())).toList()
        ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
      if (upcoming.isNotEmpty) {
        final e = upcoming.first;
        return 'Le prochain examen est "${e.title}" le ${_date(e.dateTime)} à ${_hm(e.dateTime)} en salle ${e.room}.';
      }
      return 'Je ne vois pas d’examen à venir pour le moment.';
    }

    if (_hasAny(q, ['salle', 'libre', 'reviser', 'revision', 'disponible'])) {
      final rooms = await RoomStore.load();
      final free = rooms.where((r) => r.isFree).toList();
      if (free.isEmpty) {
        return 'Aucune salle n’est marquée libre pour le moment. Consulte l’onglet Salles pour voir les prochaines disponibilités.';
      }
      final names = free.map((r) => '${r.name} (${r.building})').join(', ');
      return 'Les salles libres actuellement sont : $names. Tu peux voir les détails dans l’onglet Salles.';
    }

    if (_hasAny(q, ['annonce', 'nouvelle', 'info', 'actualite', 'notification'])) {
      final anns = await AnnouncementStore.load();
      if (anns.isEmpty) return 'Il n’y a pas d’annonce pour le moment.';
      final a = anns.first;
      return 'La dernière annonce est "${a.title}" (${a.category}, publiée par ${a.authorName}). Ouvre l’onglet Annonces pour lire le détail.';
    }

    if (_hasAny(q, ['administration', 'scolarite', 'contact', 'bureau', 'inscription'])) {
      return 'Pour l’administration ou la scolarité, adresse-toi au bureau de la FST Sidi Bouzid aux horaires ouvrables. Tu peux aussi consulter les annonces officielles dans l’onglet Annonces.';
    }

    if (_hasAny(q, ['club', 'acm', 'evox', 'air', 'evenement', 'formation', 'competition'])) {
      return 'Les clubs ACM FST, EVOX et AIR-FST publient leurs événements dans l’onglet Annonces. Pour participer, suis l’annonce du club concerné.';
    }

    if (_hasAny(q, ['bibliotheque', 'biblio', 'ouverte'])) {
      return 'La bibliothèque est ouverte samedi de 9h à 13h pendant la période de révision (selon la dernière annonce).';
    }

    FaqItem? best;
    var bestScore = 0;
    for (final item in DemoData.faq) {
      var score = 0;
      for (final k in item.keywords) {
        final nk = _normalize(k);
        if (nk.isNotEmpty && q.contains(nk)) score += 2;
      }
      for (final word in _normalize(item.question).split(' ')) {
        if (word.length > 3 && q.contains(word)) score += 1;
      }
      if (score > bestScore) {
        bestScore = score;
        best = item;
      }
    }
    if (best != null && bestScore >= 2) return best.answer;

    return "Je n'ai pas bien compris ta demande. Tu peux me demander par exemple :\n• \"Quel est mon prochain cours ?\"\n• \"Mon planning d'aujourd'hui\"\n• \"Où est mon examen de demain ?\"\n• \"Quelles salles sont libres ?\"\n• \"Quelle est la dernière annonce ?\"";
  }

  static Course? _nextCourse(List<Course> courses) {
    final now = DateTime.now();
    final upcoming = <MapEntry<int, Course>>[];
    for (final c in courses) {
      final parts = c.start.split(':');
      final h = int.tryParse(parts.first) ?? 0;
      final m = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
      var deltaDays = c.dayOfWeek - now.weekday;
      var dt = DateTime(now.year, now.month, now.day, h, m).add(Duration(days: deltaDays));
      if (dt.isBefore(now)) dt = dt.add(const Duration(days: 7));
      upcoming.add(MapEntry(dt.millisecondsSinceEpoch, c));
    }
    if (upcoming.isEmpty) return null;
    upcoming.sort((a, b) => a.key.compareTo(b.key));
    return upcoming.first.value;
  }

  static bool _hasAny(String q, List<String> words) =>
      words.any((w) => q.contains(_normalize(w)));

  static String _normalize(String s) {
    return s
        .toLowerCase()
        .replaceAll(RegExp(r'[àâä]'), 'a')
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[îï]'), 'i')
        .replaceAll(RegExp(r'[ôö]'), 'o')
        .replaceAll(RegExp(r'[ùûü]'), 'u')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r"[^a-z0-9 ]"), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _hm(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  static String _date(DateTime dt) => '${dt.day}/${dt.month}/${dt.year}';

  static String _dayName(int day) {
    const names = {
      DateTime.monday: 'lundi',
      DateTime.tuesday: 'mardi',
      DateTime.wednesday: 'mercredi',
      DateTime.thursday: 'jeudi',
      DateTime.friday: 'vendredi',
      DateTime.saturday: 'samedi',
      DateTime.sunday: 'dimanche',
    };
    return names[day] ?? '';
  }
}
