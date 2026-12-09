import '../../core/network/api_client.dart';
import '../../core/network/api_constants.dart';
import '../../domain/models/cart_item.dart';
import '../../domain/models/cart_validation.dart';
import '../../domain/models/category.dart';
import '../../domain/models/loyalty_profile.dart';
import '../../domain/models/order.dart';
import '../../domain/models/order_api_models.dart';
import '../../domain/models/order_receipt.dart';
import '../../domain/models/order_tracking_details.dart';
import '../../domain/models/product.dart';
import '../../domain/models/restaurant_outlet.dart';

abstract class HaldiramRemoteDataSource {
  // Auth
  Future<Map<String, dynamic>> sendOtp({required String phone, String channel = 'whatsapp'});
  Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String otpCode,
    String? name,
    String? email,
  });

  // Stores
  Future<List<RestaurantOutletModel>> getStores({double? lat, double? lng, String? city});
  Future<Map<String, dynamic>> autoDetectStore({double? latitude, double? longitude});
  Future<Map<String, dynamic>> getNearestStore({required double latitude, required double longitude});
  Future<Map<String, dynamic>> selectStore({required String phone, required String storeCode});

  // Menu
  Future<List<ProductModel>> getMenu({String? category, String? storeId, String? customerPhone});
  Future<List<CategoryModel>> getCategories({String? storeId});

  // Favorites
  Future<Map<String, dynamic>> toggleFavorite({required String phone, required String productId});
  Future<List<ProductModel>> getFavorites({required String phone});

  // Cart
  Future<CartValidationModel> validateCart({
    required String storeId,
    required List<CartItemModel> items,
    String? promoCode,
    int? redeemLoyaltyCoins,
    String? customerPhone,
    String orderType = 'DELIVERY',
  });

  // Loyalty
  Future<LoyaltyProfileModel> getLoyaltyProfile({String? customerId, String? phone});

  // Orders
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
    String paymentMethod = 'ONLINE',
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
  });
  Future<OrderTrackingDetails> trackOrder(dynamic orderId);
  Future<PaymentVerificationResult> verifyPayment({
    required dynamic orderId,
    required String gateway,
    required String gatewayOrderId,
    required String gatewayPaymentId,
    required String gatewaySignature,
    double? amountPaid,
  });
  Future<OrderReceiptModel> getOrderReceipt(dynamic orderId);
  Future<OrderCancelResult> cancelOrder({
    required dynamic orderId,
    required String phone,
    required String reason,
  });
  Future<List<OrderModel>> getOrderHistory({required String phone});

  // Profile & Addresses
  Future<Map<String, dynamic>> getProfile({String? phone});
  Future<Map<String, dynamic>> updateProfile({
    required String phone,
    String? name,
    String? email,
  });
  Future<Map<String, dynamic>> saveAddress({
    required String phone,
    required String addressLabel,
    required String fullAddress,
    String? landmark,
    required String city,
    required String pincode,
    double? latitude,
    double? longitude,
    bool isDefault = true,
  });
}

class HaldiramRemoteDataSourceImpl implements HaldiramRemoteDataSource {
  final ApiClient apiClient;

  HaldiramRemoteDataSourceImpl({ApiClient? client})
      : apiClient = client ?? ApiClient();

