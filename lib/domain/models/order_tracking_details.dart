import 'package:equatable/equatable.dart';

class OrderStageItem extends Equatable {
  final String stage;
  final String? title;
  final String status; // completed, in_progress, pending
  final String? time;
  final String? station;

  const OrderStageItem({
    required this.stage,
    this.title,
    required this.status,
    this.time,
    this.station,
  });

  bool get isCompleted => status == 'completed';
  bool get isInProgress => status == 'in_progress';
  bool get isPending => status == 'pending';

  String get displayTitle {
    if (title != null && title!.isNotEmpty) {
      return title!;
    }
    switch (stage.toUpperCase()) {
      case 'ORDER_CONFIRMED':
      case 'ORDER_PLACED':
        return 'Order Placed & Confirmed';
      case 'ACCEPTED_BY_STORE':
        return 'Accepted by Store';
      case 'PREPARING_IN_KITCHEN':
      case 'KITCHEN_PREPARING':
      case 'PREPARING':
        return 'Chef Preparing Fresh in Desi Ghee';
      case 'PACKING_AT_SWEET_COUNTER':
      case 'FOOD_READY':
        return 'Packed in Premium Haldiram Box';
      case 'READY_FOR_PICKUP':
      case 'OUT_FOR_DELIVERY':
        return 'Out for Safe Contactless Delivery';
      case 'DISPATCHED':
      case 'DELIVERED':
      case 'COMPLETED':
        return 'Delivered with Happiness';
      default:
        return stage.replaceAll('_', ' ');
    }
  }

  factory OrderStageItem.fromJson(Map<String, dynamic> json) {
    final bool? completed = json['completed'] as bool?;
    final String timeStr = (json['timestamp'] ?? json['time'])?.toString() ?? '';
    final String rawStatus = json['status']?.toString().toLowerCase() ?? '';
    final String lowerTime = timeStr.toLowerCase();

    String status = 'pending';
    if (completed == true || rawStatus == 'completed') {
      status = 'completed';
    } else if (completed == false) {
      if (rawStatus == 'in_progress') {
        status = 'in_progress';
      } else {
        status = 'pending';
      }
    } else {
      if (lowerTime == 'done' || lowerTime == 'completed') {
        status = 'completed';
      } else if (lowerTime == 'in progress' ||
          lowerTime == 'on route' ||
          rawStatus == 'in_progress') {
        status = 'in_progress';
      } else {
        status = rawStatus.isNotEmpty ? rawStatus : 'pending';
      }
    }

    return OrderStageItem(
      stage: json['stage']?.toString() ?? '',
      title: (json['label'] ?? json['title'])?.toString(),
      status: status,
      time: timeStr.isNotEmpty ? timeStr : null,
      station: json['station']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'stage': stage,
      if (title != null) 'title': title,
      'status': status,
      if (time != null) 'time': time,
      if (station != null) 'station': station,
    };
  }

  @override
  List<Object?> get props => [stage, title, status, time, station];
}

class OrderTrackingDetails extends Equatable {
  final String orderNumber;
  final String tokenNumber;
  final String? storeName;
  final String currentStage;
  final int? currentStageIndex;
  final int progressPercentage;
  final List<OrderStageItem> stages;
  final String estimatedPickupTime;

  const OrderTrackingDetails({
    required this.orderNumber,
    required this.tokenNumber,
    this.storeName,
    required this.currentStage,
    this.currentStageIndex,
    required this.progressPercentage,
    required this.stages,
    required this.estimatedPickupTime,
  });

  bool get isCancelled =>
      currentStage.toUpperCase() == 'CANCELLED';

  bool get isDelivered =>
      !isCancelled &&
      (currentStage.toUpperCase() == 'COMPLETED' ||
          currentStage.toUpperCase() == 'DELIVERED' ||
          progressPercentage >= 100);

  factory OrderTrackingDetails.fromJson(Map<String, dynamic> json) {
    final rawStages = json['timeline_stages'] ?? json['stages'];
    final List<OrderStageItem> parsedStages = (rawStages as List<dynamic>?)
            ?.map((item) => OrderStageItem.fromJson(item as Map<String, dynamic>))
            .toList() ??
        const [];

    final String curr = json['current_status']?.toString() ??
        json['current_stage']?.toString() ??
        'ORDER_CONFIRMED';
    final bool isCancelled = curr.toUpperCase() == 'CANCELLED';

    int progress = (json['progress_percentage'] as num?)?.toInt() ?? 0;
    if (parsedStages.isNotEmpty) {
      final completedCount = parsedStages.where((s) => s.isCompleted).length;
      progress = ((completedCount / parsedStages.length) * 100).round();
    }
    if (isCancelled) {
      progress = 0;
    } else if (curr.toUpperCase() == 'COMPLETED' || curr.toUpperCase() == 'DELIVERED') {
      progress = 100;
    }

    final bool isFinished = !isCancelled &&
        (curr.toUpperCase() == 'COMPLETED' ||
            curr.toUpperCase() == 'DELIVERED' ||
            progress == 100);

    return OrderTrackingDetails(
      orderNumber: json['order_number']?.toString() ?? json['order_id']?.toString() ?? '',
      tokenNumber: json['token_number']?.toString() ?? 'T-01',
      storeName: json['store_name']?.toString(),
      currentStage: curr,
      currentStageIndex: (json['current_stage_index'] as num?)?.toInt(),
      progressPercentage: progress,
      stages: parsedStages,
      estimatedPickupTime: isCancelled
          ? 'Cancelled'
          : (isFinished
              ? 'Delivered'
              : (json['estimated_ready_time']?.toString() ??
                  json['estimated_arrival']?.toString() ??
                  json['estimated_pickup_time']?.toString() ??
                  '20 mins')),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'order_number': orderNumber,
      'token_number': tokenNumber,
      if (storeName != null) 'store_name': storeName,
      'current_stage': currentStage,
      if (currentStageIndex != null) 'current_stage_index': currentStageIndex,
      'progress_percentage': progressPercentage,
      'stages': stages.map((s) => s.toJson()).toList(),
      'estimated_pickup_time': estimatedPickupTime,
    };
  }

  @override
  List<Object?> get props => [
        orderNumber,
        tokenNumber,
        storeName,
        currentStage,
        currentStageIndex,
        progressPercentage,
        stages,
        estimatedPickupTime,
      ];
}
