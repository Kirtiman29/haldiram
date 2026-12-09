import 'package:equatable/equatable.dart';

class SavedAddressModel extends Equatable {
  final String? id;
  final String label;
  final String addressLine1;
  final String landmark;
  final String city;
  final String postalCode;
  final double? latitude;
  final double? longitude;
  final bool isDefault;

  const SavedAddressModel({
    this.id,
    required this.label,
    required this.addressLine1,
    this.landmark = '',
    this.city = '',
    this.postalCode = '',
    this.latitude,
    this.longitude,
    this.isDefault = false,
  });

  String get formattedAddress {
    final parts = <String>[
      addressLine1,
      if (landmark.isNotEmpty) landmark,
      if (city.isNotEmpty) city,
      if (postalCode.isNotEmpty) postalCode,
    ];
    return '${parts.join(', ')} ($label)';
  }

  factory SavedAddressModel.fromJson(Map<String, dynamic> json) {
    return SavedAddressModel(
      id: json['id']?.toString(),
      label: (json['label'] ?? json['address_label'])?.toString() ?? 'Home',
      addressLine1: (json['address_line1'] ?? json['full_address'])?.toString() ?? '',
      landmark: json['landmark']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      postalCode: (json['postal_code'] ?? json['pincode'])?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      isDefault: json['is_default'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'label': label,
      'address_line1': addressLine1,
      'landmark': landmark,
      'city': city,
      'postal_code': postalCode,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'is_default': isDefault,
    };
  }

  @override
  List<Object?> get props => [
        id,
        label,
        addressLine1,
        landmark,
        city,
        postalCode,
        latitude,
        longitude,
        isDefault,
      ];
}

class UserProfileModel extends Equatable {
  final String customerId;
  final String name;
  final String phone;
  final String email;
  final String deliveryAddress;
  final String city;
  final bool isLoggedIn;

  const UserProfileModel({
    required this.customerId,
    required this.name,
    required this.phone,
    required this.email,
    required this.deliveryAddress,
    required this.city,
    this.isLoggedIn = false,
  });

  static const defaultGuest = UserProfileModel(
    customerId: 'CUST-77491',
    name: 'Kirtiman Sharma',
    phone: '+91-9876543210',
    email: 'kirtiman@haldiram.com',
    deliveryAddress: 'Flat 402, Royal Palms, Connaught Place, New Delhi',
    city: 'Delhi NCR',
    isLoggedIn: false,
  );

  UserProfileModel copyWith({
    String? customerId,
    String? name,
    String? phone,
    String? email,
    String? deliveryAddress,
    String? city,
    bool? isLoggedIn,
  }) {
    return UserProfileModel(
      customerId: customerId ?? this.customerId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      city: city ?? this.city,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'customer_id': customerId,
      'name': name,
      'phone': phone,
      'email': email,
      'delivery_address': deliveryAddress,
      'city': city,
      'is_logged_in': isLoggedIn,
    };
  }

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      customerId: json['customer_id']?.toString() ?? 'CUST-77491',
      name: json['name']?.toString() ?? 'Kirtiman Sharma',
      phone: json['phone']?.toString() ?? '+91-9876543210',
      email: json['email']?.toString() ?? 'kirtiman@haldiram.com',
      deliveryAddress: json['delivery_address']?.toString() ?? 'Flat 402, Royal Palms, Connaught Place, New Delhi',
      city: json['city']?.toString() ?? 'Delhi NCR',
      isLoggedIn: json['is_logged_in'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [
        customerId,
        name,
        phone,
        email,
        deliveryAddress,
        city,
        isLoggedIn,
      ];
}
