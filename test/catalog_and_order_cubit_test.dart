import 'package:flutter_test/flutter_test.dart';
import 'package:haldiram/data/datasources/haldiram_remote_data_source.dart';
import 'package:haldiram/data/repositories/order_repository_impl.dart';
import 'package:haldiram/data/repositories/product_repository_impl.dart';
import 'package:haldiram/domain/models/cart_item.dart';
import 'package:haldiram/domain/models/order_api_models.dart';
import 'package:haldiram/domain/models/order_tracking_details.dart';
import 'package:haldiram/presentation/blocs/cart/cart_cubit.dart';
import 'package:haldiram/presentation/blocs/catalog/catalog_cubit.dart';
import 'package:haldiram/presentation/blocs/catalog/catalog_state.dart';
import 'package:haldiram/presentation/blocs/order/order_cubit.dart';

class TestOrderDataSource extends HaldiramRemoteDataSourceImpl {
  @override
  Future<OrderPlacementResult> placeOrder({
    required String storeId,
    required String customerName,
    required String customerPhone,
    required String customerEmail,
    required String orderMode,
    String? tableNumber,
    String? pickupTimeSlot,
    required List<CartItemModel> items,
    required double subtotal,
    required double discount,
    required double tax,
    required double packing,
    required double finalAmount,
    String paymentMethod = 'UPI_QR',
    String paymentGateway = 'Razorpay',
    String? couponCode,
    int? loyaltyPointsRedeemed,
    String? deliveryAddress,
    String? pincode,
    double? deliveryLatitude,
    double? deliveryLongitude,
    String? specialInstructions,
    double riderTip = 0.0,
    String? authToken,
  }) async {
    return OrderPlacementResult(
      status: 'success',
      orderId: 9801,
      orderNumber: 'HLD-APP-TEST-001',
      tokenNumber: 'T-1',
      estimatedReadyTime: '15 mins',
      paymentRequest: PaymentRequest(
        gateway: 'Razorpay',
        amountPaise: (finalAmount * 100).round(),
        currency: 'INR',
        gatewayOrderId: 'order_test_9801',
      ),
    );
  }
}

