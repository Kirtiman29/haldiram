import 'package:equatable/equatable.dart';
import 'cart_item.dart';
import 'product.dart';

enum OrderStatus {
  placed,
  preparing,
  outForDelivery,
  delivered,
  cancelled,
}

class OrderModel extends Equatable {
  final String orderId;
  final String orderNumber;
  final String tokenNumber;
  final List<CartItemModel> items;
  final double itemTotal;
  final double deliveryFee;
  final double discount;
  final double taxes;
  final double grandTotal;
  final String deliveryAddress;
  final OrderStatus status;
  final DateTime orderTime;
  final int estimatedDeliveryMinutes;
  final String deliveryPartnerName;
  final String deliveryPartnerPhone;

  const OrderModel({
    required this.orderId,
    this.orderNumber = '',
    this.tokenNumber = 'T-42',
    required this.items,
    required this.itemTotal,
    required this.deliveryFee,
    required this.discount,
    required this.taxes,
    required this.grandTotal,
    required this.deliveryAddress,
    required this.status,
    required this.orderTime,
    required this.estimatedDeliveryMinutes,
    required this.deliveryPartnerName,
    required this.deliveryPartnerPhone,
  });

  String get effectiveOrderNumber => orderNumber.isNotEmpty ? orderNumber : orderId;

  OrderModel copyWith({
    String? orderId,
    String? orderNumber,
    String? tokenNumber,
    List<CartItemModel>? items,
    double? itemTotal,
    double? deliveryFee,
    double? discount,
    double? taxes,
    double? grandTotal,
    String? deliveryAddress,
    OrderStatus? status,
    DateTime? orderTime,
    int? estimatedDeliveryMinutes,
    String? deliveryPartnerName,
    String? deliveryPartnerPhone,
  }) {
    return OrderModel(
      orderId: orderId ?? this.orderId,
      orderNumber: orderNumber ?? this.orderNumber,
      tokenNumber: tokenNumber ?? this.tokenNumber,
      items: items ?? this.items,
      itemTotal: itemTotal ?? this.itemTotal,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      discount: discount ?? this.discount,
      taxes: taxes ?? this.taxes,
      grandTotal: grandTotal ?? this.grandTotal,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      status: status ?? this.status,
      orderTime: orderTime ?? this.orderTime,
      estimatedDeliveryMinutes: estimatedDeliveryMinutes ?? this.estimatedDeliveryMinutes,
      deliveryPartnerName: deliveryPartnerName ?? this.deliveryPartnerName,
      deliveryPartnerPhone: deliveryPartnerPhone ?? this.deliveryPartnerPhone,
    );
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final statusIndex = (json['status_index'] as num?)?.toInt();
    final statusStr = json['status']?.toString();
    OrderStatus status = OrderStatus.placed;
    if (statusIndex != null && statusIndex >= 0 && statusIndex < OrderStatus.values.length) {
      status = OrderStatus.values[statusIndex];
    } else if (statusStr != null) {
      status = OrderStatus.values.firstWhere(
        (e) => e.name.toLowerCase() == statusStr.toLowerCase(),
        orElse: () => OrderStatus.placed,
      );
    }

    final rawItems = json['items'] as List<dynamic>? ?? [];
    final items = rawItems
        .map((i) => CartItemModel.fromJson(i as Map<String, dynamic>))
        .toList();

    return OrderModel(
      orderId: json['order_id']?.toString() ?? '',
      orderNumber: json['order_number']?.toString() ?? '',
      tokenNumber: json['token_number']?.toString() ?? 'T-42',
      items: items,
      itemTotal: (json['item_total'] as num?)?.toDouble() ?? 0.0,
      deliveryFee: (json['delivery_fee'] as num?)?.toDouble() ?? 0.0,
      discount: (json['discount'] as num?)?.toDouble() ?? 0.0,
      taxes: (json['taxes'] as num?)?.toDouble() ?? 0.0,
      grandTotal: (json['grand_total'] as num?)?.toDouble() ?? 0.0,
      deliveryAddress: json['delivery_address']?.toString() ?? 'Haldiram Delivery',
      status: status,
      orderTime: DateTime.tryParse(json['order_time']?.toString() ?? '') ?? DateTime.now(),
      estimatedDeliveryMinutes: (json['estimated_delivery_minutes'] as num?)?.toInt() ?? 20,
      deliveryPartnerName: json['delivery_partner_name']?.toString() ?? 'Haldiram Rider',
      deliveryPartnerPhone: json['delivery_partner_phone']?.toString() ?? '+91-9876543210',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'order_id': orderId,
      'order_number': orderNumber,
      'token_number': tokenNumber,
      'items': items.map((i) => i.toJson()).toList(),
      'item_total': itemTotal,
      'delivery_fee': deliveryFee,
      'discount': discount,
      'taxes': taxes,
      'grand_total': grandTotal,
      'delivery_address': deliveryAddress,
      'status': status.name,
      'status_index': status.index,
      'order_time': orderTime.toIso8601String(),
      'estimated_delivery_minutes': estimatedDeliveryMinutes,
      'delivery_partner_name': deliveryPartnerName,
      'delivery_partner_phone': deliveryPartnerPhone,
    };
  }

