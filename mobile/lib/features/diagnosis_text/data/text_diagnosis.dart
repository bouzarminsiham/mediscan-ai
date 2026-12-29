class Hypothesis {
  const Hypothesis({
    required this.label,
    required this.labelFr,
    required this.confidence,
  });

  final String label;
  final String labelFr;
  final double confidence; // entre 0 et 1

  factory Hypothesis.fromJson(Map<String, dynamic> json) {
    return Hypothesis(
      label: json['label'] as String,
      labelFr: json['label_fr'] as String,
      confidence: (json['confidence'] as num).toDouble(),
    );
  }
}

class TextDiagnosis {
  const TextDiagnosis({
    required this.status,
    required this.top3,
    required this.disclaimer,
    this.message,
    this.modelVersion,
  });

  final String status; // emergency, too_short, inconclusive, conclusive
  final List<Hypothesis> top3;
  final String? message;
  final String disclaimer;
  final String? modelVersion;

  factory TextDiagnosis.fromJson(Map<String, dynamic> json) {
    final rawTop3 = (json['top3'] as List<dynamic>?) ?? [];
    return TextDiagnosis(
      status: json['status'] as String,
      top3: rawTop3
          .map((e) => Hypothesis.fromJson(e as Map<String, dynamic>))
          .toList(),
      message: json['message'] as String?,
      disclaimer: json['disclaimer'] as String,
      modelVersion: json['model_version'] as String?,
    );
  }
}
