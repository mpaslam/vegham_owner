import 'package:equatable/equatable.dart';

import '../../auth/models/auth_user.dart';
import '../../shop/models/shop_model.dart';

/// Combined owner account and shop information for the Profile screen.
class ProfileModel extends Equatable {
  const ProfileModel({required this.user, this.shop});

  final AuthUser user;
  final ShopModel? shop;

  String get ownerName {
    if (user.name.trim().isNotEmpty) {
      return user.name.trim();
    }
    if (shop != null && shop!.ownerName.trim().isNotEmpty) {
      return shop!.ownerName.trim();
    }
    return 'Shop Owner';
  }

  String get email {
    if (user.email.trim().isNotEmpty) {
      return user.email.trim();
    }
    return shop?.email.trim() ?? '';
  }

  String get phone => shop?.phone.trim() ?? '';

  String get shopName => shop?.shopName.trim() ?? '';

  String get shopCategory => shop?.category.trim() ?? '';

  String get shopApprovalStatus {
    if (shop == null) {
      return 'Not Registered';
    }
    switch (shop!.status.toLowerCase()) {
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      default:
        return 'Pending';
    }
  }

  String get accountStatus {
    if (!user.isOwner) {
      return 'Restricted';
    }
    return 'Active';
  }

  @override
  List<Object?> get props => [user, shop];
}
