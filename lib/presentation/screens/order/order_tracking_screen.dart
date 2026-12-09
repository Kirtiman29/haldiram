import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/veg_badge.dart';
import '../../../domain/models/order.dart';
import '../../blocs/auth/auth_cubit.dart';
import '../../blocs/order/order_cubit.dart';
import '../../blocs/order/order_state.dart';
import '../../widgets/order_receipt_sheet.dart';
import '../main_navigation/main_navigation_screen.dart';
import 'order_history_screen.dart';

class OrderTrackingScreen extends StatefulWidget {
  final OrderModel order;

  const OrderTrackingScreen({super.key, required this.order});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTracking(silent: false);
      _startPolling();
    });
  }

  void _startPolling() {
    if (widget.order.status == OrderStatus.delivered || widget.order.status == OrderStatus.cancelled) {
      return;
    }
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (!mounted) return;
      final tracking = context.read<OrderCubit>().state.liveTracking;
      if (tracking != null && (tracking.isDelivered || tracking.isCancelled)) {
        _pollingTimer?.cancel();
        return;
      }
      await _loadTracking(silent: true);
    });
  }

  Future<void> _loadTracking({bool silent = false}) async {
    if (!mounted) return;
    final res = await context.read<OrderCubit>().loadLiveTracking(widget.order.orderId, silent: silent);
    if (res != null && (res.isDelivered || res.isCancelled) && mounted) {
      _pollingTimer?.cancel();
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainNavigationScreen(initialIndex: 0)),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBack(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.creamBg,
        appBar: AppBar(
          title: Text('Track ${widget.order.effectiveOrderNumber}'),
          backgroundColor: Colors.white,
          elevation: 0.5,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: () => _handleBack(context),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
              tooltip: 'Refresh Status',
              onPressed: () => _loadTracking(silent: false),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
                );
              },
              icon: const Icon(Icons.history_rounded, size: 18, color: AppColors.primary),
              label: const Text('History', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        body: BlocBuilder<OrderCubit, OrderState>(
          builder: (context, state) {
            final effectiveOrder = (state.activeOrder != null && state.activeOrder!.orderId == widget.order.orderId)
                ? state.activeOrder!
                : widget.order;

            final rawTracking = state.liveTracking;
            final isMatchingOrder = rawTracking != null &&
                (rawTracking.orderNumber == widget.order.orderNumber ||
                    rawTracking.orderNumber == widget.order.orderId.toString() ||
                    state.activeOrder?.orderId == widget.order.orderId);
            final tracking = isMatchingOrder ? rawTracking : null;

            final bool isCancelled = (tracking != null && tracking.isCancelled) ||
                effectiveOrder.status == OrderStatus.cancelled;
            final bool isDelivered = !isCancelled &&
                ((tracking != null && tracking.isDelivered) ||
                    effectiveOrder.status == OrderStatus.delivered);

            if ((isDelivered || isCancelled) && _pollingTimer != null && _pollingTimer!.isActive) {
              _pollingTimer?.cancel();
            }

            return RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: Colors.white,
              onRefresh: () => _loadTracking(silent: false),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status Card Header
                    if (isCancelled)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFDC2626), Color(0xFF991B1B)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.red.withValues(alpha: 0.25),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.cancel_outlined,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Token ${tracking?.tokenNumber ?? effectiveOrder.tokenNumber} • Order Status',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white70,
                                    ),
                                  ),
                                  const Text(
                                    'Order Cancelled',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Refund initiated to source payment method',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFFFECACA),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (isDelivered)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF15803D), Color(0xFF166534)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.green.withValues(alpha: 0.25),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_circle_rounded,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Token ${tracking?.tokenNumber ?? effectiveOrder.tokenNumber} • Order Completed',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white70,
                                    ),
                                  ),
                                  const Text(
                                    'Delivered with Happiness! 🎉',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Prepared Fresh in Pure Desi Ghee',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFFFEF08A),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: AppColors.heroCardGradient,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.restaurant_rounded,
                                color: AppColors.gold,
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Token ${tracking?.tokenNumber ?? effectiveOrder.tokenNumber} • Live Kitchen Tracking',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white70,
                                    ),
                                  ),
                                  Text(
                                    tracking?.estimatedPickupTime != null
                                        ? 'Ready in ${tracking!.estimatedPickupTime}'
                                        : '${effectiveOrder.estimatedDeliveryMinutes} Minutes',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Prepared in Shuddha Desi Ghee',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.gold,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),

                    // Status alert banners
                    if (isCancelled) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline_rounded, color: Colors.red, size: 24),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Order Has Been Cancelled',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF991B1B),
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'This order is no longer being prepared. If any payment was deducted, it will be refunded to your source account within 24-48 business hours.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF7F1D1D),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ] else if (isDelivered) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF86EFAC)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.celebration_rounded, color: AppColors.vegGreen, size: 26),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Order completed! Your authentic Haldiram delicacies have been delivered safely.',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF166534),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Live Order Step Timeline (Backend Multi-Stage)
                    Container(
                      padding: const EdgeInsets.all(18),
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
                              const Flexible(
                                child: Text(
                                  'Live Order Status',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isCancelled
                                    ? 'Cancelled'
                                    : (isDelivered ? '100% Complete' : '${tracking?.progressPercentage ?? 25}% Complete'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isCancelled
                                      ? Colors.red
                                      : (isDelivered ? AppColors.vegGreen : AppColors.primary),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (tracking != null && tracking.stages.isNotEmpty) ...[
                            ...() {
                              final firstIncompleteIdx = tracking.stages.indexWhere((s) => !s.isCompleted);
                              return tracking.stages.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final stage = entry.value;
                                final isLast = idx == tracking.stages.length - 1;
                                final stageCompleted = (!isCancelled && isDelivered) || stage.isCompleted;
                                final isCurrent = !isCancelled &&
                                    !isDelivered &&
                                    (stage.isInProgress || (idx == firstIncompleteIdx && !stage.isCompleted));
                                final isStepCancelled = isCancelled && !stageCompleted;

                                String subtitle;
                                if (isStepCancelled) {
                                  subtitle = 'Cancelled';
                                } else if (stageCompleted) {
                                  if (stage.time != null && stage.time!.isNotEmpty) {
                                    final t = stage.time!.trim();
                                    if (t.toLowerCase() == 'done' || t.toLowerCase() == 'completed') {
                                      subtitle = 'Completed';
                                    } else {
                                      subtitle = 'Completed at $t';
                                    }
                                  } else {
                                    subtitle = 'Completed';
                                  }
                                } else if (isCurrent) {
                                  subtitle = (stage.time != null &&
                                          stage.time!.isNotEmpty &&
                                          stage.time!.toLowerCase() != 'pending')
                                      ? 'In Progress (${stage.time})'
                                      : 'In progress';
                                } else {
                                  subtitle = 'Pending';
                                }

                                return _buildTimelineStep(
                                  title: stage.displayTitle,
                                  subtitle: subtitle,
                                  isCompleted: stageCompleted,
                                  isCurrent: isCurrent,
                                  isLast: isLast,
                                  isStepCancelled: isStepCancelled,
                                );
                              });
                            }(),
                          ] else ...[
                            _buildTimelineStep(
                              title: 'Order Placed',
                              subtitle: 'Order received on server',
                              isCompleted: true,
                              isCurrent: false,
                              isLast: false,
                            ),
                            _buildTimelineStep(
                              title: 'Accepted by Store',
                              subtitle: isCancelled ? 'Cancelled' : 'Store kitchen confirmed and printed KOT',
                              isCompleted: !isCancelled &&
                                  (isDelivered ||
                                      effectiveOrder.status == OrderStatus.preparing ||
                                      effectiveOrder.status == OrderStatus.outForDelivery),
                              isCurrent: !isCancelled && !isDelivered && effectiveOrder.status == OrderStatus.placed,
                              isLast: false,
                              isStepCancelled: isCancelled,
                            ),
                            _buildTimelineStep(
                              title: isCancelled ? 'Order Cancelled' : 'Kitchen Preparing Delicacies',
                              subtitle: isCancelled
                                  ? 'Cancelled by customer / outlet'
                                  : (isDelivered
                                      ? 'Delicacies prepared fresh'
                                      : 'Cooking freshly with pure ingredients and desi ghee'),
                              isCompleted: !isCancelled &&
                                  (isDelivered || effectiveOrder.status == OrderStatus.outForDelivery),
                              isCurrent: !isCancelled && !isDelivered && effectiveOrder.status == OrderStatus.preparing,
                              isLast: false,
                              isStepCancelled: isCancelled,
                            ),
                            _buildTimelineStep(
                              title: 'Food Ready & Packed',
                              subtitle: isCancelled ? 'Cancelled' : (isDelivered ? 'Tamper-proof sealed' : 'Packed, sealed & placed on counter'),
                              isCompleted: !isCancelled && (isDelivered || effectiveOrder.status == OrderStatus.outForDelivery),
                              isCurrent: false,
                              isLast: false,
                              isStepCancelled: isCancelled,
                            ),
                            _buildTimelineStep(
                              title: isDelivered ? 'Delivered with Happiness' : 'Out for Delivery / Pickup',
                              subtitle: isCancelled ? 'Cancelled' : (isDelivered ? 'Order handed over successfully' : 'Handed to delivery partner or customer'),
                              isCompleted: !isCancelled && isDelivered,
                              isCurrent: !isCancelled && !isDelivered && effectiveOrder.status == OrderStatus.outForDelivery,
                              isLast: true,
                              isStepCancelled: isCancelled,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Delivery Partner / Outlet Valet Card (only when active)
                    if (!isCancelled) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: AppColors.goldLight,
                              child: const Icon(Icons.person, color: AppColors.goldDark),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    effectiveOrder.deliveryPartnerName,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Row(
                                    children: [
                                      Icon(Icons.star, size: 14, color: AppColors.gold),
                                      SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          '4.9 • Haldiram Certified Valet',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Calling valet ${effectiveOrder.deliveryPartnerPhone}...')),
                                );
                              },
                              icon: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFDCFCE7),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.call, size: 18, color: AppColors.vegGreen),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Order Items Summary
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Items in this Order',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...effectiveOrder.items.map((item) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  const VegBadge(size: 14),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${item.quantity}x ${item.product.name} (${item.weightOption.label})',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '₹${item.totalPrice.toInt()}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          const Divider(height: 20, color: AppColors.border),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Flexible(
                                child: Text(
                                  'Total Amount Paid',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '₹${effectiveOrder.grandTotal.round()}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Direct Order Cancellation (Only if active and not delivered or cancelled)
                    if (!isDelivered &&
                        !isCancelled &&
                        effectiveOrder.status != OrderStatus.cancelled &&
                        effectiveOrder.status != OrderStatus.delivered) ...[
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: () => _confirmCancelOrder(context, effectiveOrder),
                          icon: const Icon(Icons.cancel_outlined, color: Colors.red, size: 18),
                          label: const Text(
                            'Cancel This Order',
                            style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],

                    // Order Something Else Button when Cancelled
                    if (isCancelled) ...[
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pushAndRemoveUntil(
                              MaterialPageRoute(builder: (_) => const MainNavigationScreen(initialIndex: 1)),
                              (route) => false,
                            );
                          },
                          icon: const Icon(Icons.restaurant_menu_rounded, size: 18),
                          label: const Text('Order Something Else'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],

                    // Navigation & Invoice Actions
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => OrderReceiptSheet.show(context, effectiveOrder.orderId),
                        icon: const Icon(Icons.receipt_long_rounded, size: 18, color: AppColors.primary),
                        label: const Text(
                          'View GST Tax Invoice / Cash Memo',
                          style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
                          );
                        },
                        icon: const Icon(Icons.history_edu_rounded, size: 18),
                        label: const Text('View All Orders History'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isCancelled ? Colors.grey.shade800 : AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _handleBack(context),
                        icon: const Icon(Icons.home_outlined, size: 18),
                        label: const Text('Return to Home'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTimelineStep({
    required String title,
    required String subtitle,
    required bool isCompleted,
    required bool isCurrent,
    required bool isLast,
    bool isStepCancelled = false,
  }) {
    Color circleColor;

    if (isStepCancelled) {
      circleColor = Colors.grey.shade400;
    } else if (isCompleted) {
      circleColor = AppColors.vegGreen;
    } else if (isCurrent) {
      circleColor = AppColors.gold;
    } else {
      circleColor = Colors.grey.shade300;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: circleColor,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: isStepCancelled
                      ? const Icon(Icons.close, size: 12, color: Colors.white)
                      : (isCompleted
                          ? const Icon(Icons.check, size: 14, color: Colors.white)
                          : (isCurrent
                              ? const SizedBox(
                                  width: 10,
                                  height: 10,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(Colors.black),
                                  ),
                                )
                              : null)),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isCompleted ? AppColors.vegGreen : Colors.grey.shade300,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      decoration: isStepCancelled ? TextDecoration.lineThrough : null,
                      color: isStepCancelled
                          ? Colors.grey.shade500
                          : (isCompleted || isCurrent ? AppColors.textPrimary : Colors.grey.shade500),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isStepCancelled ? Colors.red.shade400 : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmCancelOrder(BuildContext context, OrderModel order) {
    final reasonController = TextEditingController(text: 'Customer changed mind');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cancel Order?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Are you sure you want to cancel this order? Any payment made will be refunded within 24 hours.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(
                hintText: 'Reason for cancellation...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Keep Order'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              String authPhone = '9876543210';
              try {
                authPhone = context.read<AuthCubit>().state.user.phone;
              } catch (_) {}

              final success = await context.read<OrderCubit>().cancelActiveOrder(
                    order.orderId,
                    phone: authPhone,
                    reason: reasonController.text.trim(),
                  );
              if (context.mounted) {
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Order cancelled. Refund initiated to original payment method.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } else {
                  final err = context.read<OrderCubit>().state.errorMessage ?? 'Could not cancel order';
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err), backgroundColor: Colors.red),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm Cancel'),
          ),
        ],
      ),
    );
  }
}
