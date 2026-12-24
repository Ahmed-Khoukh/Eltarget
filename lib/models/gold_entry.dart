class GoldEntry {
  final String id;
  final double weight;
  final bool isNewGold;
  final String notes;
  final DateTime dateTime;

  GoldEntry({
    required this.id,
    required this.weight,
    required this.isNewGold,
    required this.notes,
    required this.dateTime,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'weight': weight,
      'isNewGold': isNewGold,
      'notes': notes,
      'dateTime': dateTime.toIso8601String(),
    };
  }

  factory GoldEntry.fromJson(Map<String, dynamic> json) {
    return GoldEntry(
      id: json['id'] as String,
      weight: (json['weight'] as num).toDouble(),
      isNewGold: json['isNewGold'] as bool,
      notes: json['notes'] as String? ?? '',
      dateTime: DateTime.parse(json['dateTime'] as String),
    );
  }
}
