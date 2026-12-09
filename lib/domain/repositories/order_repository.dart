import '../models/cart_item.dart';
import '../models/cart_validation.dart';
import '../models/order.dart';
import '../models/order_api_models.dart';
import '../models/order_receipt.dart';
import '../models/order_tracking_details.dart';

abstract class OrderRepository {
  Future<List<OrderModel>> getOrders();
  Future<OrderModel> placeOrder(OrderModel order);
  Future<OrderModel?> getActiveOrder();

  // Haldiram Backend Customer Endpoints
  Future<CartValidationModel> validateCart({
    required String storeId,
    required List<CartItemModel> items,
    String? promoCode,
    int? redeemLoyaltyCoins,
    String? customerPhone,
    String orderType = 'DELIVERY',
  });

  Future<OrderPlacementResult> createDirectOrder({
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

  Future<OrderCancelResult> cancelOrder(dynamic orderId, {required String phone, required String reason});

  Future<List<OrderModel>> getRemoteOrderHistory(String phone);
}
