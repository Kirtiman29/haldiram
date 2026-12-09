import 'package:equatable/equatable.dart';

class LoyaltyProfileModel extends Equatable {
  final String customerId;
  final String customerName;
  final String tier;
  final int availablePoints;
  final double pointsValueInr;
  final int coinsEarnedLifetime;
  final int coinsRedeemedLifetime;
  final List<String> benefits;

  const LoyaltyProfileModel({
    required this.customerId,
    required this.customerName,
    required this.tier,
    required this.availablePoints,
    required this.pointsValueInr,
    this.coinsEarnedLifetime = 0,
    this.coinsRedeemedLifetime = 0,
    required this.benefits,
  });

  factory LoyaltyProfileModel.fromJson(Map<String, dynamic> json) {
    final membership = (json['club_membership'] is Map<String, dynamic>)
        ? json['club_membership'] as Map<String, dynamic>
        : json;

    final coins = (membership['coin_balance'] as num?)?.toInt() ??
        (membership['available_points'] as num?)?.toInt() ??
        (json['coin_balance'] as num?)?.toInt() ??
        (json['available_points'] as num?)?.toInt() ??
        0;

    final rawBenefits = membership['exclusive_perks'] ??
        membership['benefits'] ??
        json['exclusive_perks'] ??
        json['benefits'];

    return LoyaltyProfileModel(
      customerId: (membership['customer_id'] ?? json['customer_id'])?.toString() ?? '',
      customerName: (membership['customer_name'] ?? json['customer_name'])?.toString() ?? 'Haldiram Member',
      tier: (membership['club_tier'] ?? membership['tier'] ?? json['club_tier'] ?? json['tier'])?.toString() ?? 'GOLD',
      availablePoints: coins,
      pointsValueInr: (membership['coin_value_inr'] as num?)?.toDouble() ??
          (membership['points_value_inr'] as num?)?.toDouble() ??
          (json['coin_value_inr'] as num?)?.toDouble() ??
          (json['points_value_inr'] as num?)?.toDouble() ??
          coins.toDouble(),
      coinsEarnedLifetime: (membership['coins_earned_lifetime'] as num?)?.toInt() ??
          (json['coins_earned_lifetime'] as num?)?.toInt() ??
          0,
      coinsRedeemedLifetime: (membership['coins_redeemed_lifetime'] as num?)?.toInt() ??
          (json['coins_redeemed_lifetime'] as num?)?.toInt() ??
          0,
      benefits: (rawBenefits as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'customer_id': customerId,
      'customer_name': customerName,
      'club_tier': tier,
      'coin_balance': availablePoints,
      'coin_value_inr': pointsValueInr,
      'coins_earned_lifetime': coinsEarnedLifetime,
      'coins_redeemed_lifetime': coinsRedeemedLifetime,
      'benefits': benefits,
    };
  }

  @override
  List<Object?> get props => [
        customerId,
        customerName,
        tier,
        availablePoints,
        pointsValueInr,
        coinsEarnedLifetime,
        coinsRedeemedLifetime,
        benefits,
      ];
}
