class Compte {
  final String nCompte;
  final String typeCompte;
  final double solde;

  const Compte({
    required this.nCompte,
    required this.typeCompte,
    required this.solde,
  });

  factory Compte.fromJson(Map<String, dynamic> json) {
    return Compte(
      nCompte: json['nCompte'] as String,
      typeCompte: json['typeCompte'] as String,
      solde: (json['solde'] as num).toDouble(),
    );
  }
}
