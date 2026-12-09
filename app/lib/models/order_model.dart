class OrderModel {
  final int id;
  final String orderNumber;
  final double totalAmount;
  final double subtotal;
  final double discount;
  final double deliveryFee;
  final double tax;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final String fulfillmentType;
  final String deliverySlot;
  final int? pickupStoreId;
  final String? pickupDate;
  final String? pickupSlot;
  final String? estimatedReadyAt;
  final String? pickupOtp;
  final String? trackingNumber;
  final String? courierName;
  final String? returnStatus;
  final String? cancelReason;
  final dynamic addressSnapshot;
  final List<dynamic> items;
  final String createdAt;

  OrderModel({
    required this.id,
    required this.orderNumber,
    required this.totalAmount,
    this.subtotal = 0.0,
    this.discount = 0.0,
    this.deliveryFee = 0.0,
    this.tax = 0.0,
    required this.status,
    this.paymentMethod = 'cod',
    this.paymentStatus = 'pending',
    this.fulfillmentType = 'delivery',
    this.deliverySlot = 'Today Evening',
    this.pickupStoreId,
    this.pickupDate,
    this.pickupSlot,
    this.estimatedReadyAt,
    this.pickupOtp,
    this.trackingNumber,
    this.courierName,
    this.returnStatus,
    this.cancelReason,
    this.addressSnapshot,
    required this.items,
    required this.createdAt,
  });

  String get formattedStatus {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return 'Order Confirmed';
      case 'preparing':
        return 'Kitchen Preparing';
      case 'ready_for_pickup':
        return 'Ready for Pickup';
      case 'picked_up':
        return 'Picked Up';
      case 'packed':
        return 'Order Packed';
      case 'shipped':
      case 'dispatched':
        return 'Out for Delivery';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Order Placed';
    }
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      orderNumber: json['order_number'] ?? json['orderNumber'] ?? '',
      totalAmount: (json['total'] as num?)?.toDouble() ??
          (json['total_amount'] as num?)?.toDouble() ??
          0.0,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      discount: (json['discount'] as num?)?.toDouble() ?? 0.0,
      deliveryFee: (json['delivery_fee'] as num?)?.toDouble() ??
          (json['deliveryFee'] as num?)?.toDouble() ??
          0.0,
      tax: (json['tax'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] ?? 'pending',
      paymentMethod: json['payment_method'] ?? json['paymentMethod'] ?? 'cod',
      paymentStatus: json['payment_status'] ?? json['paymentStatus'] ?? 'pending',
      fulfillmentType: json['fulfillment_type'] ?? json['fulfillmentType'] ?? 'delivery',
      deliverySlot: json['delivery_slot'] ?? json['deliverySlot'] ?? json['pickupSlot'] ?? 'Today Evening',
      pickupStoreId: (json['pickup_store_id'] as num?)?.toInt() ?? (json['pickupStoreId'] as num?)?.toInt(),
      pickupDate: json['pickup_date']?.toString() ?? json['pickupDate']?.toString(),
      pickupSlot: json['pickup_slot']?.toString() ?? json['pickupSlot']?.toString(),
      estimatedReadyAt: json['estimated_ready_at']?.toString() ?? json['estimatedReadyAt']?.toString(),
      pickupOtp: json['pickup_otp']?.toString() ?? json['pickupOtp']?.toString(),
      trackingNumber: json['tracking_number']?.toString() ?? json['trackingNumber']?.toString(),
      courierName: json['courier_name']?.toString() ?? json['courierName']?.toString(),
      returnStatus: json['return_status']?.toString() ?? json['returnStatus']?.toString(),
      cancelReason: json['cancel_reason']?.toString() ?? json['cancelReason']?.toString(),
      addressSnapshot: json['address_snapshot'] ?? json['addressSnapshot'],
      items: json['items'] as List<dynamic>? ?? [],
      createdAt: json['created_at'] ?? json['createdAt'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderNumber': orderNumber,
      'total': totalAmount,
      'subtotal': subtotal,
      'discount': discount,
      'deliveryFee': deliveryFee,
      'tax': tax,
      'status': status,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'fulfillmentType': fulfillmentType,
      'deliverySlot': deliverySlot,
      if (pickupStoreId != null) 'pickupStoreId': pickupStoreId,
      if (pickupDate != null) 'pickupDate': pickupDate,
      if (pickupSlot != null) 'pickupSlot': pickupSlot,
      if (estimatedReadyAt != null) 'estimatedReadyAt': estimatedReadyAt,
      if (pickupOtp != null) 'pickupOtp': pickupOtp,
      if (trackingNumber != null) 'trackingNumber': trackingNumber,
      if (courierName != null) 'courierName': courierName,
      if (returnStatus != null) 'returnStatus': returnStatus,
      if (cancelReason != null) 'cancelReason': cancelReason,
      'addressSnapshot': addressSnapshot,
      'items': items,
      'createdAt': createdAt,
    };
  }
}
