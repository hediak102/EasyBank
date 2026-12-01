class DemandeCompteModel {
  final int id;
  final String typeCompte;
  final String statut;
  final DateTime dateCreation;

  const DemandeCompteModel({
    required this.id,
    required this.typeCompte,
    required this.statut,
    required this.dateCreation,
  });

  factory DemandeCompteModel.fromJson(Map<String, dynamic> json) {
    return DemandeCompteModel(
      id: (json['id'] as num).toInt(),
      typeCompte: json['typeCompte'] as String,
      statut: json['statut'] as String,
      dateCreation: DateTime.parse(json['dateCreation'] as String),
    );
  }
}
