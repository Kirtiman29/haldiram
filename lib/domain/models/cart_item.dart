import 'package:equatable/equatable.dart';
import 'product.dart';

class CartItemModel extends Equatable {
  final ProductModel product;
  final int quantity;
  final WeightOption weightOption;

  const CartItemModel({
    required this.product,
    required this.quantity,
    required this.weightOption,
  });

  double get totalPrice => weightOption.price * quantity;

  CartItemModel copyWith({
    int? quantity,
    WeightOption? weightOption,
  }) {
    return CartItemModel(
      product: product,
      quantity: quantity ?? this.quantity,
      weightOption: weightOption ?? this.weightOption,
    );
  }

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    return CartItemModel(
      product: ProductModel.fromJson(json['product'] as Map<String, dynamic>),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      weightOption: WeightOption.fromJson(json['weightOption'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'product': product.toJson(),
      'quantity': quantity,
      'weightOption': weightOption.toJson(),
    };
  }

  @override
  List<Object?> get props => [product.id, quantity, weightOption];
}
