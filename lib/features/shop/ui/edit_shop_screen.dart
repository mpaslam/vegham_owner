import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../dashboard/bloc/dashboard_bloc.dart';
import '../../profile/bloc/profile_bloc.dart';
import '../bloc/shop_bloc.dart';
import '../models/business_hours_model.dart';
import '../models/shop_model.dart';
import '../widgets/business_hours_editor.dart';
import '../widgets/shop_image_picker_card.dart';
import '../widgets/shop_registration_form.dart';

/// Screen allowing an authenticated owner to edit shop details, image, and business hours.
class EditShopScreen extends StatefulWidget {
  const EditShopScreen({super.key, this.shop});

  final ShopModel? shop;

  @override
  State<EditShopScreen> createState() => _EditShopScreenState();
}

class _EditShopScreenState extends State<EditShopScreen> {
  final _formKey = GlobalKey<FormState>();

  final _shopNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _deliveryZoneController = TextEditingController();

  String? _selectedCategory;
  String _shopImageUrl = '';
  String? _localImagePath;
  BusinessHoursModel _businessHours = BusinessHoursModel.defaults();
  bool _initialized = false;
  bool _hasAttemptedSubmit = false;
  String? _inlineError;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    final initialShop = widget.shop ?? _shopFromBloc(context.read<ShopBloc>().state);
    if (initialShop != null) {
      _populateFromShop(initialShop);
    } else {
      context.read<ShopBloc>().add(const ShopLoadRequested(forceRefresh: true));
    }
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _ownerNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _deliveryZoneController.dispose();
    super.dispose();
  }

  ShopModel? _shopFromBloc(ShopState state) {
    return switch (state) {
      ShopLoaded(:final shop) => shop,
      ShopRegistrationSuccess(:final shop) => shop,
      ShopUpdated(:final shop) => shop,
      ShopImageUploading(:final shop) => shop,
      ShopImageUploaded(:final shop) => shop,
      ShopUpdating(:final shop) => shop,
      ShopFailure(:final shop) => shop,
      _ => null,
    };
  }

  void _populateFromShop(ShopModel shop) {
    if (_initialized) return;
    _initialized = true;
    _shopNameController.text = shop.shopName;
    _ownerNameController.text = shop.ownerName;
    _phoneController.text = shop.phone;
    _emailController.text = shop.email;
    _addressController.text = shop.address;
    _deliveryZoneController.text = shop.deliveryZone;
    _selectedCategory = kShopCategories.contains(shop.category)
        ? shop.category
        : (shop.category.trim().isNotEmpty ? shop.category.trim() : null);
    _shopImageUrl = shop.shopImage;
    _businessHours = shop.businessHours ?? BusinessHoursModel.defaults();
  }

  void _onSavePressed(bool isUploadingImage) {
    if (!_hasAttemptedSubmit) {
      setState(() => _hasAttemptedSubmit = true);
    }

    final formValid = _formKey.currentState?.validate() ?? false;
    final hoursError = _businessHours.validateAll();
    if (!formValid || hoursError != null) {
      if (hoursError != null) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(hoursError),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
      return;
    }

    if (isUploadingImage) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Please wait for the shop image upload to finish.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    setState(() => _inlineError = null);
    FocusScope.of(context).unfocus();

    context.read<ShopBloc>().add(
      ShopDetailsUpdateRequested(
        shopName: _shopNameController.text.trim(),
        ownerName: _ownerNameController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        category: _selectedCategory!,
        address: _addressController.text.trim(),
        deliveryZone: _deliveryZoneController.text.trim(),
        shopImage: _shopImageUrl,
        businessHours: _businessHours,
      ),
    );
  }

  String? _validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Phone number is required';
    final digitsOnly = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length < 10 || digitsOnly.length > 15) {
      return 'Enter a valid 10 to 15 digit phone number';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (!_emailRegex.hasMatch(trimmed)) return 'Enter a valid email address';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Edit Shop Details'),
      ),
      body: SafeArea(
        child: BlocConsumer<ShopBloc, ShopState>(
          listener: (context, state) {
            if (state is ShopLoaded && state.shop != null && !_initialized) {
              setState(() => _populateFromShop(state.shop!));
            } else if (state is ShopImageUploaded) {
              setState(() {
                _shopImageUrl = state.imageUrl;
                _localImagePath = state.localFilePath;
                _inlineError = null;
              });
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('Shop image uploaded. Tap Save Changes to apply.'),
                    backgroundColor: AppColors.success,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
            } else if (state is ShopUpdated) {
              context.read<DashboardBloc>().add(
                const DashboardRefreshRequested(),
              );
              final authState = context.read<AuthBloc>().state;
              final user = authState is AuthAuthenticated ? authState.user : null;
              context.read<ProfileBloc>().add(
                ProfileRefreshRequested(user: user),
              );
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: AppColors.success,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              if (context.canPop()) {
                context.pop();
              }
            } else if (state is ShopFailure) {
              if (state.isUnauthorized) {
                context.read<AuthBloc>().add(const AuthLogoutRequested());
                return;
              }
              setState(() {
                _inlineError = state.message;
              });
            }
          },
          builder: (context, state) {
            if (!_initialized && (state is ShopInitial || state is ShopLoading)) {
              return const ShopDetailsShimmer();
            }

            if (!_initialized && state is ShopFailure) {
              return AppErrorWidget(
                title: 'Unable to load shop',
                message: state.message,
                onRetry: () => context.read<ShopBloc>().add(
                  const ShopLoadRequested(forceRefresh: true),
                ),
              );
            }

            final isSaving = state is ShopUpdating;
            final isUploadingImage = state is ShopImageUploading;
            final categories = [
              ...kShopCategories,
              if (_selectedCategory != null &&
                  !kShopCategories.contains(_selectedCategory))
                _selectedCategory!,
            ];

            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppConstants.paddingMd),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Form(
                    key: _formKey,
                    autovalidateMode: _hasAttemptedSubmit
                        ? AutovalidateMode.onUserInteraction
                        : AutovalidateMode.disabled,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_inlineError != null) ...[
                          Container(
                            padding: const EdgeInsets.all(AppConstants.paddingMd),
                            decoration: BoxDecoration(
                              color: AppColors.errorSoft,
                              borderRadius: BorderRadius.circular(
                                AppConstants.radiusMd,
                              ),
                              border: Border.all(
                                color: AppColors.error.withValues(alpha: 0.35),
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
                                    _inlineError!,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: AppColors.error,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppConstants.paddingMd),
                        ],
                        ShopImagePickerCard(
                          imageUrl: _shopImageUrl,
                          localImagePath: isUploadingImage
                              ? state.localFilePath
                              : _localImagePath,
                          isUploading: isUploadingImage,
                          enabled: !isSaving,
                          isOptional: false,
                          onImageSelected: (filePath) {
                            setState(() {
                              _localImagePath = filePath;
                              _inlineError = null;
                            });
                            context.read<ShopBloc>().add(
                              ShopImageSelected(filePath: filePath),
                            );
                          },
                          onImageRemoved: () {
                            setState(() {
                              _shopImageUrl = '';
                              _localImagePath = null;
                            });
                          },
                        ),
                        const SizedBox(height: AppConstants.paddingMd + 4),
                        const _FieldLabel(
                          icon: Icons.storefront_outlined,
                          label: 'Shop Name',
                        ),
                        const SizedBox(height: AppConstants.paddingSm),
                        TextFormField(
                          controller: _shopNameController,
                          enabled: !isSaving,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'Enter shop name',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Shop name is required'
                              : null,
                        ),
                        const SizedBox(height: AppConstants.paddingMd),
                        const _FieldLabel(
                          icon: Icons.grid_view_rounded,
                          label: 'Category',
                        ),
                        const SizedBox(height: AppConstants.paddingSm),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedCategory,
                          isExpanded: true,
                          dropdownColor: AppColors.surface,
                          decoration: const InputDecoration(
                            hintText: 'Select category',
                          ),
                          items: categories
                              .map(
                                (c) => DropdownMenuItem<String>(
                                  value: c,
                                  child: Text(c),
                                ),
                              )
                              .toList(),
                          onChanged: isSaving
                              ? null
                              : (v) => setState(() => _selectedCategory = v),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Please select a category'
                              : null,
                        ),
                        const SizedBox(height: AppConstants.paddingMd),
                        const _FieldLabel(
                          icon: Icons.person_outline_rounded,
                          label: 'Owner Name',
                        ),
                        const SizedBox(height: AppConstants.paddingSm),
                        TextFormField(
                          controller: _ownerNameController,
                          enabled: !isSaving,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'Enter owner name',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Owner name is required'
                              : null,
                        ),
                        const SizedBox(height: AppConstants.paddingMd),
                        const _FieldLabel(
                          icon: Icons.phone_outlined,
                          label: 'Phone',
                        ),
                        const SizedBox(height: AppConstants.paddingSm),
                        TextFormField(
                          controller: _phoneController,
                          enabled: !isSaving,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'Enter phone number',
                          ),
                          validator: _validatePhone,
                        ),
                        const SizedBox(height: AppConstants.paddingMd),
                        const _FieldLabel(
                          icon: Icons.email_outlined,
                          label: 'Email',
                        ),
                        const SizedBox(height: AppConstants.paddingSm),
                        TextFormField(
                          controller: _emailController,
                          enabled: !isSaving,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'Enter shop email',
                          ),
                          validator: _validateEmail,
                        ),
                        const SizedBox(height: AppConstants.paddingMd),
                        const _FieldLabel(
                          icon: Icons.local_shipping_outlined,
                          label: 'Delivery Zone',
                        ),
                        const SizedBox(height: AppConstants.paddingSm),
                        TextFormField(
                          controller: _deliveryZoneController,
                          enabled: !isSaving,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'Enter delivery zone',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Delivery zone is required'
                              : null,
                        ),
                        const SizedBox(height: AppConstants.paddingMd),
                        const _FieldLabel(
                          icon: Icons.location_on_outlined,
                          label: 'Address',
                        ),
                        const SizedBox(height: AppConstants.paddingSm),
                        TextFormField(
                          controller: _addressController,
                          enabled: !isSaving,
                          maxLines: 3,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            hintText: 'Enter full shop address',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Address is required'
                              : null,
                        ),
                        const SizedBox(height: AppConstants.paddingMd + 4),
                        BusinessHoursEditor(
                          businessHours: _businessHours,
                          enabled: !isSaving,
                          showValidationErrors: _hasAttemptedSubmit,
                          onChanged: (updated) {
                            setState(() => _businessHours = updated);
                          },
                        ),
                        const SizedBox(height: AppConstants.paddingLg),
                        AppButton(
                          label: 'Save Changes',
                          icon: Icons.check_circle_outline_rounded,
                          isLoading: isSaving,
                          onPressed: (isSaving || isUploadingImage)
                              ? null
                              : () => _onSavePressed(isUploadingImage),
                        ),
                        const SizedBox(height: AppConstants.paddingLg),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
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
