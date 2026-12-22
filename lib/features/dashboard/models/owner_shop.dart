import 'package:equatable/equatable.dart';

import '../../shop/models/business_hours_model.dart';

/// Represents the authenticated owner's shop from `/api/shops/my-shop`.
class OwnerShop extends Equatable {
  const OwnerShop({
    required this.id,
    required this.shopName,
    required this.ownerName,
    required this.phone,
    required this.email,
    required this.category,
    required this.address,
    required this.deliveryZone,
    required this.shopImage,
    this.businessHours,
    required this.status,
    required this.isActive,
    required this.rejectionReason,
  });

  final String id;
  final String shopName;
  final String ownerName;
  final String phone;
  final String email;
  final String category;
  final String address;
  final String deliveryZone;
  final String shopImage;
  final BusinessHoursModel? businessHours;
  final String status;
  final bool isActive;
  final String rejectionReason;

  bool get isPending => status.toLowerCase() == 'pending';
  bool get isApproved => status.toLowerCase() == 'approved';
  bool get isRejected => status.toLowerCase() == 'rejected';
  bool get canManageProducts => isApproved && isActive;

  factory OwnerShop.fromJson(Map<String, dynamic> json) {
    return OwnerShop(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      shopName: (json['shopName'] ?? '').toString(),
      ownerName: (json['ownerName'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      deliveryZone: (json['deliveryZone'] ?? '').toString(),
      shopImage: (json['shopImage'] ?? '').toString(),
      businessHours: json['businessHours'] is Map<String, dynamic>
          ? BusinessHoursModel.fromJson(
              json['businessHours'] as Map<String, dynamic>,
            )
          : null,
      status: (json['status'] ?? 'pending').toString().toLowerCase(),
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      rejectionReason: (json['rejectionReason'] ?? '').toString(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    shopName,
    ownerName,
    phone,
    email,
    category,
    address,
    deliveryZone,
    shopImage,
    businessHours,
    status,
    isActive,
    rejectionReason,
  ];
}