  String _cleanPhone10(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10) {
      return digits.substring(digits.length - 10);
    }
    return digits.isEmpty ? '9876543210' : digits;
  }

  String _deriveCategoryId(Map<String, dynamic> cat) {
    final explicitId = cat['category_id']?.toString() ?? cat['id']?.toString() ?? '';
    if (explicitId.isNotEmpty) return explicitId;

    final rawName = (cat['category']?.toString() ??
            cat['category_title']?.toString() ??
            cat['name']?.toString() ??
            '')
        .trim();
    if (rawName.isEmpty) return 'all';

    final lower = rawName.toLowerCase();
    if (lower.contains('sweet') || lower.contains('mithai')) return 'sweets';
    if (lower.contains('chaat')) return 'chaat';
    if (lower.contains('namkeen') || lower.contains('snack')) return 'namkeen';
    if (lower.contains('thali') || lower.contains('meal')) return 'thali';
    if (lower.contains('beverage') || lower.contains('shake') || lower.contains('drink')) return 'beverages';
    return lower.replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');
  }

  // Section 1: Authentication
  @override
  Future<Map<String, dynamic>> sendOtp({required String phone, String channel = 'whatsapp'}) async {
    final body = {
      'phone': _cleanPhone10(phone),
      'channel': channel,
    };
    return await apiClient.post(ApiConstants.authSendOtp, body: body);
  }

  @override
  Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String otpCode,
    String? name,
    String? email,
  }) async {
    final body = {
      'phone': _cleanPhone10(phone),
      'otp_code': otpCode,
      if (name != null && name.isNotEmpty) 'name': name,
      if (email != null && email.isNotEmpty) 'email': email,
    };
    return await apiClient.post(ApiConstants.authVerifyOtp, body: body);
  }

  // Section 2: Store Locator & Outlet Geolocation
  @override
  Future<List<RestaurantOutletModel>> getStores({double? lat, double? lng, String? city}) async {
    final queryParams = <String, dynamic>{
      if (lat != null) 'latitude': lat.toString(),
      if (lng != null) 'longitude': lng.toString(),
      if (city != null && city.isNotEmpty) 'city': city,
    };

    final response = await apiClient.get(ApiConstants.stores, queryParams: queryParams);
    final rawStores = response['stores'] as List<dynamic>? ?? [];
    return rawStores
        .map((s) => RestaurantOutletModel.fromJson(s as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Map<String, dynamic>> autoDetectStore({double? latitude, double? longitude}) async {
    final queryParams = <String, dynamic>{
      if (latitude != null) 'latitude': latitude.toString(),
      if (longitude != null) 'longitude': longitude.toString(),
    };
    return await apiClient.get(ApiConstants.storesAutoDetect, queryParams: queryParams);
  }

  @override
  Future<Map<String, dynamic>> getNearestStore({required double latitude, required double longitude}) async {
    return await apiClient.get(
      ApiConstants.storesNearest,
      queryParams: {'latitude': latitude, 'longitude': longitude},
    );
  }

  @override
  Future<Map<String, dynamic>> selectStore({required String phone, required String storeCode}) async {
    final body = {
      'phone': _cleanPhone10(phone),
      'store_code': storeCode,
    };
    return await apiClient.post(ApiConstants.customerSelectStore, body: body);
  }

  // Section 3: Menu Catalog
  @override
  Future<List<ProductModel>> getMenu({String? category, String? storeId, String? customerPhone}) async {
    final queryParams = <String, dynamic>{
      if (category != null && category.isNotEmpty && category != 'all') 'category': category,
      if (storeId != null && storeId.isNotEmpty) 'store_id': storeId,
      if (customerPhone != null && customerPhone.isNotEmpty)
        'customer_phone': _cleanPhone10(customerPhone),
    };

    final response = await apiClient.get(ApiConstants.menu, queryParams: queryParams);
    final List<ProductModel> products = [];

    // 1. Support live backend category list with nested items
    if (response['categories'] is List) {
      for (final cat in response['categories'] as List) {
        if (cat is Map<String, dynamic> && cat['items'] is List) {
          final catId = _deriveCategoryId(cat);
          final catName = cat['category']?.toString() ??
              cat['category_title']?.toString() ??
              cat['name']?.toString() ??
              '';
          for (final item in cat['items'] as List) {
            if (item is Map<String, dynamic>) {
              final mutableItem = Map<String, dynamic>.from(item);
              if (!mutableItem.containsKey('category_id') || mutableItem['category_id'] == null) {
                mutableItem['category_id'] = catId;
              }
              if (!mutableItem.containsKey('category') && catName.isNotEmpty) {
                mutableItem['category'] = catName;
              }
              products.add(ProductModel.fromJson(mutableItem));
            }
          }
        }
      }
    }
    // 2. Support flat menu list if backend returns 'menu'
    else if (response['menu'] is List) {
      for (final item in response['menu'] as List) {
        if (item is Map<String, dynamic>) {
          products.add(ProductModel.fromJson(item));
        }
      }
    }

    return products;
  }

  @override
  Future<List<CategoryModel>> getCategories({String? storeId}) async {
    final queryParams = <String, dynamic>{
      if (storeId != null && storeId.isNotEmpty) 'store_id': storeId,
    };

    final response = await apiClient.get(ApiConstants.menu, queryParams: queryParams);
    final List<CategoryModel> categories = [];

    if (response['categories'] is List) {
      for (final cat in response['categories'] as List) {
        if (cat is Map<String, dynamic>) {
          final catId = _deriveCategoryId(cat);
          final title = cat['category']?.toString() ??
              cat['category_title']?.toString() ??
              cat['name']?.toString() ??
              'Category';
          final bannerImage = cat['banner_image']?.toString() ?? cat['image_url']?.toString() ?? '';
          final count = (cat['count'] as num?)?.toInt() ??
              (cat['items_count'] as num?)?.toInt() ??
              (cat['items'] as List?)?.length ??
              0;

          String hindiName = 'पारंपरिक स्वाद';
          String emoji = '🍽️';

          final lowerId = catId.toLowerCase();
          final lowerTitle = title.toLowerCase();

          if (lowerId.contains('sweet') || lowerId.contains('mithai') || lowerTitle.contains('sweet') || lowerTitle.contains('mithai')) {
            hindiName = 'शाही मिठाई';
            emoji = '🍬';
          } else if (lowerId.contains('chaat') || lowerId.contains('snack') || lowerTitle.contains('chaat') || lowerTitle.contains('snack')) {
            hindiName = 'चाट एवं नमकीन';
            emoji = '🥨';
          } else if (lowerId.contains('beverage') || lowerId.contains('shake') || lowerTitle.contains('beverage') || lowerTitle.contains('shake')) {
            hindiName = 'शरबत एवं पेय';
            emoji = '🥤';
          } else if (lowerId.contains('thali') || lowerId.contains('meal') || lowerTitle.contains('thali')) {
            hindiName = 'महाराजा थाली';
            emoji = '🍛';
          } else if (lowerId.contains('namkeen') || lowerTitle.contains('namkeen')) {
            hindiName = 'कुरकुरी नमकीन';
            emoji = '🥨';
          }

          String finalBanner = bannerImage;
          if (finalBanner.startsWith('/')) {
            finalBanner = '${ApiConstants.baseUrl}$finalBanner';
          }

          categories.add(CategoryModel(
            id: catId,
            name: title,
            hindiName: hindiName,
            iconEmoji: emoji,
            imageUrl: finalBanner,
            itemCount: count,
          ));
        }
      }
    }
    return categories;
  }

  // Section 4: Wishlist & Favorites
  @override
  Future<Map<String, dynamic>> toggleFavorite({required String phone, required String productId}) async {
    final body = {
      'customer_phone': _cleanPhone10(phone),
      'product_id': productId,
    };
    return await apiClient.post(ApiConstants.favoritesToggle, body: body);
  }

  @override
  Future<List<ProductModel>> getFavorites({required String phone}) async {
    final queryParams = {'customer_phone': _cleanPhone10(phone)};
    final response = await apiClient.get(ApiConstants.favorites, queryParams: queryParams);
    final rawFavorites = response['favorites'] as List<dynamic>? ?? [];
    return rawFavorites.map((f) {
      final map = Map<String, dynamic>.from(f as Map);
      map['is_favorite'] = true;
      return ProductModel.fromJson(map);
    }).toList();
  }

  // Section 5: Cart Validation & GST
  @override
  Future<CartValidationModel> validateCart({
    required String storeId,
    required List<CartItemModel> items,
    String? promoCode,
    int? redeemLoyaltyCoins,
    String? customerPhone,
    String orderType = 'DELIVERY',
  }) async {
    final body = {
      if (storeId.isNotEmpty) 'store_id': storeId,
      'items': items.map((i) {
        return {
          'product_id': i.product.id,
          'quantity': i.quantity,
          if (i.weightOption.label.isNotEmpty) 'special_notes': i.weightOption.label,
        };
      }).toList(),
      if (promoCode != null && promoCode.isNotEmpty) 'coupon_code': promoCode,
      'redeem_loyalty_points': redeemLoyaltyCoins ?? 0,
      'order_type': orderType.toLowerCase(),
      if (customerPhone != null && customerPhone.isNotEmpty)
        'customer_phone': _cleanPhone10(customerPhone),
    };

    final response = await apiClient.post(ApiConstants.cartValidate, body: body);
    return CartValidationModel.fromJson(response);
  }

  // Section 8: Haldiram Club Loyalty
  @override
  Future<LoyaltyProfileModel> getLoyaltyProfile({String? customerId, String? phone}) async {
    final queryParams = <String, dynamic>{
      'phone': _cleanPhone10(phone ?? '9876543210'),
      if (customerId != null && customerId.isNotEmpty) 'customer_id': customerId,
    };

    final response = await apiClient.get(ApiConstants.loyalty, queryParams: queryParams);
    return LoyaltyProfileModel.fromJson(response);
  }

  // Section 6: Orders & Live Tracking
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
    String paymentMethod = 'ONLINE',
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
    final normalizedMode = orderMode.toLowerCase();
    final String orderType;
    if (normalizedMode == 'takeaway' || normalizedMode == 'pickup') {
      orderType = 'takeaway';
    } else if (normalizedMode == 'dine_in' || normalizedMode == 'dinein') {
      orderType = 'dine_in';
    } else {
      orderType = 'delivery';
    }

    final normalizedPayment = paymentMethod.toLowerCase() == 'cod' ? 'cod' : 'upi';

    final body = {
      if (storeId.isNotEmpty) 'store_id': storeId,
      'customer': {
        'name': customerName,
        'phone': _cleanPhone10(customerPhone),
        if (customerEmail.isNotEmpty) 'email': customerEmail,
        if (deliveryAddress != null && deliveryAddress.isNotEmpty)
          'delivery_address': deliveryAddress,
        'pincode': pincode ?? '400601',
        'city': 'Thane',
      },
      'items': items.map((i) {
        final note = (specialInstructions != null && specialInstructions.isNotEmpty)
            ? specialInstructions
            : (i.weightOption.label.isNotEmpty ? i.weightOption.label : null);
        return {
          'product_id': i.product.id,
          'quantity': i.quantity,
          'special_notes': ?note,
        };
      }).toList(),
      'order_type': orderType,
      if (tableNumber != null && tableNumber.isNotEmpty) 'table_number': tableNumber,
      'payment_method': normalizedPayment,
      if (couponCode != null && couponCode.isNotEmpty) 'coupon_code': couponCode,
      'loyalty_points_redeemed': loyaltyPointsRedeemed ?? 0,
      'client_app_version': '2.4.0-android',
    };

    final headers = authToken != null && authToken.isNotEmpty
        ? {'Authorization': 'Bearer $authToken'}
        : null;

    final response = await apiClient.post(ApiConstants.orders, body: body, headers: headers);
    return OrderPlacementResult.fromJson(response);
  }

  @override
  Future<OrderTrackingDetails> trackOrder(dynamic orderId) async {
    final response = await apiClient.get(ApiConstants.orderTrack(orderId));
    return OrderTrackingDetails.fromJson(response);
  }

  @override
  Future<PaymentVerificationResult> verifyPayment({
    required dynamic orderId,
    required String gateway,
    required String gatewayOrderId,
    required String gatewayPaymentId,
    required String gatewaySignature,
    double? amountPaid,
  }) async {
    final body = {
      'order_id': orderId.toString(),
      'gateway': gateway.toLowerCase(),
      'transaction_id': gatewayPaymentId,
      'gateway_signature': gatewaySignature,
      'amount_paid': amountPaid ?? 0.0,
    };

    final response = await apiClient.post(ApiConstants.verifyPayment, body: body);
    return PaymentVerificationResult.fromJson(response);
  }

  @override
  Future<OrderReceiptModel> getOrderReceipt(dynamic orderId) async {
    final response = await apiClient.get(ApiConstants.orderReceipt(orderId));
    return OrderReceiptModel.fromJson(response);
  }

  @override
  Future<OrderCancelResult> cancelOrder({
    required dynamic orderId,
    required String phone,
    required String reason,
  }) async {
    final body = {
      'phone': _cleanPhone10(phone),
      'reason': reason,
    };
    final response = await apiClient.post(ApiConstants.orderCancel(orderId), body: body);
    return OrderCancelResult.fromJson(response);
  }

  @override
  Future<List<OrderModel>> getOrderHistory({required String phone}) async {
    final queryParams = {'phone': _cleanPhone10(phone)};
    final response = await apiClient.get(ApiConstants.orderHistory, queryParams: queryParams);
    final rawOrders = response['orders'] as List<dynamic>? ?? [];
    return rawOrders
        .map((o) => OrderModel.fromHistoryJson(o as Map<String, dynamic>))
        .toList();
  }

  // Section 7: Consumer Profile & Addresses
  @override
  Future<Map<String, dynamic>> getProfile({String? phone}) async {
    final queryParams = <String, dynamic>{
      'phone': _cleanPhone10(phone ?? '9876543210'),
    };
    return await apiClient.get(ApiConstants.profile, queryParams: queryParams);
  }

  @override
  Future<Map<String, dynamic>> updateProfile({
    required String phone,
    String? name,
    String? email,
  }) async {
    final body = {
      'phone': _cleanPhone10(phone),
      'name': name ?? 'Haldiram Customer',
      'email': ?email,
    };
    return await apiClient.put(ApiConstants.profile, body: body);
  }

  @override
  Future<Map<String, dynamic>> saveAddress({
    required String phone,
    required String addressLabel,
    required String fullAddress,
    String? landmark,
    required String city,
    required String pincode,
    double? latitude,
    double? longitude,
    bool isDefault = true,
  }) async {
    final body = {
      'phone': _cleanPhone10(phone),
      'address_label': addressLabel,
      'full_address': fullAddress,
      if (landmark != null && landmark.isNotEmpty) 'landmark': landmark,
      'city': city,
      'pincode': pincode,
      'is_default': isDefault,
    };
    return await apiClient.post(ApiConstants.profileAddresses, body: body);
  }
}
