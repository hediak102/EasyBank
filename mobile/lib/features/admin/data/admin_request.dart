class AdminRequest {
  final int id;
  final String typeCompte;
  final String statut;
  final DateTime dateCreation;
  final String nom;
  final String prenom;
  final DateTime? dateNaissance;
  final String email;
  final String telephone;
  final String adresse;

  const AdminRequest({
    required this.id,
    required this.typeCompte,
    required this.statut,
    required this.dateCreation,
    required this.nom,
    required this.prenom,
    required this.dateNaissance,
    required this.email,
    required this.telephone,
    required this.adresse,
  });

  factory AdminRequest.fromJson(Map<String, dynamic> json) {
    return AdminRequest(
      id: json['id'] as int,
      typeCompte: json['typeCompte'] as String,
      statut: json['statut'] as String,
      dateCreation: DateTime.parse(json['dateCreation'] as String),
      nom: json['nom'] as String,
      prenom: json['prenom'] as String,
      dateNaissance: json['dateNaissance'] == null
          ? null
          : DateTime.parse(json['dateNaissance'] as String),
      email: json['email'] as String,
      telephone: json['telephone'] as String,
      adresse: json['adresse'] as String,
    );
  }
}
