import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/demo_data.dart';
import '../models/schedule_models.dart';
import '../services/reminder_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class ScheduleScreen extends StatefulWidget {
  final GroupSchedule group;
  final bool showReminders;

  const ScheduleScreen({
    super.key,
    required this.group,
    this.showReminders = true,
  });

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late final List<Exam> _exams;
  final Set<String> _reminded = {};
  bool _scheduling = false;

  @override
  void initState() {
    super.initState();
    _exams = DemoData.exams()..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  List<Course> get _todayCourses {
    final day = DateTime.now().weekday;
    final list =
        widget.group.courses.where((c) => c.dayOfWeek == day).toList();
    list.sort((a, b) => a.start.compareTo(b.start));
    return list;
  }

  List<Course> get _weekCourses {
    final list = List<Course>.from(widget.group.courses);
    list.sort((a, b) {
      final byDay = a.dayOfWeek.compareTo(b.dayOfWeek);
      if (byDay != 0) return byDay;
      return a.start.compareTo(b.start);
    });
    return list;
  }

  Future<void> _scheduleAllReminders() async {
    setState(() => _scheduling = true);
    try {
      final now = DateTime.now();
      for (final exam in _exams) {
        final id = exam.id.hashCode & 0x7fffffff;
        await ReminderService.instance.scheduleReminder(
          id: id,
          title: 'Rappel examen: ${exam.title}',
          body: '${DateFormat('HH:mm').format(exam.dateTime)} - salle ${exam.room}',
          eventTime: exam.dateTime,
        );
        _reminded.add('exam-${exam.id}');
      }
      for (final course in _todayCourses) {
        final parts = course.start.split(':');
        final event = DateTime(now.year, now.month, now.day,
            int.parse(parts[0]), int.parse(parts[1]));
        if (event.isAfter(now)) {
          final id = course.id.hashCode & 0x7fffffff;
          await ReminderService.instance.scheduleReminder(
            id: id,
            title: 'Rappel cours: ${course.title}',
            body: '${course.start} - salle ${course.room}',
            eventTime: event,
          );
          _reminded.add('course-${course.id}');
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rappels locaux programmés (15 min avant).')),
      );
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de programmer les rappels: $e')),
      );
    } finally {
      if (mounted) setState(() => _scheduling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = _todayCourses;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionTitle(
          title: 'Emploi du temps',
          subtitle: '${widget.group.name} • Semestre 1 • 2026/2027',
          trailing: widget.showReminders
              ? FilledButton.icon(
                  onPressed: _scheduling ? null : _scheduleAllReminders,
                  icon: _scheduling
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.notifications_active_outlined),
                  label: const Text('Rappels'),
                )
              : null,
        ),
        _buildToday(today),
        const SizedBox(height: 20),
        const SectionTitle(
          title: 'Prochains examens',
          subtitle: 'Sois prévenu 15 minutes avant',
        ),
        ..._exams.map(_examCard),
        const SizedBox(height: 20),
        SectionTitle(
          title: 'Semaine',
          subtitle: '${_weekCourses.length} séances pour ${widget.group.name}',
        ),
        ..._weekCourses.map(_courseCard),
      ],
    );
  }

  Widget _buildToday(List<Course> today) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.yellow.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.today, color: AppColors.black),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Aujourd’hui • ${DateFormat('EEEE d MMMM', 'fr_FR').format(DateTime.now())}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (today.isEmpty)
              const Text(
                  'Aucun cours prévu aujourd’hui. Profite-en pour réviser !',
                  style: TextStyle(color: AppColors.muted))
            else
              ...today.map((c) => _todayCourseTile(c)),
          ],
        ),
      ),
    );
  }

  Widget _todayCourseTile(Course c) {
    final reminded = _reminded.contains('course-${c.id}');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 54,
            child: Text(c.start,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${c.type} • ${c.room} • ${c.teacher}',
                    style: const TextStyle(
                        color: AppColors.muted, fontSize: 13)),
              ],
            ),
          ),
          if (reminded)
            const Icon(Icons.notifications_active,
                color: AppColors.blue, size: 20),
        ],
      ),
    );
  }

  Widget _examCard(Exam e) {
    final df = DateFormat('EEE d MMM • HH:mm', 'fr_FR');
    final reminded = _reminded.contains('exam-${e.id}');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.pink.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.event_note, color: AppColors.pink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.title,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text('${df.format(e.dateTime)} • Salle ${e.room}',
                        style: const TextStyle(color: AppColors.muted)),
                    if (e.note.isNotEmpty)
                      Text(e.note,
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 12)),
                  ],
                ),
              ),
              StatusChip(
                label: reminded ? 'Rappel actif' : 'À venir',
                color: reminded ? AppColors.blue : AppColors.pink,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _courseCard(Course c) {
    const days = ['', 'Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: AppColors.blue.withValues(alpha: 0.12),
            child: Text(days[c.dayOfWeek],
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.blue)),
          ),
          title: Text(c.title,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${c.start}-${c.end} • ${c.room} • ${c.teacher}'),
          trailing: StatusChip(label: c.type, color: AppColors.black),
        ),
      ),
    );
  }
}
