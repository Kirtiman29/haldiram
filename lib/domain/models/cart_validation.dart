import 'package:equatable/equatable.dart';

class TaxBreakdown extends Equatable {
  final String cgstRate;
  final double cgstAmount;
  final String sgstRate;
  final double sgstAmount;
  final double totalGst;

  const TaxBreakdown({
    this.cgstRate = '2.5%',
    this.cgstAmount = 0.0,
    this.sgstRate = '2.5%',
    this.sgstAmount = 0.0,
    this.totalGst = 0.0,
  });

  factory TaxBreakdown.fromJson(Map<String, dynamic> json) {
    return TaxBreakdown(
      cgstRate: json['cgst_rate']?.toString() ?? '2.5%',
      cgstAmount: (json['cgst_amount'] as num?)?.toDouble() ?? 0.0,
      sgstRate: json['sgst_rate']?.toString() ?? '2.5%',
      sgstAmount: (json['sgst_amount'] as num?)?.toDouble() ?? 0.0,
      totalGst: (json['total_gst'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cgst_rate': cgstRate,
      'cgst_amount': cgstAmount,
      'sgst_rate': sgstRate,
      'sgst_amount': sgstAmount,
      'total_gst': totalGst,
    };
  }

  @override
  List<Object?> get props => [cgstRate, cgstAmount, sgstRate, sgstAmount, totalGst];
}

class CartValidationModel extends Equatable {
  final double subtotal;
  final double promoDiscount;
  final double loyaltyDiscount;
  final double taxableAmount;
  final TaxBreakdown taxes;
  final double deliveryCharge;
  final double packingCharge;
  final double grandTotal;
  final int pointsToBeEarned;

  const CartValidationModel({
    required this.subtotal,
    required this.promoDiscount,
    required this.loyaltyDiscount,
    required this.taxableAmount,
    required this.taxes,
    this.deliveryCharge = 0.0,
    required this.packingCharge,
    required this.grandTotal,
    required this.pointsToBeEarned,
  });

  factory CartValidationModel.fromJson(Map<String, dynamic> json) {
    final pricing = (json['pricing'] is Map<String, dynamic>)
        ? json['pricing'] as Map<String, dynamic>
        : json;

    final subtotal = (pricing['subtotal'] as num?)?.toDouble() ?? 0.0;
    final promoDiscount = (pricing['discount'] as num?)?.toDouble() ??
        (pricing['coupon_discount'] as num?)?.toDouble() ??
        (pricing['promo_discount'] as num?)?.toDouble() ??
        0.0;
    final loyaltyDiscount = (pricing['coin_redemption_discount'] as num?)?.toDouble() ??
        (pricing['loyalty_discount'] as num?)?.toDouble() ??
        0.0;
    final deliveryCharge = (pricing['delivery_charge'] as num?)?.toDouble() ??
        (pricing['delivery_fee'] as num?)?.toDouble() ??
        0.0;
    final packingCharge = (pricing['packaging_charge'] as num?)?.toDouble() ??
        (pricing['packaging_fee'] as num?)?.toDouble() ??
        (pricing['packing_charge'] as num?)?.toDouble() ??
        0.0;
    final grandTotal = (pricing['grand_total'] as num?)?.toDouble() ??
        (pricing['net_payable'] as num?)?.toDouble() ??
        0.0;

    TaxBreakdown taxes;
    if (json['gst_details'] is Map<String, dynamic>) {
      final gst = json['gst_details'] as Map<String, dynamic>;
      final cgstPercent = gst['cgst_percent'] ?? 2.5;
      final sgstPercent = gst['sgst_percent'] ?? 2.5;
      final cgst = (gst['cgst_amount'] as num?)?.toDouble() ?? 0.0;
      final sgst = (gst['sgst_amount'] as num?)?.toDouble() ?? 0.0;
      final total = (gst['total_gst'] as num?)?.toDouble() ?? (cgst + sgst);
      taxes = TaxBreakdown(
        cgstRate: '$cgstPercent%',
        cgstAmount: cgst,
        sgstRate: '$sgstPercent%',
        sgstAmount: sgst,
        totalGst: total,
      );
    } else if (pricing['cgst_2_5'] != null || pricing['sgst_2_5'] != null || pricing['total_gst'] != null) {
      final cgst = (pricing['cgst_2_5'] as num?)?.toDouble() ?? 0.0;
      final sgst = (pricing['sgst_2_5'] as num?)?.toDouble() ?? 0.0;
      final total = (pricing['total_gst'] as num?)?.toDouble() ?? (cgst + sgst);
      taxes = TaxBreakdown(
        cgstRate: '2.5%',
        cgstAmount: cgst,
        sgstRate: '2.5%',
        sgstAmount: sgst,
        totalGst: total,
      );
    } else if (json['taxes'] is Map<String, dynamic>) {
      taxes = TaxBreakdown.fromJson(json['taxes'] as Map<String, dynamic>);
    } else {
      taxes = const TaxBreakdown();
    }

    final taxableAmount = (pricing['taxable_amount'] as num?)?.toDouble() ??
        (subtotal - promoDiscount - loyaltyDiscount).clamp(0.0, double.infinity);
    final points = (json['loyalty_coins_earned'] as num?)?.toInt() ??
        (json['points_to_be_earned'] as num?)?.toInt() ??
        (grandTotal * 0.05).round();

    return CartValidationModel(
      subtotal: subtotal,
      promoDiscount: promoDiscount,
      loyaltyDiscount: loyaltyDiscount,
      taxableAmount: taxableAmount,
      taxes: taxes,
      deliveryCharge: deliveryCharge,
      packingCharge: packingCharge,
      grandTotal: grandTotal,
      pointsToBeEarned: points,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'subtotal': subtotal,
      'discount': promoDiscount,
      'coin_redemption_discount': loyaltyDiscount,
      'taxable_amount': taxableAmount,
      'taxes': taxes.toJson(),
      'delivery_charge': deliveryCharge,
      'packaging_charge': packingCharge,
      'grand_total': grandTotal,
      'loyalty_coins_earned': pointsToBeEarned,
    };
  }

  @override
  List<Object?> get props => [
        subtotal,
        promoDiscount,
        loyaltyDiscount,
        taxableAmount,
        taxes,
        deliveryCharge,
        packingCharge,
        grandTotal,
        pointsToBeEarned,
      ];
}
