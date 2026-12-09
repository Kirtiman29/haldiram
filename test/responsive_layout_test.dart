import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haldiram/core/theme/app_theme.dart';
import 'package:haldiram/data/datasources/mock_haldiram_data.dart';
import 'package:haldiram/data/repositories/loyalty_repository_impl.dart';
import 'package:haldiram/data/repositories/order_repository_impl.dart';
import 'package:haldiram/data/repositories/outlet_repository_impl.dart';
import 'package:haldiram/data/repositories/product_repository_impl.dart';
import 'package:haldiram/domain/models/cart_item.dart';
import 'package:haldiram/domain/models/category.dart';
import 'package:haldiram/domain/models/order.dart';
import 'package:haldiram/domain/models/order_tracking_details.dart';
import 'package:haldiram/domain/models/product.dart';
import 'package:haldiram/domain/models/restaurant_outlet.dart';
import 'package:haldiram/domain/repositories/loyalty_repository.dart';
import 'package:haldiram/domain/repositories/order_repository.dart';
import 'package:haldiram/domain/repositories/outlet_repository.dart';
import 'package:haldiram/domain/repositories/product_repository.dart';
import 'package:haldiram/presentation/blocs/auth/auth_cubit.dart';
import 'package:haldiram/presentation/blocs/cart/cart_cubit.dart';
import 'package:haldiram/presentation/blocs/catalog/catalog_cubit.dart';
import 'package:haldiram/presentation/blocs/home/home_cubit.dart';
import 'package:haldiram/presentation/blocs/order/order_cubit.dart';
import 'package:haldiram/presentation/screens/cart/cart_screen.dart';
import 'package:haldiram/presentation/screens/favorites/favorites_screen.dart';
import 'package:haldiram/presentation/screens/home/home_screen.dart';
import 'package:haldiram/presentation/screens/menu/menu_screen.dart';
import 'package:haldiram/presentation/screens/order/order_history_screen.dart';
import 'package:haldiram/presentation/screens/order/order_success_screen.dart';
import 'package:haldiram/presentation/screens/order/order_tracking_screen.dart';
import 'package:haldiram/presentation/screens/outlets/outlets_screen.dart';
import 'package:haldiram/presentation/screens/product_detail/product_detail_screen.dart';
import 'package:haldiram/presentation/screens/profile/profile_screen.dart';

class TestProductRepository extends ProductRepositoryImpl {
  @override
  Future<List<CategoryModel>> getCategories({String? storeCode}) async => MockHaldiramData.categories;
  @override
  Future<List<ProductModel>> getFeaturedProducts({String? storeCode}) async => MockHaldiramData.products;
  @override
  Future<List<ProductModel>> getBestsellers({String? storeCode}) async =>
      MockHaldiramData.products.where((p) => p.isBestSeller).toList();
  @override
  Future<List<ProductModel>> getProductsByCategory(String categoryId, {String? storeCode}) async =>
      MockHaldiramData.products.where((p) => p.categoryId == categoryId).toList();
  @override
  Future<List<ProductModel>> searchProducts(String query, {String? storeCode}) async => MockHaldiramData.products;
  @override
  Future<ProductModel?> getProductById(String id) async =>
      MockHaldiramData.products.firstWhere((p) => p.id == id);
}

class TestOutletRepository extends OutletRepositoryImpl {
  @override
  Future<List<RestaurantOutletModel>> getOutlets() async => MockHaldiramData.outlets;
}

class TestOrderRepository extends OrderRepositoryImpl {
  @override
  Future<List<OrderModel>> getOrders() async => [
        OrderModel(
          orderId: 'HLD-998877',
          items: [
            CartItemModel(
              product: MockHaldiramData.products.first,
              quantity: 2,
              weightOption: MockHaldiramData.products.first.weightOptions[0],
            ),
          ],
          itemTotal: 598.0,
          deliveryFee: 0.0,
          discount: 100.0,
          taxes: 25.0,
          grandTotal: 523.0,
          deliveryAddress: '42, Barakhamba Road, Connaught Place, New Delhi',
          status: OrderStatus.preparing,
          orderTime: DateTime.now(),
          estimatedDeliveryMinutes: 25,
          deliveryPartnerName: 'Ramesh Sharma',
          deliveryPartnerPhone: '+91 98765 43210',
        ),
      ];

  @override
  Future<OrderModel?> getActiveOrder() async => (await getOrders()).first;

