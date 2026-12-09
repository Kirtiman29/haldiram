import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/api_client.dart';
import '../../../domain/models/order.dart';
import '../../../domain/models/order_api_models.dart';
import '../../../domain/models/order_receipt.dart';
import '../../../domain/models/order_tracking_details.dart';
import '../../../domain/repositories/order_repository.dart';
import '../cart/cart_state.dart';
import 'order_state.dart';

class OrderCubit extends Cubit<OrderState> {
  final OrderRepository orderRepository;

  OrderCubit({required this.orderRepository}) : super(const OrderState()) {
    initFromStorage();
  }

  Future<void> initFromStorage() async {
    try {
      final list = await orderRepository.getOrders();
      final active = await orderRepository.getActiveOrder();
      _safeEmit(state.copyWith(
        orders: list,
        activeOrder: active,
      ));
    } catch (_) {}
  }

  void _safeEmit(OrderState newState) {
    if (!isClosed) {
      emit(newState);
    }
  }

  Future<void> loadOrders([String? phone]) async {
    try {
      final list = phone != null && phone.isNotEmpty
          ? await orderRepository.getRemoteOrderHistory(phone)
          : await orderRepository.getOrders();
      final active = await orderRepository.getActiveOrder();
      _safeEmit(state.copyWith(
        orders: list,
        activeOrder: active,
      ));
    } catch (_) {}
  }

  Future<OrderModel?> placeOrderFromCart(
    CartState cart, {
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? deliveryAddress,
    String? storeId,
    String paymentMethod = 'ONLINE',
    double riderTip = 0.0,
    double? deliveryLatitude,
    double? deliveryLongitude,
    String? authToken,
  }) async {
    if (cart.items.isEmpty) return null;

    _safeEmit(state.copyWith(actionStatus: OrderActionStatus.placing));
    try {
      final name = (customerName != null && customerName.isNotEmpty) ? customerName : 'Pooja Singhania';
      final phone = (customerPhone != null && customerPhone.isNotEmpty) ? customerPhone : '+91-9899123456';
      final email = (customerEmail != null && customerEmail.isNotEmpty) ? customerEmail : 'customer@haldirams.com';
      final address = (deliveryAddress != null && deliveryAddress.isNotEmpty) ? deliveryAddress : cart.deliveryAddress;
      final targetStore = (storeId != null && storeId.isNotEmpty) ? storeId : cart.storeCode;

      // 1. Call Backend Direct Order Placement API (Section 5.6)
      final directResult = await orderRepository.createDirectOrder(
        storeId: targetStore,
        customerName: name,
        customerPhone: phone,
        customerEmail: email,
        orderMode: cart.orderTypeApiValue,
        tableNumber: cart.tableNumber,
        pickupTimeSlot: cart.pickupTimeSlot,
        items: cart.items,
        subtotal: cart.subtotal,
        discount: cart.discountAmount,
        tax: cart.taxes,
        packing: cart.packingCharge,
        finalAmount: cart.grandTotal + riderTip,
        paymentMethod: paymentMethod,
        paymentGateway: 'Razorpay',
        couponCode: cart.appliedCoupon,
        loyaltyPointsRedeemed: cart.loyaltyCoinsRedeemed > 0 ? cart.loyaltyCoinsRedeemed : null,
        deliveryAddress: address,
        deliveryLatitude: deliveryLatitude,
        deliveryLongitude: deliveryLongitude,
        specialInstructions: cart.specialInstructions,
        riderTip: riderTip,
        authToken: authToken,
      );

      final newOrder = OrderModel(
        orderId: directResult.orderId.toString(),
        orderNumber: directResult.orderNumber,
        tokenNumber: directResult.tokenNumber,
        items: List.from(cart.items),
        itemTotal: cart.subtotal,
        deliveryFee: cart.deliveryFee,
        discount: cart.discountAmount,
        taxes: cart.taxes,
        grandTotal: directResult.grandTotal ?? (cart.grandTotal + riderTip),
        deliveryAddress: address,
        status: OrderStatus.placed,
        orderTime: DateTime.now(),
        estimatedDeliveryMinutes: cart.deliveryType == DeliveryType.pickup ? 15 : 30,
        deliveryPartnerName: 'Amit Sharma',
        deliveryPartnerPhone: '+91 98112 23344',
      );

      // Save order
      await orderRepository.placeOrder(newOrder);

      final updatedOrders = [newOrder, ...state.orders];
      _safeEmit(state.copyWith(
        orders: updatedOrders,
        activeOrder: newOrder,
        lastPlacementResult: directResult,
        actionStatus: OrderActionStatus.placed,
      ));

      // Trigger automatic live status polling
      loadLiveTracking(newOrder.orderId);

      return newOrder;
    } catch (e) {
      final msg = e is ApiException ? e.message : e.toString().replaceAll('Exception: ', '');
      _safeEmit(state.copyWith(
        actionStatus: OrderActionStatus.error,
        errorMessage: msg,
      ));
      return null;
    }
  }

