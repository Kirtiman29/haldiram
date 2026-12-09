import '../../domain/models/restaurant_outlet.dart';
import '../../domain/repositories/outlet_repository.dart';
import '../datasources/haldiram_remote_data_source.dart';
import '../datasources/mock_haldiram_data.dart';

class OutletRepositoryImpl implements OutletRepository {
  final HaldiramRemoteDataSource remoteDataSource;
  final List<RestaurantOutletModel> _knownStoresCache = [];

  OutletRepositoryImpl({HaldiramRemoteDataSource? dataSource})
      : remoteDataSource = dataSource ?? HaldiramRemoteDataSourceImpl() {
    // Seed flagship outlets so offline stores are never lost even if backend excludes them
    _knownStoresCache.addAll([
      const RestaurantOutletModel(
        id: '01a1487e-0e4f-701e-ab32-c9b993fba4bf',
        name: 'Thane Haldiram',
        address: 'Haldiram Retail Outlet, Gokhale Road, Naupada',
        distanceKm: 1.36,
        rating: 4.8,
        openTimings: '08:30 AM - 11:00 PM',
        phone: '+91-22-2533-8900',
        bannerImageUrl: 'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?w=600&auto=format&fit=crop&q=80',
        isOnline: false,
        canOrder: false,
        statusLabel: '🔴 ONLINE ORDERS PAUSED',
        offlineNotice: 'Store Manager has temporarily paused online orders due to kitchen rush. Please choose another nearby active outlet.',
        isDeliverable: false,
      ),
      const RestaurantOutletModel(
        id: '01a15e0a-4352-7b44-ae76-2071a87e032b',
        name: 'Mulund',
        address: 'Haldiram Retail Outlet, Gokhale Road, Naupada',
        distanceKm: 1.36,
        rating: 4.8,
        openTimings: '08:30 AM - 11:00 PM',
        phone: '+91-22-2533-8900',
        bannerImageUrl: 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=600&auto=format&fit=crop&q=80',
        isOnline: true,
        canOrder: true,
        statusLabel: '🟢 OPEN NOW (Accepting Orders)',
        isDeliverable: true,
      ),
      const RestaurantOutletModel(
        id: '01a16341-11b4-7c6e-9e1c-df78667ec6cf',
        name: 'Haldiram Central DC (Bhiwandi Hub)',
        address: 'Haldiram Retail Outlet, Gokhale Road, Naupada',
        distanceKm: 1.36,
        rating: 4.8,
        openTimings: '08:30 AM - 11:00 PM',
        phone: '+91-22-2533-8900',
        bannerImageUrl: 'https://images.unsplash.com/photo-1546833999-b9f581a1996d?w=500&auto=format&fit=crop&q=80',
        isOnline: true,
        canOrder: true,
        statusLabel: '🟢 OPEN NOW (Accepting Orders)',
        isDeliverable: true,
      ),
    ]);
  }

  @override
  Future<List<RestaurantOutletModel>> getOutlets() async {
    try {
      final remoteStores = await remoteDataSource.getStores();
      if (remoteStores.isNotEmpty) {
        final currentRemoteIds = remoteStores.map((s) => s.id).toSet();

        // 1. Update/Add stores returned by backend
        for (final s in remoteStores) {
          final idx = _knownStoresCache.indexWhere((k) => k.id == s.id || (k.name == s.name));
          if (idx != -1) {
            _knownStoresCache[idx] = s;
          } else {
            _knownStoresCache.add(s);
          }
        }

        // 2. Any store known to app that backend omitted (because it went offline):
        // DO NOT REMOVE IT! Retain it and show with OFFLINE tag:
        for (int i = 0; i < _knownStoresCache.length; i++) {
          final cachedStore = _knownStoresCache[i];
          final isPresentInRemote = currentRemoteIds.contains(cachedStore.id) ||
              remoteStores.any((r) => r.name.toLowerCase() == cachedStore.name.toLowerCase());
          if (!isPresentInRemote) {
            _knownStoresCache[i] = cachedStore.copyWith(
              isOnline: false,
              canOrder: false,
              statusLabel: '🔴 ONLINE ORDERS PAUSED',
              offlineNotice: 'Store Manager has temporarily paused online orders due to kitchen rush. Please choose another nearby active outlet.',
              isDeliverable: false,
            );
          }
        }

        // 3. Return full list without removing offline stores
        final result = List<RestaurantOutletModel>.from(_knownStoresCache);
        result.sort((a, b) {
          if (a.canOrder == b.canOrder) {
            return a.distanceKm.compareTo(b.distanceKm);
          }
          return a.canOrder ? -1 : 1;
        });
        return result;
      }
    } catch (_) {
      // Fallback
    }
    return _knownStoresCache.isNotEmpty ? _knownStoresCache : MockHaldiramData.outlets;
  }

  @override
  Future<RestaurantOutletModel?> autoDetectNearestStore({double? latitude, double? longitude}) async {
    try {
      final res = await remoteDataSource.autoDetectStore(latitude: latitude, longitude: longitude);
      final nearest = res['auto_selected_store'] ?? res['nearest_store'];
      if (nearest is Map<String, dynamic>) {
        return RestaurantOutletModel.fromJson(nearest);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> selectStore(String phone, String storeCode) async {
    try {
      final res = await remoteDataSource.selectStore(phone: phone, storeCode: storeCode);
      final status = res['status']?.toString().toLowerCase();
      return status == 'success' || status == 'ok';
    } catch (_) {
      return false;
    }
  }
}
