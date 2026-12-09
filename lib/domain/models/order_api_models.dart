import 'package:equatable/equatable.dart';

class PaymentRequest extends Equatable {
  final String gateway;
  final int amountPaise;
  final String currency;
  final String gatewayOrderId;
  final String? keyId;

  const PaymentRequest({
    required this.gateway,
    required this.amountPaise,
    required this.currency,
    required this.gatewayOrderId,
    this.keyId,
  });

  factory PaymentRequest.fromJson(Map<String, dynamic> json) {
    return PaymentRequest(
      gateway: json['gateway']?.toString() ?? 'RAZORPAY',
      amountPaise: (json['amount_paise'] as num?)?.toInt() ?? 0,
      currency: json['currency']?.toString() ?? 'INR',
      gatewayOrderId: json['gateway_order_id']?.toString() ?? '',
      keyId: json['key_id']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'gateway': gateway,
      'amount_paise': amountPaise,
      'currency': currency,
      'gateway_order_id': gatewayOrderId,
      if (keyId != null) 'key_id': keyId,
    };
  }

  @override
  List<Object?> get props => [gateway, amountPaise, currency, gatewayOrderId, keyId];
}

class OrderPlacementResult extends Equatable {
  final String status;
  final dynamic orderId;
  final String orderNumber;
  final String tokenNumber;
  final String estimatedReadyTime;
  final String paymentStatus;
  final double? grandTotal;
  final String? storeCode;
  final PaymentRequest? paymentRequest;

  const OrderPlacementResult({
    required this.status,
    required this.orderId,
    required this.orderNumber,
    required this.tokenNumber,
    required this.estimatedReadyTime,
    this.paymentStatus = 'PENDING',
    this.grandTotal,
    this.storeCode,
    this.paymentRequest,
  });

  factory OrderPlacementResult.fromJson(Map<String, dynamic> json) {
    final est = json['estimated_completion_minutes'] != null
        ? "${json['estimated_completion_minutes']} mins"
        : (json['estimated_ready_time']?.toString() ?? '15-20 mins');

    final rawPayment = json['payment_gateway_payload'] ?? json['payment_request'];

    return OrderPlacementResult(
      status: json['status']?.toString() ?? 'success',
      orderId: json['order_id'],
      orderNumber: json['order_number']?.toString() ?? '',
      tokenNumber: json['token_number']?.toString() ?? 'T-01',
      estimatedReadyTime: est,
      paymentStatus: json['payment_status']?.toString() ?? 'PENDING',
      grandTotal: (json['grand_total'] as num?)?.toDouble(),
      storeCode: json['store_code']?.toString(),
      paymentRequest: rawPayment is Map<String, dynamic>
          ? PaymentRequest.fromJson(rawPayment)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'order_id': orderId,
      'order_number': orderNumber,
      'token_number': tokenNumber,
      'estimated_ready_time': estimatedReadyTime,
      'payment_status': paymentStatus,
      if (grandTotal != null) 'grand_total': grandTotal,
      if (storeCode != null) 'store_code': storeCode,
      if (paymentRequest != null) 'payment_gateway_payload': paymentRequest!.toJson(),
    };
  }

  @override
  List<Object?> get props => [
        status,
        orderId,
        orderNumber,
        tokenNumber,
        estimatedReadyTime,
        paymentStatus,
        grandTotal,
        storeCode,
        paymentRequest,
      ];
}

class PaymentVerificationResult extends Equatable {
  final String status;
  final dynamic orderId;
  final String orderNumber;
  final String paymentStatus;
  final double? amountPaid;
  final String? kdsStage;
  final bool whatsappMemoDispatched;
  final bool receiptAvailable;

  const PaymentVerificationResult({
    required this.status,
    required this.orderId,
    this.orderNumber = '',
    required this.paymentStatus,
    this.amountPaid,
    this.kdsStage,
    this.whatsappMemoDispatched = false,
    this.receiptAvailable = true,
  });

  factory PaymentVerificationResult.fromJson(Map<String, dynamic> json) {
    final paymentStatus = json['payment_status']?.toString() ?? 'PAID';
    return PaymentVerificationResult(
      status: json['status']?.toString() ?? 'verified',
      orderId: json['order_id'],
      orderNumber: json['order_number']?.toString() ?? '',
      paymentStatus: paymentStatus,
      amountPaid: (json['amount_paid'] as num?)?.toDouble(),
      kdsStage: json['kds_stage']?.toString(),
      whatsappMemoDispatched: json['whatsapp_memo_dispatched'] == true,
      receiptAvailable: json['receipt_available'] == true || paymentStatus.toUpperCase() == 'PAID',
    );
  }

  @override
  List<Object?> get props => [
        status,
        orderId,
        orderNumber,
        paymentStatus,
        amountPaid,
        kdsStage,
        whatsappMemoDispatched,
        receiptAvailable,
      ];
}

class OrderCancelResult extends Equatable {
  final String status;
  final String orderId;
  final String orderNumber;
  final String message;
  final String refundStatus;

  const OrderCancelResult({
    required this.status,
    required this.orderId,
    required this.orderNumber,
    required this.message,
    required this.refundStatus,
  });

  factory OrderCancelResult.fromJson(Map<String, dynamic> json) {
    return OrderCancelResult(
      status: json['status']?.toString() ?? 'cancelled',
      orderId: json['order_id']?.toString() ?? '',
      orderNumber: json['order_number']?.toString() ?? '',
      message: json['message']?.toString() ?? 'Order cancelled successfully',
      refundStatus: json['refund_status']?.toString() ?? 'INITIATED',
    );
  }

  @override
  List<Object?> get props => [status, orderId, orderNumber, message, refundStatus];
}
