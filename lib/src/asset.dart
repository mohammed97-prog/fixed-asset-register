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
    this.branch = 'Head office',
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

  /// The branch that holds the asset. Moving an asset between branches is a
  /// transfer: the register records where it went and when, and the book value
  /// carries on unchanged, because nothing was bought or sold.
  final String branch;

  /// The part of the cost that is written off over the life.
  double get depreciableAmount => cost - salvageValue;

  /// A copy of this asset with the branch changed, which is what a transfer
  /// does to the register.
  FixedAsset withBranch(String newBranch) => FixedAsset(
        code: code,
        name: name,
        cost: cost,
        acquired: acquired,
        usefulLifeMonths: usefulLifeMonths,
        method: method,
        salvageValue: salvageValue,
        annualRatePercent: annualRatePercent,
        branch: newBranch,
      );
}
