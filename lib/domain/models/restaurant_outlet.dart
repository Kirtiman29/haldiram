import 'package:equatable/equatable.dart';

class RestaurantOutletModel extends Equatable {
  final String id;
  final String storeCode;
  final String name;
  final String address;
  final double distanceKm;
  final double rating;
  final String openTimings;
  final String phone;
  final bool dineInAvailable;
  final bool takeawayAvailable;
  final bool hasMithaiCounter;
  final bool hasChaatBazaar;
  final bool isPureVeg;
  final String bannerImageUrl;
  final bool isOnline;
  final bool canOrder;
  final String statusLabel;
  final String? offlineNotice;
  final bool isDeliverable;
  final double? latitude;
  final double? longitude;
  final double deliveryRadiusKm;
  final int estimatedDeliveryMinutes;

  const RestaurantOutletModel({
    required this.id,
    this.storeCode = '',
    required this.name,
    required this.address,
    required this.distanceKm,
    required this.rating,
    required this.openTimings,
    required this.phone,
    this.dineInAvailable = true,
    this.takeawayAvailable = true,
    this.hasMithaiCounter = true,
    this.hasChaatBazaar = true,
    this.isPureVeg = true,
    required this.bannerImageUrl,
    this.isOnline = true,
    this.canOrder = true,
    this.statusLabel = '🟢 OPEN NOW (Accepting Orders)',
    this.offlineNotice,
    this.isDeliverable = true,
    this.latitude,
    this.longitude,
    this.deliveryRadiusKm = 8.0,
    this.estimatedDeliveryMinutes = 25,
  });

  factory RestaurantOutletModel.fromJson(Map<String, dynamic> json) {
    final features = json['features'] as Map<String, dynamic>? ?? {};

    final openTime = json['opening_time']?.toString();
    final closeTime = json['closing_time']?.toString();
    String timings = json['timings']?.toString() ?? json['open_timings']?.toString() ?? '';
    if (timings.isEmpty && openTime != null && closeTime != null) {
      timings = '$openTime - $closeTime';
    }
    if (timings.isEmpty) {
      timings = '08:30 AM - 11:00 PM';
    }

    final addr = json['full_address']?.toString() ?? json['address']?.toString() ?? '';
    final phone = json['contact_phone']?.toString() ?? json['phone']?.toString() ?? '011-45678900';
    final pureVeg = features['pure_veg'] ?? features['is_pure_veg'] ?? true;
    final dineIn = features['dine_in_available'] ?? features['has_dine_in'] ?? true;
    final takeaway = features['takeaway_available'] ?? features['has_takeaway'] ?? true;
    final chaat = features['live_chaat_counter'] ?? features['has_chaat_bazaar'] ?? true;
    final mithai = features['mithai_gifting'] ?? features['has_mithai_counter'] ?? true;

    final serverOnline = json['server_status']?.toString().toUpperCase() != 'OFFLINE';
    final isOnline = json['is_online'] as bool? ?? serverOnline;
    final canOrder = json['can_order'] as bool? ?? isOnline;
    final statusLabel = json['status_label']?.toString() ??
        (isOnline ? '🟢 OPEN NOW (Accepting Orders)' : '🔴 ONLINE ORDERS PAUSED');
    final offlineNotice = json['offline_notice']?.toString();
    final isDeliverable = json['is_within_delivery_zone'] as bool? ??
        json['is_deliverable'] as bool? ??
        isOnline;

    final storeId = json['store_id']?.toString() ?? json['id']?.toString() ?? json['store_code']?.toString() ?? '';
    final storeCode = json['store_code']?.toString() ?? storeId;

    return RestaurantOutletModel(
      id: storeId,
      storeCode: storeCode,
      name: json['store_name']?.toString() ?? json['name']?.toString() ?? "Haldiram's Sweets & Restaurant",
      address: addr,
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? (json['delivery_radius_km'] as num?)?.toDouble() ?? 1.2,
      rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
      openTimings: timings,
      phone: phone,
      dineInAvailable: dineIn,
      takeawayAvailable: takeaway,
      hasMithaiCounter: mithai,
      hasChaatBazaar: chaat,
      isPureVeg: pureVeg,
      bannerImageUrl: json['banner_image_url']?.toString() ?? json['image_url']?.toString() ?? '',
      isOnline: isOnline,
      canOrder: canOrder,
      statusLabel: statusLabel,
      offlineNotice: offlineNotice,
      isDeliverable: isDeliverable,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      deliveryRadiusKm: (json['delivery_radius_km'] as num?)?.toDouble() ?? 8.0,
      estimatedDeliveryMinutes: (json['estimated_delivery_minutes'] as num?)?.toInt() ?? 25,
    );
  }

  RestaurantOutletModel copyWith({
    String? id,
    String? storeCode,
    String? name,
    String? address,
    double? distanceKm,
    double? rating,
    String? openTimings,
    String? phone,
    bool? dineInAvailable,
    bool? takeawayAvailable,
    bool? hasMithaiCounter,
    bool? hasChaatBazaar,
    bool? isPureVeg,
    String? bannerImageUrl,
    bool? isOnline,
    bool? canOrder,
    String? statusLabel,
    String? offlineNotice,
    bool? isDeliverable,
  }) {
    return RestaurantOutletModel(
      id: id ?? this.id,
      storeCode: storeCode ?? this.storeCode,
      name: name ?? this.name,
      address: address ?? this.address,
      distanceKm: distanceKm ?? this.distanceKm,
      rating: rating ?? this.rating,
      openTimings: openTimings ?? this.openTimings,
      phone: phone ?? this.phone,
      dineInAvailable: dineInAvailable ?? this.dineInAvailable,
      takeawayAvailable: takeawayAvailable ?? this.takeawayAvailable,
      hasMithaiCounter: hasMithaiCounter ?? this.hasMithaiCounter,
      hasChaatBazaar: hasChaatBazaar ?? this.hasChaatBazaar,
      isPureVeg: isPureVeg ?? this.isPureVeg,
      bannerImageUrl: bannerImageUrl ?? this.bannerImageUrl,
      isOnline: isOnline ?? this.isOnline,
      canOrder: canOrder ?? this.canOrder,
      statusLabel: statusLabel ?? this.statusLabel,
      offlineNotice: offlineNotice ?? this.offlineNotice,
      isDeliverable: isDeliverable ?? this.isDeliverable,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'store_id': id,
      'name': name,
      'address': address,
      'distance_km': distanceKm,
      'rating': rating,
      'timings': openTimings,
      'phone': phone,
      'is_online': isOnline,
      'can_order': canOrder,
      'status_label': statusLabel,
      'offline_notice': offlineNotice,
      'is_deliverable': isDeliverable,
      'features': {
        'is_pure_veg': isPureVeg,
        'has_dine_in': dineInAvailable,
        'has_takeaway': takeawayAvailable,
        'has_mithai_counter': hasMithaiCounter,
        'has_chaat_bazaar': hasChaatBazaar,
      },
      'banner_image_url': bannerImageUrl,
    };
  }

  @override
  List<Object?> get props => [
        id,
        storeCode,
        name,
        address,
        distanceKm,
        rating,
        openTimings,
        phone,
        dineInAvailable,
        takeawayAvailable,
        hasMithaiCounter,
        hasChaatBazaar,
        isPureVeg,
        bannerImageUrl,
        isOnline,
        canOrder,
        statusLabel,
        offlineNotice,
        isDeliverable,
      ];
}
