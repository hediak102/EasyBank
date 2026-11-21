class OperationHistorique {
  final String reference;
  final String type;
  final double montant;
  final String motif;
  final DateTime date;
  final String statut;
  final String? compteSource;
  final String? compteDestination;

  const OperationHistorique({
    required this.reference,
    required this.type,
    required this.montant,
    required this.motif,
    required this.date,
    required this.statut,
    this.compteSource,
    this.compteDestination,
  });

  factory OperationHistorique.fromJson(Map<String, dynamic> json) {
    return OperationHistorique(
      reference: json['reference'] as String,
      type: json['type'] as String,
      montant: (json['montant'] as num).toDouble(),
      motif: (json['motif'] as String?) ?? '',
      date: DateTime.parse(json['date'] as String),
      statut: json['statut'] as String,
      compteSource: json['compteSource'] as String?,
      compteDestination: json['compteDestination'] as String?,
    );
  }
}
