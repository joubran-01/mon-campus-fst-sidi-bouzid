class CampusAnnouncement {
  final String id;
  final String title;
  final String body;
  final String category;
  final DateTime date;
  final bool isImportant;
  final String authorName;
  final String authorRole; // admin | club
  final String clubId;

  const CampusAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.date,
    this.isImportant = false,
    this.authorName = 'Administration FST',
    this.authorRole = 'admin',
    this.clubId = '',
  });

  CampusAnnouncement copyWith({
    String? title,
    String? body,
    String? category,
    DateTime? date,
    bool? isImportant,
  }) => CampusAnnouncement(
        id: id,
        title: title ?? this.title,
        body: body ?? this.body,
        category: category ?? this.category,
        date: date ?? this.date,
        isImportant: isImportant ?? this.isImportant,
        authorName: authorName,
        authorRole: authorRole,
        clubId: clubId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'category': category,
        'date': date.toIso8601String(),
        'isImportant': isImportant,
        'authorName': authorName,
        'authorRole': authorRole,
        'clubId': clubId,
      };

  factory CampusAnnouncement.fromJson(Map<String, dynamic> j) => CampusAnnouncement(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        body: j['body'] as String? ?? '',
        category: j['category'] as String? ?? 'Campus',
        date: DateTime.tryParse(j['date'] as String? ?? '') ?? DateTime.now(),
        isImportant: j['isImportant'] as bool? ?? false,
        authorName: j['authorName'] as String? ?? 'Administration FST',
        authorRole: j['authorRole'] as String? ?? 'admin',
        clubId: j['clubId'] as String? ?? '',
      );
}
