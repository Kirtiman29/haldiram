import '../models/restaurant_outlet.dart';

abstract class OutletRepository {
  Future<List<RestaurantOutletModel>> getOutlets();
  Future<RestaurantOutletModel?> autoDetectNearestStore({double? latitude, double? longitude});
  Future<bool> selectStore(String phone, String storeCode);
}
