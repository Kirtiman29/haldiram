import 'package:equatable/equatable.dart';
import '../../../domain/models/cart_item.dart';
import '../../../domain/models/cart_validation.dart';

enum DeliveryType { delivery, pickup, dineIn }

class CartState extends Equatable {
  final List<CartItemModel> items;
  final DeliveryType deliveryType;
  final String storeCode;
  final String? customerPhone;
  final String? tableNumber;
  final String? pickupTimeSlot;
  final String? appliedCoupon;
  final double discountAmount;
  final String deliveryAddress;
  final String specialInstructions;
  final CartValidationModel? validation;
  final int loyaltyCoinsRedeemed;
  final bool isValidating;

  const CartState({
    this.items = const [],
    this.deliveryType = DeliveryType.delivery,
    this.storeCode = '',
    this.customerPhone,
    this.tableNumber,
    this.pickupTimeSlot,
    this.appliedCoupon,
    this.discountAmount = 0.0,
    this.deliveryAddress = 'Flat 402, Royal Residency, Connaught Place, New Delhi',
    this.specialInstructions = '',
    this.validation,
    this.loyaltyCoinsRedeemed = 0,
    this.isValidating = false,
  });

  String get orderTypeApiValue {
    switch (deliveryType) {
      case DeliveryType.delivery:
        return 'DELIVERY';
      case DeliveryType.pickup:
        return 'TAKEAWAY';
      case DeliveryType.dineIn:
        return 'DINE_IN';
    }
  }

  int get totalItemCount => items.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal => items.fold(0.0, (sum, item) => sum + item.totalPrice);

  double get deliveryFee {
    if (deliveryType != DeliveryType.delivery || items.isEmpty) return 0.0;
    if (validation != null) return validation!.deliveryCharge;
    return subtotal >= 499 ? 0.0 : 40.0;
  }

  double get taxes => validation != null ? validation!.taxes.totalGst : (subtotal * 0.05);

  double get cgst => validation != null ? validation!.taxes.cgstAmount : (taxes / 2);
  double get sgst => validation != null ? validation!.taxes.sgstAmount : (taxes / 2);

  double get packingCharge => validation != null ? validation!.packingCharge : (items.isNotEmpty ? 25.0 : 0.0);

  double get grandTotal {
    if (items.isEmpty) return 0.0;
    if (validation != null) {
      return validation!.grandTotal;
    }
    final total = subtotal + taxes + deliveryFee + packingCharge - discountAmount;
    return total > 0 ? total : 0.0;
  }

  int get pointsToBeEarned => validation?.pointsToBeEarned ?? (grandTotal * 0.05).round();

  int getQuantityForProduct(String productId, String weightLabel) {
    try {
      final item = items.firstWhere(
        (it) => it.product.id == productId && it.weightOption.label == weightLabel,
      );
      return item.quantity;
    } catch (_) {
      return 0;
    }
  }

  CartState copyWith({
    List<CartItemModel>? items,
    DeliveryType? deliveryType,
    String? storeCode,
    String? customerPhone,
    String? tableNumber,
    String? pickupTimeSlot,
    String? appliedCoupon,
    double? discountAmount,
    String? deliveryAddress,
    String? specialInstructions,
    CartValidationModel? validation,
    int? loyaltyCoinsRedeemed,
    bool? isValidating,
    bool clearCoupon = false,
    bool clearValidation = false,
  }) {
    return CartState(
      items: items ?? this.items,
      deliveryType: deliveryType ?? this.deliveryType,
      storeCode: storeCode ?? this.storeCode,
      customerPhone: customerPhone ?? this.customerPhone,
      tableNumber: tableNumber ?? this.tableNumber,
      pickupTimeSlot: pickupTimeSlot ?? this.pickupTimeSlot,
      appliedCoupon: clearCoupon ? null : (appliedCoupon ?? this.appliedCoupon),
      discountAmount: clearCoupon ? 0.0 : (discountAmount ?? this.discountAmount),
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      specialInstructions: specialInstructions ?? this.specialInstructions,
      validation: clearValidation ? null : (validation ?? this.validation),
      loyaltyCoinsRedeemed: loyaltyCoinsRedeemed ?? this.loyaltyCoinsRedeemed,
      isValidating: isValidating ?? this.isValidating,
    );
  }

  @override
  List<Object?> get props => [
        items,
        deliveryType,
        storeCode,
        customerPhone,
        tableNumber,
        pickupTimeSlot,
        appliedCoupon,
        discountAmount,
        deliveryAddress,
        specialInstructions,
        validation,
        loyaltyCoinsRedeemed,
        isValidating,
      ];
}
