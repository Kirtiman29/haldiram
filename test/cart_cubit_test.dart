import 'package:flutter_test/flutter_test.dart';
import 'package:haldiram/data/datasources/mock_haldiram_data.dart';
import 'package:haldiram/presentation/blocs/cart/cart_cubit.dart';
import 'package:haldiram/presentation/blocs/cart/cart_state.dart';

void main() {
  group('CartCubit Clean Architecture Tests', () {
    late CartCubit cartCubit;
    final testProduct = MockHaldiramData.products.first; // Kaju Katli

    setUp(() {
      cartCubit = CartCubit();
    });

    tearDown(() {
      cartCubit.close();
    });

    test('initial state has 0 items and empty grand total', () {
      expect(cartCubit.state.items, isEmpty);
      expect(cartCubit.state.totalItemCount, 0);
      expect(cartCubit.state.grandTotal, 0.0);
    });

    test('adding product increments total items and calculates price correctly', () {
      cartCubit.addItem(testProduct);

      expect(cartCubit.state.items.length, 1);
      expect(cartCubit.state.totalItemCount, 1);
      expect(cartCubit.state.subtotal, testProduct.currentWeightOption.price);
    });

    test('applying coupon HALDIRAM100 applies discount when min subtotal met', () {
      // Add items to exceed ₹399
      cartCubit.addItem(testProduct); // 299
      cartCubit.addItem(testProduct); // 299 + 299 = 598

      final applied = cartCubit.applyCoupon('HALDIRAM100');
      expect(applied, true);
      expect(cartCubit.state.discountAmount, 100.0);
      expect(cartCubit.state.appliedCoupon, 'HALDIRAM100');
    });

    test('decrementing item to zero removes it from cart', () {
      cartCubit.addItem(testProduct);
      expect(cartCubit.state.items.length, 1);

      cartCubit.decrementItem(testProduct);
      expect(cartCubit.state.items, isEmpty);
      expect(cartCubit.state.totalItemCount, 0);
    });

    test('switching to pickup delivery fee becomes 0', () {
      cartCubit.addItem(testProduct);
      cartCubit.setDeliveryType(DeliveryType.pickup);
      expect(cartCubit.state.deliveryFee, 0.0);
    });

    test('applying coupon MITHAI480 applies 240 reward points discount', () {
      cartCubit.addItem(testProduct);
      final applied = cartCubit.applyCoupon('MITHAI480');
      expect(applied, true);
      expect(cartCubit.state.discountAmount, 240.0);
      expect(cartCubit.state.appliedCoupon, contains('MITHAI480'));
    });

    test('updating delivery address reflects in state', () {
      const newAddress = 'DLF Cyber City, Gurugram';
      cartCubit.updateDeliveryAddress(newAddress);
      expect(cartCubit.state.deliveryAddress, newAddress);
    });
  });
}
