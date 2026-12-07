class BodyWeightEntry {
  final DateTime recordedAt;
  final double weightKg;

  const BodyWeightEntry({required this.recordedAt, required this.weightKg});

  Map<String, dynamic> toJson() => {
    'recordedAt': recordedAt.toIso8601String(),
    'weightKg': weightKg,
  };

  factory BodyWeightEntry.fromJson(Map<String, dynamic> json) =>
      BodyWeightEntry(
        recordedAt: DateTime.parse(json['recordedAt'] as String),
        weightKg: (json['weightKg'] as num).toDouble(),
      );
}
