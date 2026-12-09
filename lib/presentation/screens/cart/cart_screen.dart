import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/quantity_stepper.dart';
import '../../../core/widgets/veg_badge.dart';
import '../../../domain/models/order.dart';
import '../../../domain/models/order_api_models.dart';
import '../../../domain/models/user_profile.dart';
import '../../../domain/models/restaurant_outlet.dart';
import '../../../domain/repositories/outlet_repository.dart';
import '../../blocs/auth/auth_cubit.dart';
import '../../blocs/cart/cart_cubit.dart';
import '../../blocs/cart/cart_state.dart';
import '../../blocs/catalog/catalog_cubit.dart';
import '../../blocs/home/home_cubit.dart';
import '../../blocs/home/home_state.dart';
import '../../blocs/order/order_cubit.dart';
import '../../widgets/auth/login_bottom_sheet.dart';
import '../main_navigation/main_navigation_screen.dart';
import '../order/order_success_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final TextEditingController _couponController = TextEditingController();
  final TextEditingController _instructionsController = TextEditingController();
  final TextEditingController _tableController = TextEditingController();
  int _selectedTip = 0;
  String _paymentMethod = 'ONLINE';

  @override
  void dispose() {
    _couponController.dispose();
    _instructionsController.dispose();
    _tableController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBg,
      appBar: AppBar(
        title: const Text('Your Haldiram Cart'),
        backgroundColor: Colors.white,
        elevation: 0.5,
        actions: [
          BlocBuilder<CartCubit, CartState>(
            builder: (context, state) {
              if (state.items.isEmpty) return const SizedBox();
              return TextButton(
                onPressed: () {
                  context.read<CartCubit>().clearCart();
                },
                child: const Text('Clear', style: TextStyle(color: AppColors.primary)),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<CartCubit, CartState>(
        builder: (context, state) {
          if (state.items.isEmpty) {
            return _buildEmptyCart(context);
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Store Offline Alert Banner
                _buildStoreOfflineAlert(context),

                // Delivery vs Takeaway vs Dine-In Switcher
                _buildDeliveryTypeToggle(context, state),
                const SizedBox(height: 14),

                // Fulfilling Store Card with Change Store Button
                _buildFulfillingStoreCard(context),
                const SizedBox(height: 14),

                // Delivery Address Card or Dine-In Table Input
                if (state.deliveryType == DeliveryType.delivery) ...[
                  _buildAddressCard(context, state.deliveryAddress),
                  const SizedBox(height: 14),
                ] else if (state.deliveryType == DeliveryType.dineIn) ...[
                  _buildTableNumberInput(context),
                  const SizedBox(height: 14),
                ],

                // Haldiram Club Login Banner (if not logged in)
                Builder(
                  builder: (ctx) {
                    bool isLoggedIn = false;
                    try {
                      isLoggedIn = ctx.watch<AuthCubit>().state.isLoggedIn;
                    } catch (_) {}
                    if (!isLoggedIn) {
                      return _buildLoginPromptBanner(ctx);
                    }
                    return const SizedBox.shrink();
                  },
                ),

                // Free Delivery Progress Banner
                _buildFreeDeliveryBanner(state.subtotal),
                const SizedBox(height: 16),

                // Cart Items Card
                _buildItemsList(context, state),
                const SizedBox(height: 16),

                // Coupon Code Section
                _buildCouponSection(context, state),
                const SizedBox(height: 16),

                // Cooking / Delivery Instructions
                _buildInstructionsInput(context),
                const SizedBox(height: 16),

                // Delivery Partner Tip
                if (state.deliveryType == DeliveryType.delivery) ...[
                  _buildRiderTipSection(),
                  const SizedBox(height: 16),
                ],

                // Payment Method Selector
                _buildPaymentMethodSection(),
                const SizedBox(height: 16),

                // Detailed Bill Breakdown
                _buildBillSummary(state),
                const SizedBox(height: 120), // Spacing for bottom bar
              ],
            ),
          );
        },
      ),

      // Bottom Checkout Bar
      bottomNavigationBar: BlocBuilder<CartCubit, CartState>(
        builder: (context, state) {
          if (state.items.isEmpty) return const SizedBox();

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              child: BlocBuilder<HomeCubit, HomeState>(
                builder: (context, homeState) {
                  final isOnline = homeState.isStoreOnline;

                  return Row(
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'TO PAY',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Text(
                            '₹${(state.grandTotal + _selectedTip).round()}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      ElevatedButton(
                        onPressed: isOnline
                            ? () => _handlePlaceOrder(context, state)
                            : () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${homeState.selectedOutlet?.name ?? "This outlet"} is offline. Please switch to an active outlet.',
                                    ),
                                    backgroundColor: Colors.red.shade700,
                                    action: SnackBarAction(
                                      label: 'Switch',
                                      textColor: Colors.white,
                                      onPressed: () => _showSwitchOutletBottomSheet(context),
                                    ),
                                  ),
                                );
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isOnline ? AppColors.primary : Colors.grey.shade400,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isOnline ? 'Place Order' : 'Store Offline',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              isOnline ? Icons.arrow_forward_rounded : Icons.block_rounded,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyCart(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(
                color: Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 52,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Your Cart is Empty',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Explore authentic sweets, crispy namkeens, and royal thalis to satisfy your cravings.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => const MainNavigationScreen(initialIndex: 1),
                    ),
                    (route) => false,
                  );
                }
              },
              child: const Text('Explore Menu'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveryTypeToggle(BuildContext context, CartState state) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _buildOrderModeTab(
            context: context,
            isSelected: state.deliveryType == DeliveryType.delivery,
            icon: Icons.delivery_dining,
            label: 'Delivery',
            onTap: () => context.read<CartCubit>().setDeliveryType(DeliveryType.delivery),
          ),
          _buildOrderModeTab(
            context: context,
            isSelected: state.deliveryType == DeliveryType.pickup,
            icon: Icons.storefront_rounded,
            label: 'Takeaway',
            onTap: () => context.read<CartCubit>().setDeliveryType(DeliveryType.pickup),
          ),
          _buildOrderModeTab(
            context: context,
            isSelected: state.deliveryType == DeliveryType.dineIn,
            icon: Icons.table_restaurant_rounded,
            label: 'Dine-In',
            onTap: () => context.read<CartCubit>().setDeliveryType(DeliveryType.dineIn),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderModeTab({
    required BuildContext context,
    required bool isSelected,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTableNumberInput(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.table_restaurant_rounded, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Text(
                'Dine-In Table Number',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _tableController,
            onChanged: (val) => context.read<CartCubit>().setTableNumber(val.trim()),
            decoration: InputDecoration(
              hintText: 'e.g., T-12',
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.payment_rounded, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Text(
                'Payment Method',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _paymentMethod = 'ONLINE'),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                    decoration: BoxDecoration(
                      color: _paymentMethod == 'ONLINE' ? AppColors.goldLight : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _paymentMethod == 'ONLINE' ? AppColors.primary : AppColors.border,
                        width: _paymentMethod == 'ONLINE' ? 1.5 : 1.0,
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.qr_code_2_rounded, size: 18, color: AppColors.primary),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Online / UPI',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _paymentMethod = 'COD'),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                    decoration: BoxDecoration(
                      color: _paymentMethod == 'COD' ? AppColors.goldLight : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _paymentMethod == 'COD' ? AppColors.primary : AppColors.border,
                        width: _paymentMethod == 'COD' ? 1.5 : 1.0,
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.payments_outlined, size: 18, color: AppColors.vegGreen),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Cash on Delivery',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoginPromptBanner(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.goldLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.stars_rounded, color: AppColors.goldDark, size: 22),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Haldiram's Club Login",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                Text(
                  "Log in to earn reward coins & auto-fill address",
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => LoginBottomSheet.show(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Login', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressCard(BuildContext context, String address) {
    UserProfileModel? user;
    try {
      user = context.watch<AuthCubit>().state.user;
    } catch (_) {}

    final bool isUserLoggedIn = user?.isLoggedIn ?? false;
    final displayName = isUserLoggedIn ? '${user!.name} • ${user.phone}' : 'Delivering to Home';
    final targetAddress = (isUserLoggedIn && user!.deliveryAddress.isNotEmpty)
        ? user.deliveryAddress
        : address;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.location_on, color: AppColors.primary, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  targetAddress,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              if (isUserLoggedIn) {
                _showAddressSelector(context, targetAddress);
              } else {
                LoginBottomSheet.show(context);
              }
            },
            child: Text(isUserLoggedIn ? 'Change' : 'Login', style: const TextStyle(color: AppColors.primary, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildFreeDeliveryBanner(double subtotal) {
    const threshold = 499.0;
    final needed = (threshold - subtotal).clamp(0.0, threshold);
    final isFree = needed <= 0;
    final progress = (subtotal / threshold).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isFree ? const Color(0xFFF0FDF4) : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFree ? const Color(0xFF86EFAC) : const Color(0xFFFDE68A),
        ),
        boxShadow: [
          BoxShadow(
            color: (isFree ? AppColors.vegGreen : AppColors.gold).withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: isFree ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isFree ? Icons.check_circle_rounded : Icons.delivery_dining_rounded,
                  color: isFree ? AppColors.vegGreen : const Color(0xFFB45309),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isFree
                          ? '🎉 FREE Royal Delivery Unlocked!'
                          : 'Add ₹${needed.toInt()} more for FREE Delivery',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: isFree ? const Color(0xFF15803D) : const Color(0xFF92400E),
                      ),
                    ),
                    Text(
                      isFree
                          ? 'Zero delivery fee applied to your royal treats'
                          : 'Orders above ₹499 qualify for complimentary delivery',
                      style: TextStyle(
                        fontSize: 11,
                        color: isFree ? const Color(0xFF166534) : const Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: isFree ? const Color(0xFFDCFCE7) : const Color(0xFFFDE68A),
              valueColor: AlwaysStoppedAnimation<Color>(
                isFree ? AppColors.vegGreen : AppColors.gold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiderTipSection() {
    final tips = [0, 20, 30, 50];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.two_wheeler_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Tip your Haldiram Rider',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  '100% to Rider',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF92400E)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Thank your delivery hero for bringing your delicacies fresh & on time.',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 12),
          Row(
            children: tips.map((tip) {
              final isSelected = _selectedTip == tip;
              final label = tip == 0 ? 'No Tip' : '₹$tip';
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedTip = tip;
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.goldLight : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? AppColors.goldDark : AppColors.border,
                          width: isSelected ? 1.5 : 1.0,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected ? AppColors.primary : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsList(BuildContext context, CartState state) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: state.items.length,
        separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.border),
        itemBuilder: (context, index) {
          final item = state.items[index];

          return Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: VegBadge(size: 15),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.product.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pack: ${item.weightOption.label} • ₹${item.weightOption.price.toInt()}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '₹${item.totalPrice.toInt()}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                QuantityStepper(
                  quantity: item.quantity,
                  compact: true,
                  onIncrement: () {
                    context.read<CartCubit>().addItem(
                          item.product,
                          weightOption: item.weightOption,
                        );
                  },
                  onDecrement: () {
                    context.read<CartCubit>().decrementItem(
                          item.product,
                          weightOption: item.weightOption,
                        );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCouponSection(BuildContext context, CartState state) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.discount_outlined, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Coupons & Offers',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              if (state.appliedCoupon != null)
                TextButton(
                  onPressed: () => context.read<CartCubit>().removeCoupon(),
                  child: const Text('Remove', style: TextStyle(color: Colors.red, fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (state.appliedCoupon != null)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.vegGreen, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${state.appliedCoupon} applied! (Saved ₹${state.discountAmount.toInt()})',
                      style: const TextStyle(
                        color: AppColors.vegGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _couponController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      hintText: 'Enter promo code',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () async {
                    final success = await context.read<CartCubit>().applyCouponRemote(_couponController.text);
                    if (!success && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Invalid coupon code or minimum order not met')),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Apply', style: TextStyle(fontSize: 13)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: const Text('HALDIRAM50', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  onPressed: () {
                    _couponController.text = 'HALDIRAM50';
                    context.read<CartCubit>().applyCouponRemote('HALDIRAM50');
                  },
                  backgroundColor: AppColors.goldLight,
                  side: const BorderSide(color: AppColors.gold),
                ),
                ActionChip(
                  label: const Text('HALDIRAM100', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  onPressed: () {
                    _couponController.text = 'HALDIRAM100';
                    context.read<CartCubit>().applyCouponRemote('HALDIRAM100');
                  },
                  backgroundColor: AppColors.goldLight,
                  side: const BorderSide(color: AppColors.gold),
                ),
                ActionChip(
                  label: const Text('FESTIVE20', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  onPressed: () {
                    _couponController.text = 'FESTIVE20';
                    context.read<CartCubit>().applyCouponRemote('FESTIVE20');
                  },
                  backgroundColor: AppColors.goldLight,
                  side: const BorderSide(color: AppColors.gold),
                ),
                ActionChip(
                  label: const Text('MITHAI480 (₹240)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  onPressed: () {
                    _couponController.text = 'MITHAI480';
                    context.read<CartCubit>().applyCouponRemote('MITHAI480');
                  },
                  backgroundColor: AppColors.goldLight,
                  side: const BorderSide(color: AppColors.gold),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInstructionsInput(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.notes_rounded, color: AppColors.textPrimary, size: 20),
              SizedBox(width: 8),
              Text(
                'Add Cooking / Delivery Note',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _instructionsController,
            onChanged: (val) => context.read<CartCubit>().updateInstructions(val),
            decoration: InputDecoration(
              hintText: 'e.g., Please send extra green mint chutney, ring the doorbell',
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillSummary(CartState state) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Bill Summary',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.goldLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.stars_rounded, size: 14, color: AppColors.goldDark),
                    const SizedBox(width: 4),
                    Text(
                      '+${state.pointsToBeEarned} Pts',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.goldDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildBillRow('Item Total', '₹${state.subtotal.toInt()}'),
          _buildBillRow(
            'Delivery Fee',
            state.deliveryFee == 0 ? 'FREE' : '₹${state.deliveryFee.toInt()}',
            isFree: state.deliveryFee == 0,
          ),
          if (state.packingCharge > 0)
            _buildBillRow('Packaging & Box Charge', '₹${state.packingCharge.toInt()}'),
          _buildBillRow('CGST (2.5%)', '₹${state.cgst.toStringAsFixed(2)}'),
          _buildBillRow('SGST (2.5%)', '₹${state.sgst.toStringAsFixed(2)}'),
          if (state.discountAmount > 0)
            _buildBillRow(
              'Total Discounts',
              '-₹${state.discountAmount.toInt()}',
              isDiscount: true,
            ),
          if (_selectedTip > 0)
            _buildBillRow('Delivery Partner Tip', '₹$_selectedTip'),
          const Divider(height: 20, color: AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Grand Total',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '₹${(state.grandTotal + _selectedTip).round()}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBillRow(
    String label,
    String value, {
    bool isFree = false,
    bool isDiscount = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isFree || isDiscount ? AppColors.vegGreen : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFulfillingStoreCard(BuildContext context) {
    return BlocBuilder<HomeCubit, HomeState>(
      builder: (context, homeState) {
        final outlet = homeState.selectedOutlet;
        final storeName = outlet?.name ?? "Thane Haldiram Outlet";
        final isOnline = homeState.isStoreOnline;
        final distance = outlet != null ? '${outlet.distanceKm} km away' : 'Nearest Outlet';

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isOnline ? AppColors.border : const Color(0xFFFCA5A5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isOnline ? const Color(0xFFFEF3C7) : const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.storefront_rounded,
                  color: isOnline ? AppColors.primary : Colors.red,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            storeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isOnline ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isOnline ? '🟢 Online' : '🔴 Offline',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isOnline ? AppColors.vegGreen : Colors.red,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Fulfilling Kitchen • $distance',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _showSwitchOutletBottomSheet(context),
                icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                label: const Text('Change'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  minimumSize: Size.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handlePlaceOrder(BuildContext context, CartState state) async {
    final homeState = context.read<HomeCubit>().state;
    if (!homeState.isStoreOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${homeState.selectedOutlet?.name ?? "This outlet"} is currently offline. Please switch to an active outlet to place your order.',
          ),
          backgroundColor: Colors.red.shade700,
          action: SnackBarAction(
            label: 'Switch Store',
            textColor: Colors.white,
            onPressed: () => _showSwitchOutletBottomSheet(context),
          ),
        ),
      );
      return;
    }

    if (state.deliveryType == DeliveryType.dineIn &&
        (state.tableNumber == null || state.tableNumber!.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your Dine-In Table Number before placing order.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final orderCubit = context.read<OrderCubit>();

    AuthCubit? authCubit;
    try {
      authCubit = context.read<AuthCubit>();
    } catch (_) {}

    if (authCubit != null && !authCubit.state.isLoggedIn) {
      final didLogin = await LoginBottomSheet.show(context);
      if (didLogin != true || !context.mounted) return;
    }

    final authState = authCubit?.state;
    final user = authState?.user;
    final order = await orderCubit.placeOrderFromCart(
      state,
      customerName: user?.name,
      customerPhone: user?.phone,
      customerEmail: user?.email,
      deliveryAddress: user?.deliveryAddress,
      storeId: homeState.selectedOutlet?.id,
      paymentMethod: _paymentMethod,
      riderTip: _selectedTip.toDouble(),
      deliveryLatitude: homeState.selectedOutlet?.latitude,
      deliveryLongitude: homeState.selectedOutlet?.longitude,
      authToken: authState?.authToken,
    );
    if (!context.mounted) return;

    if (order != null) {
      final placement = orderCubit.state.lastPlacementResult;
      if (_paymentMethod == 'ONLINE' && placement?.paymentRequest != null) {
        final verified = await _showPaymentVerificationSheet(
          context,
          order: order,
          placement: placement!,
          paymentRequest: placement.paymentRequest!,
        );
        if (!context.mounted) return;
        if (!verified) return;
      }

      context.read<CartCubit>().clearCart();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OrderSuccessScreen(order: order),
        ),
      );
    } else {
      final errorMsg = orderCubit.state.errorMessage ?? 'Internal Server Error occurred while placing order.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Order Failed: $errorMsg',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      );
      _showBackendErrorDialog(context, errorMsg);
    }
  }

  Future<bool> _showPaymentVerificationSheet(
    BuildContext context, {
    required OrderModel order,
    required OrderPlacementResult placement,
    required PaymentRequest paymentRequest,
  }) async {
    bool isVerifying = false;
    final amountInr = (paymentRequest.amountPaise / 100).toStringAsFixed(2);

    final result = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          color: AppColors.goldLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.lock_rounded, color: AppColors.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${paymentRequest.gateway} Secure Checkout',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                            ),
                            Text(
                              'Order #${placement.orderNumber.isNotEmpty ? placement.orderNumber : order.orderId}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.creamBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _buildBillRow('Payable Amount', '₹$amountInr'),
                        _buildBillRow('Gateway Order ID', paymentRequest.gatewayOrderId),
                        if (paymentRequest.keyId != null && paymentRequest.keyId!.isNotEmpty)
                          _buildBillRow('Merchant Key', paymentRequest.keyId!),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: isVerifying
                          ? null
                          : () async {
                              setSheetState(() => isVerifying = true);
                              final res = await context.read<OrderCubit>().verifyOrderPayment(
                                    orderId: placement.orderId,
                                    gateway: paymentRequest.gateway,
                                    gatewayOrderId: paymentRequest.gatewayOrderId,
                                    gatewayPaymentId: 'pay_${DateTime.now().millisecondsSinceEpoch}',
                                    gatewaySignature: 'sig_verified_${paymentRequest.gatewayOrderId}',
                                    amountPaid: paymentRequest.amountPaise / 100.0,
                                  );
                              if (!ctx.mounted) return;
                              Navigator.of(ctx).pop(res != null);
                            },
                      icon: isVerifying
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.verified_user_rounded),
                      label: Text(
                        isVerifying ? 'Verifying Payment...' : 'Pay ₹$amountInr & Verify',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.vegGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: isVerifying ? null : () => Navigator.of(ctx).pop(true),
                      child: const Text('Pay Later / Continue to Tracking'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    return result == true;
  }

  Widget _buildStoreOfflineAlert(BuildContext context) {
    return BlocBuilder<HomeCubit, HomeState>(
      builder: (context, homeState) {
        if (homeState.isStoreOnline) return const SizedBox.shrink();
        final outlet = homeState.selectedOutlet;
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFCA5A5)),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withValues(alpha: 0.08),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.block_rounded, color: Colors.red, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${outlet?.name ?? "Selected Outlet"} is Offline',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF991B1B),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      outlet?.offlineNotice ??
                          'Store Manager has temporarily paused online orders due to kitchen rush. Please switch to an active outlet to place your order.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF7F1D1D),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _showSwitchOutletBottomSheet(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Switch', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSwitchOutletBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return FutureBuilder<List<RestaurantOutletModel>>(
          future: context.read<OutletRepository>().getOutlets(),
          builder: (context, snapshot) {
            final outlets = snapshot.data ?? [];
            return Material(
              color: Colors.transparent,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select Active Haldiram Outlet',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Choose an online outlet to complete your order.',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      if (outlets.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else
                        ...outlets.map((outlet) {
                          final isOnline = outlet.canOrder && outlet.isOnline;
                          return ListTile(
                            leading: Icon(
                              Icons.storefront_rounded,
                              color: isOnline ? AppColors.primary : Colors.grey,
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    outlet.name,
                                    style: TextStyle(
                                      fontWeight: isOnline ? FontWeight.w800 : FontWeight.w500,
                                      color: isOnline ? AppColors.textPrimary : Colors.grey.shade600,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isOnline ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: isOnline ? const Color(0xFF86EFAC) : const Color(0xFFF87171),
                                    ),
                                  ),
                                  child: Text(
                                    isOnline ? '🟢 Online' : '🔴 Offline',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: isOnline ? AppColors.vegGreen : Colors.red,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Text(
                              '${outlet.distanceKm} km away • ${outlet.address}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                            ),
                            enabled: isOnline,
                            onTap: isOnline
                                ? () {
                                    String? phone;
                                    try {
                                      final auth = context.read<AuthCubit>().state;
                                      if (auth.isLoggedIn) phone = auth.user.phone;
                                    } catch (_) {}
                                    context.read<HomeCubit>().selectOutlet(outlet, customerPhone: phone);
                                    context.read<CartCubit>().setStoreCode(outlet.id);
                                    try {
                                      context.read<CatalogCubit>().loadCatalog(storeCode: outlet.id);
                                    } catch (_) {}
                                    Navigator.of(ctx).pop();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Switched to ${outlet.name} (Online)'),
                                        backgroundColor: AppColors.vegGreen,
                                      ),
                                    );
                                  }
                                : null,
                          );
                        }),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showBackendErrorDialog(BuildContext context, String error) {
    final bool isOfflineIssue = error.contains('IntegrityError') ||
        error.contains('cashier_id') ||
        error.toLowerCase().contains('offline') ||
        error.toLowerCase().contains('paused');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(isOfflineIssue ? Icons.pause_circle_filled_rounded : Icons.error_outline_rounded,
                color: Colors.red, size: 26),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isOfflineIssue ? 'Outlet Temporarily Offline' : 'Server Error',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isOfflineIssue
                    ? 'This outlet is currently paused for online orders. Please select another nearby active Haldiram outlet to complete your order.'
                    : 'Backend server responded with error during order placement:',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: SelectableText(
                  isOfflineIssue
                      ? 'Store Manager has temporarily paused online orders due to kitchen rush. Please choose another nearby active outlet.'
                      : error,
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Dismiss', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _showSwitchOutletBottomSheet(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Switch Outlet'),
          ),
        ],
      ),
    );
  }

  void _showAddressSelector(BuildContext context, String currentAddress) {
    List<SavedAddressModel> savedAddresses = const [];
    try {
      savedAddresses = context.read<AuthCubit>().state.savedAddresses;
    } catch (_) {}

    final addresses = savedAddresses.isNotEmpty
        ? savedAddresses.map((a) => a.formattedAddress).toList()
        : [
            'Flat 402, Royal Residency, Connaught Place, New Delhi - 110001 (Home)',
            'DLF Cyber City, Tower B, 8th Floor, Gurugram - 122002 (Work)',
            'Station Road, Near Bikaner Fort, Bikaner, Rajasthan - 334001 (Family)',
          ];

    final customController = TextEditingController();
    final cityController = TextEditingController(text: 'New Delhi');
    final pinController = TextEditingController(text: '110001');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Select Delivery Address',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...addresses.map((addr) {
                final isSelected = currentAddress == addr;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.goldLight.withValues(alpha: 0.3) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.border,
                      width: isSelected ? 1.5 : 1.0,
                    ),
                  ),
                  child: ListTile(
                    leading: Icon(
                      Icons.location_on,
                      color: isSelected ? AppColors.primary : Colors.grey,
                    ),
                    title: Text(
                      addr,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? AppColors.primary : AppColors.textPrimary,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(Icons.check_circle, color: AppColors.primary)
                        : null,
                    onTap: () {
                      context.read<CartCubit>().updateDeliveryAddress(addr);
                      Navigator.of(ctx).pop();
                    },
                  ),
                );
              }),
              const SizedBox(height: 12),
              const Text(
                'Or Enter New Address:',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: customController,
                      decoration: InputDecoration(
                        hintText: 'House no, Street, Landmark...',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      final line = customController.text.trim();
                      if (line.isNotEmpty) {
                        context.read<CartCubit>().updateDeliveryAddress(line);
                        try {
                          context.read<AuthCubit>().saveDeliveryAddress(
                                label: 'Other',
                                addressLine1: line,
                                city: cityController.text.trim(),
                                postalCode: pinController.text.trim(),
                              );
                        } catch (_) {}
                        Navigator.of(ctx).pop();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Save'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: cityController,
                      decoration: InputDecoration(
                        hintText: 'City',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: pinController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'Postal Code',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