void main() {
  group('CatalogCubit and OrderCubit Clean Architecture Tests', () {
    late CatalogCubit catalogCubit;
    late OrderCubit orderCubit;
    late ProductRepositoryImpl productRepo;
    late OrderRepositoryImpl orderRepo;

    setUp(() {
      productRepo = ProductRepositoryImpl();
      orderRepo = OrderRepositoryImpl(dataSource: TestOrderDataSource());
      catalogCubit = CatalogCubit(productRepository: productRepo);
      orderCubit = OrderCubit(orderRepository: orderRepo);
    });

    tearDown(() {
      catalogCubit.close();
      orderCubit.close();
    });

    test('CatalogCubit loads categories and products, and filters properly', () async {
      await catalogCubit.loadCatalog();
      expect(catalogCubit.state.status, CatalogStatus.loaded);
      expect(catalogCubit.state.categories.isNotEmpty, true);
      expect(catalogCubit.state.products.isNotEmpty, true);

      // Category selection
      final testCatId = catalogCubit.state.categories.first.id;
      catalogCubit.selectCategory(testCatId);
      expect(catalogCubit.state.selectedCategoryId, testCatId);
      for (final p in catalogCubit.state.filteredProducts) {
        expect(p.categoryId, testCatId);
      }

      // Search
      catalogCubit.selectCategory('all');
      catalogCubit.search('kaju');
      expect(catalogCubit.state.filteredProducts.any((p) => p.name.toLowerCase().contains('kaju')), true);
    });

    test('CatalogCubit toggles favorite status and favoriteProducts updates', () async {
      await catalogCubit.loadCatalog();
      final testId = catalogCubit.state.products.first.id;
      final initialFav = catalogCubit.state.isFavorite(testId);

      catalogCubit.toggleFavorite(testId);
      expect(catalogCubit.state.isFavorite(testId), !initialFav);

      catalogCubit.toggleFavorite(testId);
      expect(catalogCubit.state.isFavorite(testId), initialFav);
    });

    test('OrderCubit places order from cart and updates active and historical orders', () async {
      await orderCubit.loadOrders();
      final initialOrderCount = orderCubit.state.orders.length;

      final cartCubit = CartCubit();
      final products = await productRepo.getProductsByCategory('all');
      cartCubit.addItem(products.first);

      final placedOrder = await orderCubit.placeOrderFromCart(cartCubit.state);
      expect(placedOrder, isNotNull);
      expect(placedOrder!.items.length, 1);
      expect(orderCubit.state.orders.length, initialOrderCount + 1);
      expect(orderCubit.state.activeOrder?.orderId, placedOrder.orderId);

      cartCubit.close();
    });

    test('OrderTrackingDetails accurately parses completed stages and 100% progress', () {
      final json = {
        "status": "success",
        "order_id": "01a19bb8-8a23-746d-8e64-e3b1cd87ae64",
        "order_number": "HLD-APP-20261102-87AE64",
        "current_status": "COMPLETED",
        "estimated_arrival": "12-15 Minutes",
        "customer_name": "Kirtiman Sharma",
        "timeline_stages": [
          {
            "stage": "ORDER_PLACED",
            "title": "Order Placed & Confirmed",
            "completed": true,
            "time": "10:05 AM"
          },
          {
            "stage": "KITCHEN_PREPARING",
            "title": "Chef is Preparing Fresh in Desi Ghee",
            "completed": true,
            "time": "Done"
          },
          {
            "stage": "FOOD_READY",
            "title": "Packed in Haldiram Premium Gift Box",
            "completed": true,
            "time": "Done"
          },
          {
            "stage": "OUT_FOR_DELIVERY",
            "title": "Out for Safe Contactless Delivery",
            "completed": true,
            "time": "On Route"
          },
          {
            "stage": "DELIVERED",
            "title": "Delivered with Happiness",
            "completed": true,
            "time": "Completed"
          }
        ]
      };

      final tracking = OrderTrackingDetails.fromJson(json);
      expect(tracking.isDelivered, true);
      expect(tracking.isCancelled, false);
      expect(tracking.progressPercentage, 100);
      expect(tracking.estimatedPickupTime, 'Delivered');
      expect(tracking.stages.length, 5);
      expect(tracking.stages.every((s) => s.isCompleted), true);
      expect(tracking.stages.last.displayTitle, 'Delivered with Happiness');
    });

    test('OrderTrackingDetails accurately handles CANCELLED orders with no active loader', () {
      final json = {
        "status": "success",
        "order_id": "01a19b28-7d9a-7e22-b1cc-af49bf4c6f4e",
        "order_number": "HLD-APP-20261102-4C6F4E",
        "current_status": "CANCELLED",
        "estimated_arrival": "12-15 Minutes",
        "customer_name": "Rahul Verma",
        "items_count": 1,
        "total_amount": 202.0,
        "timeline_stages": [
          {
            "stage": "ORDER_PLACED",
            "title": "Order Placed & Confirmed",
            "completed": true,
            "time": "07:28 AM"
          },
          {
            "stage": "KITCHEN_PREPARING",
            "title": "Chef is Preparing Fresh in Desi Ghee",
            "completed": false,
            "time": "Done"
          },
          {
            "stage": "FOOD_READY",
            "title": "Packed in Haldiram Premium Gift Box",
            "completed": false,
            "time": "Done"
          },
          {
            "stage": "OUT_FOR_DELIVERY",
            "title": "Out for Safe Contactless Delivery",
            "completed": false,
            "time": "Pending"
          },
          {
            "stage": "DELIVERED",
            "title": "Delivered with Happiness",
            "completed": false,
            "time": "Pending"
          }
        ]
      };

      final tracking = OrderTrackingDetails.fromJson(json);
      expect(tracking.isCancelled, true);
      expect(tracking.isDelivered, false);
      expect(tracking.estimatedPickupTime, 'Cancelled');
      expect(tracking.progressPercentage, 0);
      // Only stage 0 was completed before cancellation
      expect(tracking.stages[0].isCompleted, true);
      // Stages with completed: false must NOT be completed despite time: "Done"
      expect(tracking.stages[1].isCompleted, false);
      expect(tracking.stages[2].isCompleted, false);
      expect(tracking.stages[3].isCompleted, false);
      expect(tracking.stages[4].isCompleted, false);
    });
  });
}
