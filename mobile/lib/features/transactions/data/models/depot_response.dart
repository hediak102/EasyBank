class DepotResponse {
  final String reference;
  final double montant;
  final double nouveauSolde;
  final DateTime date;

  const DepotResponse({
    required this.reference,
    required this.montant,
    required this.nouveauSolde,
    required this.date,
  });

  factory DepotResponse.fromJson(Map<String, dynamic> json) {
    return DepotResponse(
      reference: json['reference'] as String,
      montant: (json['montant'] as num).toDouble(),
      nouveauSolde: (json['nouveauSolde'] as num).toDouble(),
      date: DateTime.parse(json['date'] as String),
    );
  }
}
