class Course {
  final String id;
  final String title;
  final String teacher;
  final String room;
  final String group;
  final int dayOfWeek; // 1=Mon ... 7=Sun
  final String start; // HH:mm
  final String end; // HH:mm
  final String type;

  const Course({
    required this.id,
    required this.title,
    required this.teacher,
    required this.room,
    required this.group,
    required this.dayOfWeek,
    required this.start,
    required this.end,
    this.type = 'Cours',
  });
}

class GroupSchedule {
  final String id;
  final String name;
  final List<Course> courses;

  const GroupSchedule({
    required this.id,
    required this.name,
    required this.courses,
  });
}

class Exam {
  final String id;
  final String title;
  final DateTime dateTime;
  final String room;
  final String group;
  final String note;

  const Exam({
    required this.id,
    required this.title,
    required this.dateTime,
    required this.room,
    required this.group,
    this.note = '',
  });
}
