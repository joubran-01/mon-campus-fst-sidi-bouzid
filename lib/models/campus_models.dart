class CampusRoom {
  final String id;
  final String name;
  final String building;
  final int capacity;
  final bool isFree;
  final String nextSlot;
  final List<String> features;

  const CampusRoom({
    required this.id,
    required this.name,
    required this.building,
    required this.capacity,
    required this.isFree,
    required this.nextSlot,
    this.features = const [],
  });

  CampusRoom copyWith({bool? isFree, String? nextSlot}) => CampusRoom(
        id: id,
        name: name,
        building: building,
        capacity: capacity,
        isFree: isFree ?? this.isFree,
        nextSlot: nextSlot ?? this.nextSlot,
        features: features,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'building': building,
        'capacity': capacity,
        'isFree': isFree,
        'nextSlot': nextSlot,
        'features': features,
      };

  factory CampusRoom.fromJson(Map<String, dynamic> j) => CampusRoom(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        building: j['building'] as String? ?? '',
        capacity: (j['capacity'] as num?)?.toInt() ?? 0,
        isFree: j['isFree'] as bool? ?? true,
        nextSlot: j['nextSlot'] as String? ?? '',
        features: (j['features'] as List?)?.cast<String>() ?? const [],
      );
}

class FaqItem {
  final String question;
  final String answer;
  final List<String> keywords;

  const FaqItem({
    required this.question,
    required this.answer,
    required this.keywords,
  });
}

class Club {
  final String id;
  final String name;
  final String email;
  final String password;
  final String logoAsset;
  final String description;

  const Club({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.logoAsset,
    required this.description,
  });
}

class ClubRequest {
  final String id;
  final String clubId;
  final String clubName;
  final String type;
  final String title;
  final String description;
  final String date;
  final String status; // pending | approved | rejected
  final DateTime createdAt;
  final String adminNote;

  const ClubRequest({
    required this.id,
    required this.clubId,
    required this.clubName,
    required this.type,
    required this.title,
    required this.description,
    required this.date,
    required this.status,
    required this.createdAt,
    this.adminNote = '',
  });

  ClubRequest copyWith({String? status, String? adminNote}) => ClubRequest(
        id: id,
        clubId: clubId,
        clubName: clubName,
        type: type,
        title: title,
        description: description,
        date: date,
        status: status ?? this.status,
        createdAt: createdAt,
        adminNote: adminNote ?? this.adminNote,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'clubId': clubId,
        'clubName': clubName,
        'type': type,
        'title': title,
        'description': description,
        'date': date,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
        'adminNote': adminNote,
      };

  factory ClubRequest.fromJson(Map<String, dynamic> j) => ClubRequest(
        id: j['id'] as String,
        clubId: j['clubId'] as String? ?? '',
        clubName: j['clubName'] as String? ?? '',
        type: j['type'] as String? ?? 'Événement',
        title: j['title'] as String? ?? '',
        description: j['description'] as String? ?? '',
        date: j['date'] as String? ?? '',
        status: j['status'] as String? ?? 'pending',
        createdAt:
            DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
        adminNote: j['adminNote'] as String? ?? '',
      );
}
