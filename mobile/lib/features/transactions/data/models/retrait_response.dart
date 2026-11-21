class RetraitResponse {
  final String reference;
  final double montant;
  final double nouveauSolde;
  final DateTime date;
  final String codeRetrait;
  final DateTime expirationCode;

  const RetraitResponse({
    required this.reference,
    required this.montant,
    required this.nouveauSolde,
    required this.date,
    required this.codeRetrait,
    required this.expirationCode,
  });

  factory RetraitResponse.fromJson(Map<String, dynamic> json) {
    return RetraitResponse(
      reference: json['reference'] as String,
      montant: (json['montant'] as num).toDouble(),
      nouveauSolde: (json['nouveauSolde'] as num).toDouble(),
      date: DateTime.parse(json['date'] as String),
      codeRetrait: json['codeRetrait'] as String,
      expirationCode: DateTime.parse(json['expirationCode'] as String),
    );
  }
}