  factory OrderModel.fromHistoryJson(Map<String, dynamic> json) {
    final statusStr = json['status']?.toString().toLowerCase() ?? 'placed';
    OrderStatus status = OrderStatus.placed;
    if (statusStr.contains('cancel')) {
      status = OrderStatus.cancelled;
    } else if (statusStr.contains('prep') || statusStr.contains('kitchen') || statusStr.contains('ready')) {
      status = OrderStatus.preparing;
    } else if (statusStr.contains('deliver') || statusStr.contains('complete')) {
      status = OrderStatus.delivered;
    } else if (statusStr.contains('dispatch') || statusStr.contains('out')) {
      status = OrderStatus.outForDelivery;
    }

    final rawItems = json['items'] as List<dynamic>? ?? [];
    final List<CartItemModel> parsedItems = [];
    for (final i in rawItems) {
      if (i is Map<String, dynamic>) {
        final pId = i['product_id']?.toString() ?? i['id']?.toString() ?? 'HLD-ITEM';
        final pName = i['name']?.toString() ?? i['item_name']?.toString() ?? 'Haldiram Delicacy';
        final qty = (i['quantity'] as num?)?.toInt() ?? (i['qty'] as num?)?.toInt() ?? 1;
        final price = (i['unit_price'] as num?)?.toDouble() ??
            (i['price'] as num?)?.toDouble() ??
            (i['rate'] as num?)?.toDouble() ??
            200.0;

        final opt = WeightOption(label: 'Standard', price: price, originalPrice: price);
        final prod = ProductModel.fromJson({
          'id': pId,
          'product_id': pId,
          'name': pName,
          'unit_price': price,
        });

        parsedItems.add(
          CartItemModel(
            product: prod,
            quantity: qty,
            weightOption: opt,
          ),
        );
      }
    }

    final grandTotal = (json['grand_total'] as num?)?.toDouble() ?? 0.0;
    final itemTotal = (json['subtotal'] as num?)?.toDouble() ??
        (json['item_total'] as num?)?.toDouble() ??
        grandTotal;

    return OrderModel(
      orderId: json['order_id']?.toString() ?? '',
      orderNumber: json['order_number']?.toString() ?? '',
      tokenNumber: json['token_number']?.toString() ?? 'T-42',
      items: parsedItems,
      itemTotal: itemTotal,
      deliveryFee: (json['delivery_charge'] as num?)?.toDouble() ?? 0.0,
      discount: (json['discount'] as num?)?.toDouble() ?? 0.0,
      taxes: (json['gst_total'] as num?)?.toDouble() ?? 0.0,
      grandTotal: grandTotal,
      deliveryAddress: json['delivery_address']?.toString() ??
          json['store_name']?.toString() ??
          'Haldiram Delivery',
      status: status,
      orderTime: _parseHistoryDate((json['created_at'] ?? json['date'] ?? json['order_time'])?.toString()),
      estimatedDeliveryMinutes: 20,
      deliveryPartnerName: 'Haldiram Rider',
      deliveryPartnerPhone: '+91-9876543210',
    );
  }

  static DateTime _parseHistoryDate(String? raw) {
    if (raw == null || raw.isEmpty) return DateTime.now();
    final iso = DateTime.tryParse(raw);
    if (iso != null) return iso;
    // Handle live backend format e.g. "30-Nov-2026, 12:15 PM"
    final m = RegExp(r'^(\d{1,2})-([A-Za-z]{3})-(\d{4}),?\s*(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false).firstMatch(raw.trim());
    if (m != null) {
      const months = {
        'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
        'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
      };
      final day = int.parse(m.group(1)!);
      final month = months[m.group(2)!.toLowerCase()] ?? 1;
      final year = int.parse(m.group(3)!);
      var hour = int.parse(m.group(4)!);
      final minute = int.parse(m.group(5)!);
      final ampm = m.group(6)!.toUpperCase();
      if (ampm == 'PM' && hour < 12) hour += 12;
      if (ampm == 'AM' && hour == 12) hour = 0;
      return DateTime(year, month, day, hour, minute);
    }
    return DateTime.now();
  }

  @override
  List<Object?> get props => [
        orderId,
        orderNumber,
        tokenNumber,
        items,
        itemTotal,
        deliveryFee,
        discount,
        taxes,
        grandTotal,
        deliveryAddress,
        status,
        orderTime,
        estimatedDeliveryMinutes,
      ];
}
