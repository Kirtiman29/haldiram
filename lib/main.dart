import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/loyalty_repository_impl.dart';
import 'data/repositories/order_repository_impl.dart';
import 'data/repositories/outlet_repository_impl.dart';
import 'data/repositories/product_repository_impl.dart';
import 'domain/repositories/loyalty_repository.dart';
import 'domain/repositories/order_repository.dart';
import 'domain/repositories/outlet_repository.dart';
import 'domain/repositories/product_repository.dart';
import 'presentation/blocs/auth/auth_cubit.dart';
import 'presentation/blocs/cart/cart_cubit.dart';
import 'presentation/blocs/catalog/catalog_cubit.dart';
import 'presentation/blocs/home/home_cubit.dart';
import 'presentation/blocs/order/order_cubit.dart';
import 'presentation/screens/splash/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const HaldiramApp());
}

class HaldiramApp extends StatelessWidget {
  const HaldiramApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 1. Dependency Injection: Data Repositories
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ProductRepository>(
          create: (_) => ProductRepositoryImpl(),
        ),
        RepositoryProvider<OutletRepository>(
          create: (_) => OutletRepositoryImpl(),
        ),
        RepositoryProvider<OrderRepository>(
          create: (_) => OrderRepositoryImpl(),
        ),
        RepositoryProvider<LoyaltyRepository>(
          create: (_) => LoyaltyRepositoryImpl(),
        ),
      ],
      // 2. Business Logic Layer: Cubits & State Management
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>(
            create: (_) => AuthCubit(),
          ),
          BlocProvider<HomeCubit>(
            create: (ctx) => HomeCubit(
              productRepository: ctx.read<ProductRepository>(),
              outletRepository: ctx.read<OutletRepository>(),
            )..loadHomeData(),
          ),
          BlocProvider<CatalogCubit>(
            create: (ctx) => CatalogCubit(
              productRepository: ctx.read<ProductRepository>(),
            )..loadCatalog(),
          ),
          BlocProvider<CartCubit>(
            create: (ctx) => CartCubit(
              orderRepository: ctx.read<OrderRepository>(),
            ),
          ),
          BlocProvider<OrderCubit>(
            create: (ctx) => OrderCubit(
              orderRepository: ctx.read<OrderRepository>(),
            ),
          ),
        ],
        // 3. UI Layer
        child: MaterialApp(
          title: "Haldiram's - Taste of Tradition",
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          home: const SplashScreen(),
        ),
      ),
    );
  }
}
