import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/shimmer_loading.dart';
import '../../../domain/models/restaurant_outlet.dart';
import '../../../domain/repositories/outlet_repository.dart';
import '../../blocs/auth/auth_cubit.dart';
import '../../blocs/cart/cart_cubit.dart';
import '../../blocs/catalog/catalog_cubit.dart';
import '../../blocs/home/home_cubit.dart';

class OutletsScreen extends StatefulWidget {
  final Function(int tabIndex, String? categoryId)? onSelectOutlet;

  const OutletsScreen({super.key, this.onSelectOutlet});

  @override
  State<OutletsScreen> createState() => _OutletsScreenState();
}

class _OutletsScreenState extends State<OutletsScreen> {
  late Future<List<RestaurantOutletModel>> _outletsFuture;
  bool _isMapView = false;

  @override
  void initState() {
    super.initState();
    _loadOutlets();
  }

  void _loadOutlets() {
    try {
      _outletsFuture = context.read<OutletRepository>().getOutlets();
    } catch (_) {
      _outletsFuture = Future.value([]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBg,
      appBar: AppBar(
        title: const Text('Haldiram Outlets & Dine-In'),
        backgroundColor: Colors.white,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: Icon(
              _isMapView ? Icons.view_agenda_rounded : Icons.map_rounded,
              color: AppColors.primary,
            ),
            tooltip: _isMapView ? 'List View' : 'Map Radar View',
            onPressed: () {
              setState(() {
                _isMapView = !_isMapView;
              });
            },
          ),
        ],
      ),
      body: FutureBuilder<List<RestaurantOutletModel>>(
        future: _outletsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const ShimmerLoading(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    OutletCardSkeleton(),
                    OutletCardSkeleton(),
                    OutletCardSkeleton(),
                  ],
                ),
              ),
            );
          }

          final outlets = snapshot.data ?? [];
          if (outlets.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.storefront_outlined, size: 48, color: AppColors.textMuted),
                  const SizedBox(height: 12),
                  const Text('No outlets available right now.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => setState(() => _loadOutlets()),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (_isMapView) {
            return _buildStoreRadarView(context, outlets);
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              setState(() => _loadOutlets());
              await _outletsFuture;
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: outlets.length,
              itemBuilder: (context, index) {
                final outlet = outlets[index];
                return _buildOutletCard(context, outlet, isNearest: index == 0);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildStoreRadarView(BuildContext context, List<RestaurantOutletModel> outlets) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Row(
              children: [
                Icon(Icons.radar_rounded, color: AppColors.gold, size: 32),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Haldiram Store Radar',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Real-time proximity & live counter access',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...outlets.map((outlet) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.goldLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          outlet.name,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          outlet.canOrder
                              ? '${outlet.distanceKm} km away • Open till 11 PM'
                              : '${outlet.distanceKm} km away • 🔴 Offline (Orders Paused)',
                          style: TextStyle(
                            fontSize: 12,
                            color: outlet.canOrder ? AppColors.textSecondary : Colors.red.shade700,
                            fontWeight: outlet.canOrder ? FontWeight.normal : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: outlet.canOrder
                        ? () {
                            _applySelectedOutlet(context, outlet);
                            if (widget.onSelectOutlet != null) {
                              widget.onSelectOutlet!(1, 'all');
                            }
                          }
                        : () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  outlet.offlineNotice ??
                                      '${outlet.name} is currently offline. Online orders paused.',
                                ),
                                backgroundColor: Colors.red.shade700,
                              ),
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: outlet.canOrder ? AppColors.primary : Colors.grey.shade400,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      minimumSize: Size.zero,
                    ),
                    child: Text(outlet.canOrder ? 'Order' : 'Offline', style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildOutletCard(BuildContext context, RestaurantOutletModel outlet, {bool isNearest = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Outlet Banner Image
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: SizedBox(
                  height: 140,
                  width: double.infinity,
                  child: Image.network(
                    outlet.bannerImageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: const Color(0xFFF3E8E2),
                      child: const Center(
                        child: Icon(Icons.store_rounded, size: 40, color: AppColors.primary),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: outlet.canOrder ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        outlet.canOrder ? Icons.check_circle_outline : Icons.pause_circle_outline,
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isNearest
                            ? (outlet.canOrder ? 'NEAREST • ONLINE' : 'NEAREST • OFFLINE')
                            : (outlet.canOrder ? 'ONLINE' : 'OFFLINE'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.near_me_rounded, color: AppColors.gold, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        '${outlet.distanceKm} km away',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Outlet Info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!outlet.canOrder)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline_rounded, color: Colors.red, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            outlet.offlineNotice ??
                                'Store Manager has temporarily paused online orders due to kitchen rush. Please choose another nearby active outlet.',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF991B1B),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        outlet.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          Text(
                            outlet.rating.toString(),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.vegGreen,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(Icons.star, size: 12, color: AppColors.vegGreen),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  outlet.address,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: outlet.canOrder ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: outlet.canOrder ? const Color(0xFF86EFAC) : const Color(0xFFF87171),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 7,
                          color: outlet.canOrder ? AppColors.vegGreen : Colors.red,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          outlet.canOrder
                              ? 'Accepting Online Orders'
                              : 'Online Orders Paused (Offline)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: outlet.canOrder ? AppColors.vegGreen : Colors.red.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    const Icon(Icons.access_time_filled, size: 14, color: AppColors.vegGreen),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        outlet.openTimings,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.vegGreen,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Tags
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (outlet.dineInAvailable)
                      _buildServiceTag(Icons.restaurant, 'Dine-In Available'),
                    if (outlet.takeawayAvailable)
                      _buildServiceTag(Icons.takeout_dining, 'Quick Takeaway'),
                  ],
                ),
                const Divider(height: 24, color: AppColors.border),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Calling outlet: ${outlet.phone}')),
                          );
                        },
                        icon: const Icon(Icons.call, size: 16),
                        label: const Text('Call'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: outlet.canOrder
                            ? () {
                                _applySelectedOutlet(context, outlet);
                                if (widget.onSelectOutlet != null) {
                                  widget.onSelectOutlet!(1, 'all');
                                } else {
                                  Navigator.of(context).pop();
                                }
                              }
                            : () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      outlet.offlineNotice ??
                                          '${outlet.name} is currently offline. Please choose another active outlet.',
                                    ),
                                    backgroundColor: Colors.red.shade700,
                                  ),
                                );
                              },
                        icon: Icon(
                          outlet.canOrder ? Icons.shopping_bag_outlined : Icons.pause_circle_outline,
                          size: 16,
                        ),
                        label: Text(outlet.canOrder ? 'Order Now' : 'Orders Paused (Offline)'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: outlet.canOrder ? AppColors.primary : Colors.grey.shade400,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _applySelectedOutlet(BuildContext context, RestaurantOutletModel outlet) {
    String? phone;
    try {
      final auth = context.read<AuthCubit>().state;
      if (auth.isLoggedIn) phone = auth.user.phone;
    } catch (_) {}
    context.read<HomeCubit>().selectOutlet(outlet, customerPhone: phone);
    try {
      context.read<CartCubit>().setStoreCode(outlet.id);
    } catch (_) {}
    try {
      context.read<CatalogCubit>().loadCatalog(storeCode: outlet.id);
    } catch (_) {}
  }

  Widget _buildServiceTag(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.creamBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
