enum DepreciationMethod { straightLine, reducingBalance }

/// One item in the fixed asset register, as the finance team records it.
class FixedAsset {
  FixedAsset({
    required this.code,
    required this.name,
    required this.cost,
    required this.acquired,
    required this.usefulLifeMonths,
    this.method = DepreciationMethod.straightLine,
    this.salvageValue = 0,
    this.annualRatePercent = 0,
  }) {
    if (cost <= 0) throw ArgumentError('Cost must be positive');
    if (usefulLifeMonths <= 0) throw ArgumentError('Life must be positive');
    if (salvageValue < 0 || salvageValue >= cost) {
      throw ArgumentError('Salvage value must be below the cost');
    }
    if (method == DepreciationMethod.reducingBalance && annualRatePercent <= 0) {
      throw ArgumentError('Reducing balance needs an annual rate');
    }
  }

  /// Asset number used on the register and on the reports.
  final String code;
  final String name;
  final double cost;
  final DateTime acquired;
  final int usefulLifeMonths;
  final DepreciationMethod method;

  /// Expected value at the end of the life, not depreciated.
  final double salvageValue;

  /// Rate for the reducing balance method, as a yearly percentage.
  final double annualRatePercent;

  /// The part of the cost that is written off over the life.
  double get depreciableAmount => cost - salvageValue;
}
