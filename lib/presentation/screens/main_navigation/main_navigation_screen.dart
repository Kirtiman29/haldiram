import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_colors.dart';
import '../../blocs/auth/auth_cubit.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/cart/cart_cubit.dart';
import '../../blocs/cart/cart_state.dart';
import '../../blocs/catalog/catalog_cubit.dart';
import '../../blocs/home/home_cubit.dart';
import '../../blocs/home/home_state.dart';
import '../../blocs/order/order_cubit.dart';
import '../cart/cart_screen.dart';
import '../home/home_screen.dart';
import '../menu/menu_screen.dart';
import '../outlets/outlets_screen.dart';
import '../profile/profile_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({super.key, this.initialIndex = 0});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncInitialUserSession();
    });
  }

  void _syncInitialUserSession() {
    if (!mounted) return;
    try {
      final auth = context.read<AuthCubit>().state;
      final phone = auth.user.phone;
      if (phone.isNotEmpty) {
        context.read<OrderCubit>().loadOrders(phone);
      }
      if (auth.isLoggedIn && phone.isNotEmpty) {
        context.read<CartCubit>().setCustomerPhone(phone);
        context.read<CatalogCubit>().syncFavoritesFromRemote(phone);
      }
    } catch (_) {}

    try {
      final selectedOutlet = context.read<HomeCubit>().state.selectedOutlet;
      if (selectedOutlet != null && selectedOutlet.id.isNotEmpty) {
        context.read<CartCubit>().setStoreCode(selectedOutlet.id);
      }
    } catch (_) {}
  }

  void _navigateToTab(int index, String? categoryId) {
    if (categoryId != null) {
      context.read<CatalogCubit>().selectCategory(categoryId);
    }
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(onNavigateTab: _navigateToTab),
      const MenuScreen(),
      OutletsScreen(onSelectOutlet: _navigateToTab),
      const CartScreen(),
      const ProfileScreen(),
    ];

    return MultiBlocListener(
      listeners: [
        BlocListener<AuthCubit, AuthState>(
          listenWhen: (prev, curr) =>
              prev.isLoggedIn != curr.isLoggedIn || prev.user.phone != curr.user.phone,
          listener: (context, authState) {
            if (authState.isLoggedIn && authState.user.phone.isNotEmpty) {
              context.read<CartCubit>().setCustomerPhone(authState.user.phone);
              context.read<CatalogCubit>().syncFavoritesFromRemote(authState.user.phone);
              context.read<OrderCubit>().loadOrders(authState.user.phone);
            } else {
              context.read<CartCubit>().setCustomerPhone(null);
            }
          },
        ),
        BlocListener<HomeCubit, HomeState>(
          listenWhen: (prev, curr) => prev.selectedOutlet?.id != curr.selectedOutlet?.id,
          listener: (context, homeState) {
            final outletId = homeState.selectedOutlet?.id;
            if (outletId != null && outletId.isNotEmpty) {
              context.read<CartCubit>().setStoreCode(outletId);
            }
          },
        ),
      ],
      child: PopScope(
        canPop: _currentIndex == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (_currentIndex != 0) {
            setState(() => _currentIndex = 0);
          }
        },
        child: Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: screens,
          ),
          bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: SafeArea(
            child: BlocBuilder<CartCubit, CartState>(
              builder: (context, cartState) {
                return BottomNavigationBar(
                  currentIndex: _currentIndex,
                  onTap: (index) {
                    setState(() => _currentIndex = index);
                  },
                  backgroundColor: Colors.white,
                  selectedItemColor: AppColors.primary,
                  unselectedItemColor: Colors.grey.shade500,
                  selectedFontSize: 11,
                  unselectedFontSize: 11,
                  type: BottomNavigationBarType.fixed,
                  elevation: 0,
                  items: [
                    const BottomNavigationBarItem(
                      icon: Icon(Icons.home_outlined),
                      activeIcon: Icon(Icons.home_rounded),
                      label: 'Home',
                    ),
                    const BottomNavigationBarItem(
                      icon: Icon(Icons.restaurant_menu_outlined),
                      activeIcon: Icon(Icons.restaurant_menu_rounded),
                      label: 'Menu',
                    ),
                    const BottomNavigationBarItem(
                      icon: Icon(Icons.storefront_outlined),
                      activeIcon: Icon(Icons.storefront_rounded),
                      label: 'Outlets',
                    ),
                    BottomNavigationBarItem(
                      icon: Badge(
                        isLabelVisible: cartState.totalItemCount > 0,
                        label: Text(
                          cartState.totalItemCount.toString(),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
                        ),
                        backgroundColor: AppColors.primary,
                        child: const Icon(Icons.shopping_bag_outlined),
                      ),
                      activeIcon: Badge(
                        isLabelVisible: cartState.totalItemCount > 0,
                        label: Text(
                          cartState.totalItemCount.toString(),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
                        ),
                        backgroundColor: AppColors.primary,
                        child: const Icon(Icons.shopping_bag_rounded),
                      ),
                      label: 'Cart',
                    ),
                    const BottomNavigationBarItem(
                      icon: Icon(Icons.person_outline_rounded),
                      activeIcon: Icon(Icons.person_rounded),
                      label: 'Profile',
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      ),
    );
  }
}
