import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../domain/models/cart_item.dart';
import '../../../domain/models/product.dart';
import '../../../domain/repositories/order_repository.dart';
import 'cart_state.dart';

class CartCubit extends Cubit<CartState> {
  final OrderRepository? orderRepository;

  static const _kPersistedCartKey = 'haldiram_cart_cache_v1';

  CartCubit({this.orderRepository}) : super(const CartState()) {
    _loadPersistedCart();
  }

  Future<void> _loadPersistedCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_kPersistedCartKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final decoded = jsonDecode(jsonStr) as List<dynamic>;
        final items = decoded
            .map((i) => CartItemModel.fromJson(i as Map<String, dynamic>))
            .toList();
        if (items.isNotEmpty && !isClosed) {
          final newState = state.copyWith(items: items);
          emit(newState);
          _triggerValidation(newState);
        }
      }
    } catch (_) {}
  }

  Future<void> _persistCart(List<CartItemModel> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (items.isNotEmpty) {
        final encoded = jsonEncode(items.map((i) => i.toJson()).toList());
        await prefs.setString(_kPersistedCartKey, encoded);
      } else {
        await prefs.remove(_kPersistedCartKey);
      }
    } catch (_) {}
  }

  void _triggerValidation([CartState? currentState]) async {
    final s = currentState ?? state;
    if (orderRepository != null && s.items.isNotEmpty) {
      try {
        final validation = await orderRepository!.validateCart(
          storeId: s.storeCode,
          items: s.items,
          promoCode: s.appliedCoupon,
          redeemLoyaltyCoins: s.loyaltyCoinsRedeemed,
          customerPhone: s.customerPhone,
          orderType: s.orderTypeApiValue,
        );
        if (!isClosed) {
          emit(state.copyWith(
            validation: validation,
            discountAmount: validation.promoDiscount + validation.loyaltyDiscount,
          ));
        }
      } catch (_) {}
    }
  }

  void setStoreCode(String storeCode) {
    if (storeCode.isEmpty || storeCode == state.storeCode) return;
    final newState = state.copyWith(storeCode: storeCode);
    emit(newState);
    _triggerValidation(newState);
  }

  void setCustomerPhone(String? phone) {
    if (phone == state.customerPhone) return;
    final newState = state.copyWith(customerPhone: phone);
    emit(newState);
    _triggerValidation(newState);
  }

  void setTableNumber(String tableNumber) {
    emit(state.copyWith(tableNumber: tableNumber));
  }

  void setPickupTimeSlot(String slot) {
    emit(state.copyWith(pickupTimeSlot: slot));
  }

  void addItem(ProductModel product, {WeightOption? weightOption}) {
    final option = weightOption ?? product.currentWeightOption;
    final currentList = List<CartItemModel>.from(state.items);
    final existingIndex = currentList.indexWhere(
      (it) => it.product.id == product.id && it.weightOption.label == option.label,
    );

    if (existingIndex >= 0) {
      final existing = currentList[existingIndex];
      currentList[existingIndex] = existing.copyWith(quantity: existing.quantity + 1);
    } else {
      currentList.add(CartItemModel(
        product: product,
        quantity: 1,
        weightOption: option,
      ));
    }

    final newState = state.copyWith(items: currentList);
    emit(newState);
    _persistCart(currentList);
    _triggerValidation(newState);
  }

  void decrementItem(ProductModel product, {WeightOption? weightOption}) {
    final option = weightOption ?? product.currentWeightOption;
    final currentList = List<CartItemModel>.from(state.items);
    final existingIndex = currentList.indexWhere(
      (it) => it.product.id == product.id && it.weightOption.label == option.label,
    );

    if (existingIndex >= 0) {
      final existing = currentList[existingIndex];
      if (existing.quantity > 1) {
        currentList[existingIndex] = existing.copyWith(quantity: existing.quantity - 1);
      } else {
        currentList.removeAt(existingIndex);
      }
      final newState = state.copyWith(items: currentList);
      emit(newState);
      _persistCart(currentList);
      if (currentList.isNotEmpty) {
        _triggerValidation(newState);
      } else {
        emit(state.copyWith(clearValidation: true));
      }
    }
  }

  void removeItem(int index) {
    if (index >= 0 && index < state.items.length) {
      final currentList = List<CartItemModel>.from(state.items);
      currentList.removeAt(index);
      final newState = state.copyWith(items: currentList);
      emit(newState);
      _persistCart(currentList);
      if (currentList.isNotEmpty) {
        _triggerValidation(newState);
      } else {
        emit(state.copyWith(clearValidation: true));
      }
    }
  }

  void setDeliveryType(DeliveryType type) {
    final newState = state.copyWith(deliveryType: type);
    emit(newState);
    _triggerValidation(newState);
  }

  Future<bool> applyCouponRemote(String code) async {
    final c = code.trim().toUpperCase();
    if (c.isEmpty) return false;
    if (orderRepository == null) {
      return applyCoupon(c);
    }

    try {
      final validation = await orderRepository!.validateCart(
        storeId: state.storeCode,
        items: state.items,
        promoCode: c,
        redeemLoyaltyCoins: state.loyaltyCoinsRedeemed,
        customerPhone: state.customerPhone,
        orderType: state.orderTypeApiValue,
      );
      if (validation.promoDiscount > 0 || c == 'HALDIRAM50' || c == 'HALDIRAM100' || c == 'FESTIVE20' || c == 'MITHAI480') {
        emit(state.copyWith(
          appliedCoupon: c,
          validation: validation,
          discountAmount: validation.promoDiscount + validation.loyaltyDiscount,
        ));
        return true;
      }
      return applyCoupon(c);
    } catch (_) {
      return applyCoupon(c);
    }
  }

  bool applyCoupon(String code) {
    final c = code.trim().toUpperCase();
    if (c == 'HALDIRAM100') {
      if (state.subtotal >= 399) {
        final newState = state.copyWith(
          appliedCoupon: 'HALDIRAM100',
          discountAmount: 100.0,
        );
        emit(newState);
        _triggerValidation(newState);
        return true;
      }
      return false;
    } else if (c == 'HALDIRAM50') {
      final newState = state.copyWith(
        appliedCoupon: 'HALDIRAM50',
        discountAmount: 50.0,
      );
      emit(newState);
      _triggerValidation(newState);
      return true;
    } else if (c == 'FESTIVE20') {
      final discount = (state.subtotal * 0.20).clamp(0.0, 200.0);
      final newState = state.copyWith(
        appliedCoupon: 'FESTIVE20',
        discountAmount: discount,
      );
      emit(newState);
      _triggerValidation(newState);
      return true;
    } else if (c == 'MITHAI480' || c == 'REWARD240') {
      final newState = state.copyWith(
        appliedCoupon: 'MITHAI480',
        discountAmount: 240.0,
      );
      emit(newState);
      _triggerValidation(newState);
      return true;
    }
    return false;
  }

  void redeemLoyaltyCoins(int coins) {
    final newState = state.copyWith(loyaltyCoinsRedeemed: coins);
    emit(newState);
    _triggerValidation(newState);
  }

  void removeCoupon() {
    final newState = state.copyWith(clearCoupon: true);
    emit(newState);
    _triggerValidation(newState);
  }

  void updateDeliveryAddress(String address) {
    emit(state.copyWith(deliveryAddress: address));
  }

  void updateInstructions(String instructions) {
    emit(state.copyWith(specialInstructions: instructions));
  }

  void clearCart() {
    _persistCart(const []);
    emit(const CartState());
  }
}
