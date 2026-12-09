import 'package:equatable/equatable.dart';
import '../../../domain/models/order.dart';
import '../../../domain/models/order_api_models.dart';
import '../../../domain/models/order_receipt.dart';
import '../../../domain/models/order_tracking_details.dart';

enum OrderActionStatus { initial, placing, placed, error }

class OrderState extends Equatable {
  final OrderActionStatus actionStatus;
  final List<OrderModel> orders;
  final OrderModel? activeOrder;
  final OrderPlacementResult? lastPlacementResult;
  final OrderTrackingDetails? liveTracking;
  final OrderReceiptModel? currentReceipt;
  final bool isTrackingLoading;
  final bool isReceiptLoading;
  final String? errorMessage;

  const OrderState({
    this.actionStatus = OrderActionStatus.initial,
    this.orders = const [],
    this.activeOrder,
    this.lastPlacementResult,
    this.liveTracking,
    this.currentReceipt,
    this.isTrackingLoading = false,
    this.isReceiptLoading = false,
    this.errorMessage,
  });

  OrderState copyWith({
    OrderActionStatus? actionStatus,
    List<OrderModel>? orders,
    OrderModel? activeOrder,
    OrderPlacementResult? lastPlacementResult,
    OrderTrackingDetails? liveTracking,
    OrderReceiptModel? currentReceipt,
    bool? isTrackingLoading,
    bool? isReceiptLoading,
    String? errorMessage,
  }) {
    return OrderState(
      actionStatus: actionStatus ?? this.actionStatus,
      orders: orders ?? this.orders,
      activeOrder: activeOrder ?? this.activeOrder,
      lastPlacementResult: lastPlacementResult ?? this.lastPlacementResult,
      liveTracking: liveTracking ?? this.liveTracking,
      currentReceipt: currentReceipt ?? this.currentReceipt,
      isTrackingLoading: isTrackingLoading ?? this.isTrackingLoading,
      isReceiptLoading: isReceiptLoading ?? this.isReceiptLoading,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        actionStatus,
        orders,
        activeOrder,
        lastPlacementResult,
        liveTracking,
        currentReceipt,
        isTrackingLoading,
        isReceiptLoading,
        errorMessage,
      ];
}
