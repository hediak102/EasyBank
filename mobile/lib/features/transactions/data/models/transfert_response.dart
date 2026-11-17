class TransfertResponse {
  final String reference;
  final double montant;
  final String motif;
  final double nouveauSolde;
  final String compteDestination;
  final DateTime date;

  const TransfertResponse({
    required this.reference,
    required this.montant,
    required this.motif,
    required this.nouveauSolde,
    required this.compteDestination,
    required this.date,
  });

  factory TransfertResponse.fromJson(Map<String, dynamic> json) {
    return TransfertResponse(
      reference: json['reference'] as String,
      montant: (json['montant'] as num).toDouble(),
      motif: json['motif'] as String,
      nouveauSolde: (json['nouveauSolde'] as num).toDouble(),
      compteDestination: json['compteDestination'] as String,
      date: DateTime.parse(json['date'] as String),
    );
  }
}