  Future<PaymentVerificationResult?> verifyOrderPayment({
    required dynamic orderId,
    required String gateway,
    required String gatewayOrderId,
    required String gatewayPaymentId,
    required String gatewaySignature,
    double? amountPaid,
  }) async {
    try {
      final result = await orderRepository.verifyPayment(
        orderId: orderId,
        gateway: gateway,
        gatewayOrderId: gatewayOrderId,
        gatewayPaymentId: gatewayPaymentId,
        gatewaySignature: gatewaySignature,
        amountPaid: amountPaid,
      );
      loadLiveTracking(orderId);
      return result;
    } catch (e) {
      final msg = e is ApiException ? e.message : e.toString().replaceAll('Exception: ', '');
      _safeEmit(state.copyWith(errorMessage: msg));
      return null;
    }
  }

  Future<OrderTrackingDetails?> loadLiveTracking(dynamic orderId, {bool silent = false}) async {
    if (!silent) {
      _safeEmit(state.copyWith(isTrackingLoading: true));
    }
    try {
      final details = await orderRepository.trackOrder(orderId);
      final isDelivered = details.isDelivered;
      final isCancelled = details.isCancelled;

      OrderModel? updatedActiveOrder = state.activeOrder;
      if (updatedActiveOrder != null && updatedActiveOrder.orderId == orderId.toString()) {
        if (isDelivered) {
          updatedActiveOrder = updatedActiveOrder.copyWith(
            status: OrderStatus.delivered,
            estimatedDeliveryMinutes: 0,
          );
        } else if (isCancelled) {
          updatedActiveOrder = updatedActiveOrder.copyWith(
            status: OrderStatus.cancelled,
            estimatedDeliveryMinutes: 0,
          );
        }
      }

      List<OrderModel> updatedOrders = state.orders;
      if (isCancelled) {
        final idx = updatedOrders.indexWhere((o) => o.orderId == orderId.toString());
        if (idx != -1 && updatedOrders[idx].status != OrderStatus.cancelled) {
          updatedOrders = List<OrderModel>.from(updatedOrders);
          updatedOrders[idx] = updatedOrders[idx].copyWith(status: OrderStatus.cancelled);
        }
      }

      _safeEmit(state.copyWith(
        liveTracking: details,
        activeOrder: updatedActiveOrder,
        orders: updatedOrders,
        isTrackingLoading: false,
      ));
      return details;
    } catch (_) {
      if (!silent) {
        _safeEmit(state.copyWith(isTrackingLoading: false));
      }
      return null;
    }
  }

  Future<OrderReceiptModel?> loadReceipt(dynamic orderId) async {
    _safeEmit(state.copyWith(isReceiptLoading: true));
    try {
      final receipt = await orderRepository.getOrderReceipt(orderId);
      _safeEmit(state.copyWith(
        currentReceipt: receipt,
        isReceiptLoading: false,
      ));
      return receipt;
    } catch (_) {
      _safeEmit(state.copyWith(isReceiptLoading: false));
      return null;
    }
  }

  void updateOrderStatus(OrderStatus status) {
    if (state.activeOrder != null) {
      final updated = OrderModel(
        orderId: state.activeOrder!.orderId,
        orderNumber: state.activeOrder!.orderNumber,
        tokenNumber: state.activeOrder!.tokenNumber,
        items: state.activeOrder!.items,
        itemTotal: state.activeOrder!.itemTotal,
        deliveryFee: state.activeOrder!.deliveryFee,
        discount: state.activeOrder!.discount,
        taxes: state.activeOrder!.taxes,
        grandTotal: state.activeOrder!.grandTotal,
        deliveryAddress: state.activeOrder!.deliveryAddress,
        status: status,
        orderTime: state.activeOrder!.orderTime,
        estimatedDeliveryMinutes: status == OrderStatus.delivered ? 0 : 20,
        deliveryPartnerName: state.activeOrder!.deliveryPartnerName,
        deliveryPartnerPhone: state.activeOrder!.deliveryPartnerPhone,
      );
      _safeEmit(state.copyWith(activeOrder: updated));
    }
  }

  Future<bool> cancelActiveOrder(
    dynamic orderId, {
    required String phone,
    String reason = 'Customer requested cancellation via app',
  }) async {
    try {
      await orderRepository.cancelOrder(orderId, phone: phone, reason: reason);
      updateOrderStatus(OrderStatus.cancelled);
      // Refresh live tracking details
      loadLiveTracking(orderId);
      return true;
    } catch (e) {
      final msg = e is ApiException ? e.message : e.toString().replaceAll('Exception: ', '');
      _safeEmit(state.copyWith(errorMessage: msg));
      return false;
    }
  }
}
