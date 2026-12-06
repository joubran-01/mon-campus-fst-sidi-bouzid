class ClubJoinRequest {
  final String id;
  final String studentEmail;
  final String studentName;
  final String clubId;
  final String clubName;
  final String status; // pending | approved | rejected
  final DateTime createdAt;
  final String note;

  const ClubJoinRequest({
    required this.id,
    required this.studentEmail,
    required this.studentName,
    required this.clubId,
    required this.clubName,
    required this.status,
    required this.createdAt,
    this.note = '',
  });

  ClubJoinRequest copyWith({String? status, String? note}) => ClubJoinRequest(
        id: id,
        studentEmail: studentEmail,
        studentName: studentName,
        clubId: clubId,
        clubName: clubName,
        status: status ?? this.status,
        createdAt: createdAt,
        note: note ?? this.note,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'studentEmail': studentEmail,
        'studentName': studentName,
        'clubId': clubId,
        'clubName': clubName,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
        'note': note,
      };

  factory ClubJoinRequest.fromJson(Map<String, dynamic> j) => ClubJoinRequest(
        id: j['id'] as String,
        studentEmail: j['studentEmail'] as String? ?? '',
        studentName: j['studentName'] as String? ?? '',
        clubId: j['clubId'] as String? ?? '',
        clubName: j['clubName'] as String? ?? '',
        status: j['status'] as String? ?? 'pending',
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
        note: j['note'] as String? ?? '',
      );
}
