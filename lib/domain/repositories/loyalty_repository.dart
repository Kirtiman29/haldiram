import '../models/loyalty_profile.dart';

abstract class LoyaltyRepository {
  Future<LoyaltyProfileModel> getProfile({String? customerId, String? phone});
}
