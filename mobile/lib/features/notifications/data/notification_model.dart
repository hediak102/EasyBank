class NotificationModel {
  final int id;
  final String titre;
  final String message;
  final String type;
  final bool lu;
  final DateTime dateCreation;
  final int? demandeId;

  const NotificationModel({
    required this.id,
    required this.titre,
    required this.message,
    required this.type,
    required this.lu,
    required this.dateCreation,
    required this.demandeId,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: (json['id'] as num).toInt(),
      titre: json['titre'] as String,
      message: json['message'] as String,
      type: json['type'] as String,
      lu: json['lu'] as bool,
      dateCreation: DateTime.parse(json['dateCreation'] as String),
      demandeId: (json['demandeId'] as num?)?.toInt(),
    );
  }

  NotificationModel copyWith({bool? lu}) {
    return NotificationModel(
      id: id,
      titre: titre,
      message: message,
      type: type,
      lu: lu ?? this.lu,
      dateCreation: dateCreation,
      demandeId: demandeId,
    );
  }
}