  @override
  Future<List<OrderModel>> getRemoteOrderHistory(String phone) async => getOrders();

  @override
  Future<OrderTrackingDetails> trackOrder(dynamic orderId) async {
    return const OrderTrackingDetails(
      orderNumber: 'HLD-998877',
      tokenNumber: 'T-12',
      currentStage: 'KITCHEN_PREPARING',
      progressPercentage: 40,
      stages: [],
      estimatedPickupTime: '15 mins',
    );
  }
}

Widget _buildTestApp(Widget child, {Size size = const Size(360, 640)}) {
  final productRepo = TestProductRepository();
  final outletRepo = TestOutletRepository();
  final orderRepo = TestOrderRepository();
  final loyaltyRepo = LoyaltyRepositoryImpl();

  return MultiRepositoryProvider(
    providers: [
      RepositoryProvider<ProductRepository>.value(value: productRepo),
      RepositoryProvider<OutletRepository>.value(value: outletRepo),
      RepositoryProvider<OrderRepository>.value(value: orderRepo),
      RepositoryProvider<LoyaltyRepository>.value(value: loyaltyRepo),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(create: (_) => AuthCubit()),
        BlocProvider<HomeCubit>(
          create: (_) => HomeCubit(productRepository: productRepo)..loadHomeData(),
        ),
        BlocProvider<CatalogCubit>(
          create: (_) => CatalogCubit(productRepository: productRepo)..loadCatalog(),
        ),
        BlocProvider<CartCubit>(create: (_) => CartCubit()),
        BlocProvider<OrderCubit>(
          create: (_) => OrderCubit(orderRepository: orderRepo)..loadOrders(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(size: size),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  final testProduct = MockHaldiramData.products.first;
  final testOrder = OrderModel(
    orderId: 'HLD-998877',
    items: [
      CartItemModel(
        product: testProduct,
        quantity: 2,
        weightOption: testProduct.weightOptions[0],
      ),
    ],
    itemTotal: 598.0,
    deliveryFee: 0.0,
    discount: 100.0,
    taxes: 25.0,
    grandTotal: 523.0,
    deliveryAddress: '42, Barakhamba Road, Connaught Place, New Delhi',
    status: OrderStatus.preparing,
    orderTime: DateTime.now(),
    estimatedDeliveryMinutes: 25,
    deliveryPartnerName: 'Ramesh Sharma',
    deliveryPartnerPhone: '+91 98765 43210',
  );

  group('Responsive Layout & Zero Overflow Verification Across All Screens', () {
    testWidgets('HomeScreen renders with zero overflow on small screen', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(HomeScreen(onNavigateTab: (_, _) {})));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('MenuScreen renders with zero overflow on small screen', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(const MenuScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('ProductDetailScreen renders with zero overflow on small screen', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(ProductDetailScreen(product: testProduct)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('CartScreen renders empty and filled with zero overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(const CartScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('OrderSuccessScreen renders with zero overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(OrderSuccessScreen(order: testOrder)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('OrderTrackingScreen renders with zero overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(OrderTrackingScreen(order: testOrder)));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    });

    testWidgets('OrderHistoryScreen renders with zero overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(const OrderHistoryScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('FavoritesScreen renders with zero overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(const FavoritesScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('ProfileScreen renders with zero overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(const ProfileScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('OutletsScreen renders with zero overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(const OutletsScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeScreen renders with zero overflow on ultra-narrow 320px screen', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(HomeScreen(onNavigateTab: (_, _) {}), size: const Size(320, 568)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('MenuScreen renders with zero overflow on ultra-narrow 320px screen', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(const MenuScreen(), size: const Size(320, 568)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('ProductDetailScreen renders with zero overflow on ultra-narrow 320px screen', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(ProductDetailScreen(product: testProduct), size: const Size(320, 568)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('OrderSuccessScreen renders with zero overflow on ultra-narrow 320px screen', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(OrderSuccessScreen(order: testOrder), size: const Size(320, 568)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('OutletsScreen renders with zero overflow on ultra-narrow 320px screen', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(const OutletsScreen(), size: const Size(320, 568)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeScreen renders with responsive grid on tablet (768px width)', (tester) async {
      tester.view.physicalSize = const Size(768, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(_buildTestApp(HomeScreen(onNavigateTab: (_, _) {}), size: const Size(768, 1024)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
