class GoldTargets {
  final double newGoldTarget;
  final double usedGoldTarget;
  final int resetDay; // 1 to 31
  final bool dismissKeyboardOnSubmit;
  final bool useCycleForThisMonth;

  GoldTargets({
    required this.newGoldTarget,
    required this.usedGoldTarget,
    this.resetDay = 1,
    this.dismissKeyboardOnSubmit = true,
    this.useCycleForThisMonth = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'newGoldTarget': newGoldTarget,
      'usedGoldTarget': usedGoldTarget,
      'resetDay': resetDay,
      'dismissKeyboardOnSubmit': dismissKeyboardOnSubmit,
      'useCycleForThisMonth': useCycleForThisMonth,
    };
  }

  factory GoldTargets.fromJson(Map<String, dynamic> json) {
    return GoldTargets(
      newGoldTarget: (json['newGoldTarget'] as num?)?.toDouble() ?? 1000.0,
      usedGoldTarget: (json['usedGoldTarget'] as num?)?.toDouble() ?? 1000.0,
      resetDay: json['resetDay'] as int? ?? 1,
      dismissKeyboardOnSubmit: json['dismissKeyboardOnSubmit'] as bool? ?? true,
      useCycleForThisMonth: json['useCycleForThisMonth'] as bool? ?? false,
    );
  }
}
