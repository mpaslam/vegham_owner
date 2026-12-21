import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';

/// Supported shop categories for owner registration.
const List<String> kShopCategories = [
  'Grocery',
  'Vegetables & Fruits',
  'Dairy & Bakery',
  'Meat & Fish',
  'Organic Store',
  'General Store',
];

/// Simple, clean single-page form widget for registering a new shop.
class ShopRegistrationForm extends StatefulWidget {
  const ShopRegistrationForm({
    super.key,
    required this.isSubmitting,
    required this.onSubmit,
    this.initialOwnerName = '',
    this.errorMessage,
  });

  final bool isSubmitting;
  final String initialOwnerName;
  final String? errorMessage;
  final void Function({
    required String shopName,
    required String ownerName,
    required String phone,
    required String category,
    required String address,
    required String deliveryZone,
  })
  onSubmit;

  @override
  State<ShopRegistrationForm> createState() => _ShopRegistrationFormState();
}

class _ShopRegistrationFormState extends State<ShopRegistrationForm> {
  final _formKey = GlobalKey<FormState>();
  final _shopNameController = TextEditingController();
  late final TextEditingController _ownerNameController;
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _deliveryZoneController = TextEditingController();
  String? _selectedCategory;
  bool _hasAttemptedSubmit = false;

  @override
  void initState() {
    super.initState();
    _ownerNameController = TextEditingController(text: widget.initialOwnerName);
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _ownerNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _deliveryZoneController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (!_hasAttemptedSubmit) {
      setState(() => _hasAttemptedSubmit = true);
    }
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();
    widget.onSubmit(
      shopName: _shopNameController.text.trim(),
      ownerName: _ownerNameController.text.trim(),
      phone: _phoneController.text.trim(),
      category: _selectedCategory!,
      address: _addressController.text.trim(),
      deliveryZone: _deliveryZoneController.text.trim(),
    );
  }

  String? _validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Phone number is required';
    }
    final digitsOnly = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length < 10 || digitsOnly.length > 15) {
      return 'Enter a valid 10 to 15 digit phone number';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Form(
      key: _formKey,
      autovalidateMode: _hasAttemptedSubmit
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: widget.errorMessage == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(
                      bottom: AppConstants.paddingMd,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(AppConstants.paddingMd),
                      decoration: BoxDecoration(
                        color: AppColors.errorSoft,
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusMd,
                        ),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.error,
                            size: 20,
                          ),
                          const SizedBox(width: AppConstants.paddingSm),
                          Expanded(
                            child: Text(
                              widget.errorMessage!,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.error,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),

          // ── Shop Name ──
          const _FieldIconLabel(
            icon: Icons.storefront_outlined,
            label: 'Shop Name',
          ),
          const SizedBox(height: AppConstants.paddingSm),
          TextFormField(
            controller: _shopNameController,
            enabled: !widget.isSubmitting,
            textInputAction: TextInputAction.next,
            decoration: _cleanInputDecoration(hintText: 'e.g. Fresh Mart'),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Shop name is required';
              }
              return null;
            },
          ),
          const SizedBox(height: AppConstants.paddingMd + 2),

          // ── Shop Category ──
          const _FieldIconLabel(
            icon: Icons.grid_view_rounded,
            label: 'Shop Category',
          ),
          const SizedBox(height: AppConstants.paddingSm),
          DropdownButtonFormField<String>(
            initialValue: _selectedCategory,
            isExpanded: true,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.textPrimary,
            ),
            decoration: _cleanInputDecoration(hintText: 'Select shop category'),
            items: kShopCategories
                .map(
                  (cat) =>
                      DropdownMenuItem<String>(value: cat, child: Text(cat)),
                )
                .toList(),
            onChanged: widget.isSubmitting
                ? null
                : (value) {
                    setState(() {
                      _selectedCategory = value;
                    });
                  },
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please select a shop category';
              }
              return null;
            },
          ),
          const SizedBox(height: AppConstants.paddingMd + 2),

          // ── Owner Name ──
          const _FieldIconLabel(
            icon: Icons.person_outline_rounded,
            label: 'Owner Name',
          ),
          const SizedBox(height: AppConstants.paddingSm),
          TextFormField(
            controller: _ownerNameController,
            enabled: !widget.isSubmitting,
            textInputAction: TextInputAction.next,
            decoration: _cleanInputDecoration(
              hintText: 'Enter owner full name',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Owner name is required';
              }
              return null;
            },
          ),
          const SizedBox(height: AppConstants.paddingMd + 2),

          // ── Phone Number ──
          const _FieldIconLabel(
            icon: Icons.phone_outlined,
            label: 'Phone Number',
          ),
          const SizedBox(height: AppConstants.paddingSm),
          TextFormField(
            controller: _phoneController,
            enabled: !widget.isSubmitting,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: _cleanInputDecoration(hintText: 'e.g. 9876543210'),
            validator: _validatePhone,
          ),
          const SizedBox(height: AppConstants.paddingMd + 2),

          // ── Delivery Zone ──
          const _FieldIconLabel(
            icon: Icons.local_shipping_outlined,
            label: 'Delivery Zone',
          ),
          const SizedBox(height: AppConstants.paddingSm),
          TextFormField(
            controller: _deliveryZoneController,
            enabled: !widget.isSubmitting,
            textInputAction: TextInputAction.next,
            decoration: _cleanInputDecoration(hintText: 'e.g. Vaikom'),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Delivery zone is required';
              }
              return null;
            },
          ),
          const SizedBox(height: AppConstants.paddingMd + 2),

          // ── Full Address ──
          const _FieldIconLabel(
            icon: Icons.location_on_outlined,
            label: 'Full Address',
          ),
          const SizedBox(height: AppConstants.paddingSm),
          TextFormField(
            controller: _addressController,
            enabled: !widget.isSubmitting,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            decoration: _cleanInputDecoration(
              hintText: 'Street, locality, city, state',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Full address is required';
              }
              return null;
            },
          ),
          const SizedBox(height: AppConstants.paddingLg),

          AppButton(
            label: 'Register Shop',
            icon: Icons.check_circle_outline_rounded,
            isLoading: widget.isSubmitting,
            onPressed: widget.isSubmitting ? null : _handleSubmit,
          ),
        ],
      ),
    );
  }

  InputDecoration _cleanInputDecoration({required String hintText}) {
    return InputDecoration(
      hintText: hintText,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMd,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }
}

class _FieldIconLabel extends StatelessWidget {
  const _FieldIconLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: AppConstants.paddingSm),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
