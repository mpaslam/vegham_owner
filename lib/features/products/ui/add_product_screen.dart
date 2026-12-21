import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../bloc/products_bloc.dart';
import '../models/product.dart';

/// Default product categories.
const List<String> kProductCategories = [
  'Vegetables',
  'Fruits',
  'Dairy',
  'Bakery',
  'Beverages',
  'Snacks',
  'Staples',
  'Meat & Fish',
  'Grocery',
  'Other',
];

/// Default product units.
const List<String> kProductUnits = [
  'kg',
  '1 kg',
  '500 g',
  '250 g',
  '1 L',
  '500 ml',
  'pack',
  'piece',
  'dozen',
];

/// Screen for creating a new product or editing an existing [Product].
class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key, this.product});

  final Product? product;

  bool get isEditing => product != null;

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();

  late final TextEditingController _nameController;
  late final TextEditingController _sellingPriceController;
  late final TextEditingController _offerPriceController;
  late final TextEditingController _quantityController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _imageUrlController;

  String? _selectedCategory;
  String? _selectedUnit;
  late bool _isAvailable;
  bool _hasAttemptedSubmit = false;
  bool _showUrlInput = false;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameController = TextEditingController(text: p?.name ?? '');
    _selectedCategory = (p != null && p.category.trim().isNotEmpty)
        ? p.category.trim()
        : null;
    _sellingPriceController = TextEditingController(
      text: p != null ? _formatNumber(p.sellingPrice) : '',
    );
    _offerPriceController = TextEditingController(
      text: p?.offerPrice != null ? _formatNumber(p!.offerPrice!) : '',
    );
    _selectedUnit = (p != null && p.unit.trim().isNotEmpty)
        ? p.unit.trim()
        : null;
    _quantityController = TextEditingController(
      text: p != null ? p.quantity.toString() : '',
    );
    _descriptionController = TextEditingController(text: p?.description ?? '');
    _imageUrlController = TextEditingController(text: p?.image ?? '');
    _isAvailable = p?.isAvailable ?? true;
    _showUrlInput = (p?.image ?? '').trim().isNotEmpty;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ProductsBloc>().add(const ProductImageRemoved());
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sellingPriceController.dispose();
    _offerPriceController.dispose();
    _quantityController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  String _formatNumber(double value) {
    if (value == value.truncateToDouble()) {
      return value.toInt().toString();
    }
    return value.toString();
  }

  Future<void> _pickImage() async {
    try {
      final file = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (file != null && mounted) {
        context.read<ProductsBloc>().add(
          ProductImageSelected(filePath: file.path),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to pick image from gallery.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _clearImage() {
    context.read<ProductsBloc>().add(const ProductImageRemoved());
    setState(() {
      _imageUrlController.clear();
    });
  }

  void _onSubmit(String? selectedImagePath) {
    if (!_hasAttemptedSubmit) {
      setState(() => _hasAttemptedSubmit = true);
    }
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    final sellingPrice = double.parse(_sellingPriceController.text.trim());
    final rawOffer = _offerPriceController.text.trim();
    final double? offerPrice = rawOffer.isEmpty ? null : double.parse(rawOffer);
    final quantity = int.tryParse(_quantityController.text.trim()) ?? 0;
    final trimmedUrl = _imageUrlController.text.trim();

    final bloc = context.read<ProductsBloc>();
    if (widget.isEditing) {
      bloc.add(
        ProductUpdateRequested(
          productId: widget.product!.id,
          name: _nameController.text.trim(),
          image: trimmedUrl,
          localImagePath: selectedImagePath,
          category: _selectedCategory!,
          sellingPrice: sellingPrice,
          offerPrice: offerPrice,
          unit: _selectedUnit!,
          quantity: quantity,
          description: _descriptionController.text.trim(),
          isAvailable: _isAvailable,
        ),
      );
    } else {
      bloc.add(
        ProductCreateRequested(
          name: _nameController.text.trim(),
          image: trimmedUrl,
          localImagePath: selectedImagePath,
          category: _selectedCategory!,
          sellingPrice: sellingPrice,
          offerPrice: offerPrice,
          unit: _selectedUnit!,
          quantity: quantity,
          description: _descriptionController.text.trim(),
          isAvailable: _isAvailable,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final categoryOptions = <String>[
      ...kProductCategories,
      if (_selectedCategory != null &&
          !kProductCategories.contains(_selectedCategory))
        _selectedCategory!,
    ];

    final unitOptions = <String>[
      ...kProductUnits,
      if (_selectedUnit != null && !kProductUnits.contains(_selectedUnit))
        _selectedUnit!,
    ];

    return BlocConsumer<ProductsBloc, ProductsState>(
      listener: (context, state) {
        if (state is ProductsActionSuccess) {
          context.pop();
        }
      },
      builder: (context, state) {
        final isUploadingImage =
            state is ProductsLoaded && state.isUploadingImage;
        final isSubmitting =
            (state is ProductsLoaded && state.isSubmitting) || isUploadingImage;
        final selectedImagePath = switch (state) {
          ProductsLoaded(:final selectedImagePath) => selectedImagePath,
          ProductsFailure(:final selectedImagePath) => selectedImagePath,
          _ => null,
        };
        final imageError = state is ProductsLoaded ? state.imageError : null;
        final errorMessage = state is ProductsFailure ? state.message : null;
        final buttonLabel = isUploadingImage
            ? 'Uploading image...'
            : (isSubmitting
                  ? (widget.isEditing ? 'Saving...' : 'Creating...')
                  : (widget.isEditing ? 'Save Changes' : 'Create Product'));

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(
              widget.isEditing ? 'Edit Product' : 'Add Product',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          bottomNavigationBar: Container(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.paddingMd,
              AppConstants.paddingSm + 2,
              AppConstants.paddingMd,
              AppConstants.paddingMd,
            ),
            color: AppColors.background,
            child: SafeArea(
              top: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: AppButton(
                    label: buttonLabel,
                    icon: widget.isEditing
                        ? Icons.check_rounded
                        : Icons.add_rounded,
                    isLoading: isSubmitting,
                    onPressed: isSubmitting
                        ? null
                        : () => _onSubmit(selectedImagePath),
                  ),
                ),
              ),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(
                AppConstants.paddingMd,
                AppConstants.paddingXs,
                AppConstants.paddingMd,
                AppConstants.paddingLg,
              ),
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
                        AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          child: errorMessage == null
                              ? const SizedBox.shrink()
                              : Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppConstants.paddingMd,
                                  ),
                                  child: _ErrorBanner(message: errorMessage),
                                ),
                        ),

                        // ── Product Image Card ──
                        _ProductImageCard(
                          selectedImagePath: selectedImagePath,
                          imageUrl: _imageUrlController.text.trim(),
                          imageUrlController: _imageUrlController,
                          imageError: imageError,
                          showUrlInput: _showUrlInput,
                          enabled: !isSubmitting,
                          onPickTap: _pickImage,
                          onClearTap: _clearImage,
                          onToggleUrlInput: () {
                            setState(() => _showUrlInput = !_showUrlInput);
                          },
                          onUrlChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: AppConstants.paddingLg),

                        // ── Product Name ──
                        const _IconLabel(
                          icon: Icons.local_offer_outlined,
                          label: 'Product Name',
                        ),
                        const SizedBox(height: AppConstants.paddingSm),
                        TextFormField(
                          controller: _nameController,
                          enabled: !isSubmitting,
                          textInputAction: TextInputAction.next,
                          decoration: _cleanInputDecoration(
                            hintText: 'Enter product name',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Product name is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppConstants.paddingMd + 2),

                        // ── Category ──
                        const _IconLabel(
                          icon: Icons.grid_view_rounded,
                          label: 'Category',
                        ),
                        const SizedBox(height: AppConstants.paddingSm),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedCategory,
                          isExpanded: true,
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.textPrimary,
                          ),
                          decoration: _cleanInputDecoration(
                            hintText: 'Select category',
                          ),
                          items: categoryOptions
                              .map(
                                (cat) => DropdownMenuItem<String>(
                                  value: cat,
                                  child: Text(cat),
                                ),
                              )
                              .toList(),
                          onChanged: isSubmitting
                              ? null
                              : (value) {
                                  setState(() {
                                    _selectedCategory = value;
                                  });
                                },
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Category is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppConstants.paddingMd + 2),

                        // ── Description ──
                        const _IconLabel(
                          icon: Icons.description_outlined,
                          label: 'Description',
                        ),
                        const SizedBox(height: AppConstants.paddingSm),
                        TextFormField(
                          controller: _descriptionController,
                          enabled: !isSubmitting,
                          maxLines: 3,
                          textInputAction: TextInputAction.newline,
                          decoration: _cleanInputDecoration(
                            hintText: 'Enter product details (optional)',
                          ),
                        ),
                        const SizedBox(height: AppConstants.paddingLg),

                        // ── Pricing & Stock ──
                        const _IconLabel(
                          icon: Icons.currency_rupee_rounded,
                          label: 'Pricing & Stock',
                          isSectionTitle: true,
                        ),
                        const SizedBox(height: AppConstants.paddingMd),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Selling Price (₹)',
                                    style: textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(
                                    height: AppConstants.paddingSm,
                                  ),
                                  TextFormField(
                                    controller: _sellingPriceController,
                                    enabled: !isSubmitting,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    textInputAction: TextInputAction.next,
                                    onChanged: (_) => setState(() {}),
                                    decoration: _cleanInputDecoration(
                                      hintText: 'Enter price',
                                    ),
                                    validator: (value) {
                                      final parsed = double.tryParse(
                                        value?.trim() ?? '',
                                      );
                                      if (parsed == null || parsed <= 0) {
                                        return 'Enter price > 0';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppConstants.paddingMd),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text.rich(
                                    TextSpan(
                                      text: 'Offer Price (₹) ',
                                      style: textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: '(Optional)',
                                          style: textTheme.bodySmall?.copyWith(
                                            color: AppColors.textMuted,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(
                                    height: AppConstants.paddingSm,
                                  ),
                                  TextFormField(
                                    controller: _offerPriceController,
                                    enabled: !isSubmitting,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    textInputAction: TextInputAction.next,
                                    onChanged: (_) => setState(() {}),
                                    decoration: _cleanInputDecoration(
                                      hintText: 'Enter offer price',
                                    ),
                                    validator: (value) {
                                      final trimmed = value?.trim() ?? '';
                                      if (trimmed.isEmpty) {
                                        return null;
                                      }
                                      final offer = double.tryParse(trimmed);
                                      if (offer == null || offer < 0) {
                                        return 'Invalid offer price';
                                      }
                                      final selling = double.tryParse(
                                        _sellingPriceController.text.trim(),
                                      );
                                      if (selling != null && offer > selling) {
                                        return 'Must be ≤ selling';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          child: _DiscountPreviewBanner(
                            sellingText: _sellingPriceController.text,
                            offerText: _offerPriceController.text,
                          ),
                        ),
                        const SizedBox(height: AppConstants.paddingMd + 2),

                        // ── Unit & Quantity ──
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _IconLabel(
                                    icon: Icons.inventory_2_outlined,
                                    label: 'Unit',
                                  ),
                                  const SizedBox(
                                    height: AppConstants.paddingSm,
                                  ),
                                  DropdownButtonFormField<String>(
                                    initialValue: _selectedUnit,
                                    isExpanded: true,
                                    icon: const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: AppColors.textPrimary,
                                    ),
                                    decoration: _cleanInputDecoration(
                                      hintText: 'Select unit',
                                    ),
                                    items: unitOptions
                                        .map(
                                          (unit) => DropdownMenuItem<String>(
                                            value: unit,
                                            child: Text(unit),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: isSubmitting
                                        ? null
                                        : (value) {
                                            setState(() {
                                              _selectedUnit = value;
                                            });
                                          },
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return 'Unit is required';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppConstants.paddingMd),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _IconLabel(
                                    icon: Icons.inventory_2_outlined,
                                    label: 'Quantity',
                                    iconColor: AppColors.textPrimary,
                                  ),
                                  const SizedBox(
                                    height: AppConstants.paddingSm,
                                  ),
                                  TextFormField(
                                    controller: _quantityController,
                                    enabled: !isSubmitting,
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.done,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: _cleanInputDecoration(
                                      hintText: 'Enter quantity',
                                    ),
                                    validator: (value) {
                                      final qty = int.tryParse(
                                        value?.trim() ?? '',
                                      );
                                      if (qty == null || qty < 0) {
                                        return 'Enter qty ≥ 0';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.paddingLg),

                        // ── Storefront Visibility ──
                        _VisibilityBannerTile(
                          isAvailable: _isAvailable,
                          isSubmitting: isSubmitting,
                          onChanged: (value) {
                            setState(() {
                              _isAvailable = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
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

class _IconLabel extends StatelessWidget {
  const _IconLabel({
    required this.icon,
    required this.label,
    this.iconColor = AppColors.primary,
    this.isSectionTitle = false,
  });

  final IconData icon;
  final String label;
  final Color iconColor;
  final bool isSectionTitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: AppConstants.paddingSm),
        Text(
          label,
          style: (isSectionTitle ? textTheme.titleMedium : textTheme.bodyMedium)
              ?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
        ),
      ],
    );
  }
}

class _ProductImageCard extends StatelessWidget {
  const _ProductImageCard({
    required this.selectedImagePath,
    required this.imageUrl,
    required this.imageUrlController,
    this.imageError,
    required this.showUrlInput,
    required this.enabled,
    required this.onPickTap,
    required this.onClearTap,
    required this.onToggleUrlInput,
    required this.onUrlChanged,
  });

  final String? selectedImagePath;
  final String imageUrl;
  final TextEditingController imageUrlController;
  final String? imageError;
  final bool showUrlInput;
  final bool enabled;
  final VoidCallback onPickTap;
  final VoidCallback onClearTap;
  final VoidCallback onToggleUrlInput;
  final ValueChanged<String> onUrlChanged;

  bool get _hasLocalImage =>
      selectedImagePath != null && selectedImagePath!.trim().isNotEmpty;

  String get _resolvedNetworkUrl => ApiConstants.resolveImageUrl(imageUrl);

  bool get _hasImage => _hasLocalImage || _resolvedNetworkUrl.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(
          color: imageError != null ? AppColors.error : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(
                    AppConstants.radiusSm + 2,
                  ),
                ),
                child: const Icon(
                  Icons.image_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppConstants.paddingSm + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Product Image',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'JPEG, PNG or WEBP (max 5 MB)',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: enabled ? onToggleUrlInput : null,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.secondary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingSm,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: Icon(
                  showUrlInput ? Icons.expand_less_rounded : Icons.link_rounded,
                  size: 16,
                ),
                label: Text(
                  showUrlInput ? 'Hide URL' : 'Use URL',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.paddingMd),
          if (!_hasImage)
            InkWell(
              onTap: enabled ? onPickTap : null,
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              child: CustomPaint(
                painter: _DashedBorderPainter(
                  color: AppColors.border,
                  radius: AppConstants.radiusMd,
                ),
                child: Container(
                  height: 118,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.camera_alt_rounded,
                        size: 28,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: AppConstants.paddingSm),
                      Text(
                        'Tap to upload',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  child: Container(
                    height: 160,
                    width: double.infinity,
                    color: AppColors.surfaceVariant,
                    child: _hasLocalImage
                        ? Image.file(
                            File(selectedImagePath!),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: AppColors.textMuted,
                              ),
                            ),
                          )
                        : Image.network(
                            _resolvedNetworkUrl,
                            fit: BoxFit.cover,
                            loadingBuilder: (_, child, loadingProgress) {
                              if (loadingProgress == null) {
                                return child;
                              }
                              return const Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (_, _, _) => const Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                  ),
                ),
                Positioned(
                  right: AppConstants.paddingSm,
                  bottom: AppConstants.paddingSm,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ImageOverlayChip(
                        icon: Icons.camera_alt_outlined,
                        label: 'Change',
                        onTap: enabled ? onPickTap : null,
                      ),
                      const SizedBox(width: 6),
                      _ImageOverlayChip(
                        icon: Icons.close_rounded,
                        label: 'Remove',
                        onTap: enabled ? onClearTap : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          if (imageError != null) ...[
            const SizedBox(height: AppConstants.paddingSm),
            Text(
              imageError!,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: !showUrlInput
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: AppConstants.paddingMd),
                    child: TextFormField(
                      controller: imageUrlController,
                      enabled: enabled,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.next,
                      onChanged: onUrlChanged,
                      decoration: InputDecoration(
                        hintText: 'https://example.com/product.jpg',
                        prefixIcon: const Icon(
                          Icons.link_rounded,
                          size: 18,
                          color: AppColors.textMuted,
                        ),
                        filled: true,
                        fillColor: AppColors.surfaceVariant.withValues(
                          alpha: 0.4,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.paddingMd,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusMd,
                          ),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusMd,
                          ),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ImageOverlayChip extends StatelessWidget {
  const _ImageOverlayChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.textPrimary.withValues(alpha: 0.78),
      borderRadius: BorderRadius.circular(AppConstants.radiusXl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusXl),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: Colors.white),
              const SizedBox(width: 4),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.7, 0.7, size.width - 1.4, size.height - 1.4),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    final dashedPath = Path();

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        dashedPath.addPath(metric.extractPath(distance, next), Offset.zero);
        distance += dashWidth + dashSpace;
      }
    }

    canvas.drawPath(dashedPath, paint);
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}

class _DiscountPreviewBanner extends StatelessWidget {
  const _DiscountPreviewBanner({
    required this.sellingText,
    required this.offerText,
  });

  final String sellingText;
  final String offerText;

  @override
  Widget build(BuildContext context) {
    final selling = double.tryParse(sellingText.trim());
    final offer = double.tryParse(offerText.trim());

    if (selling == null ||
        offer == null ||
        selling <= 0 ||
        offer <= 0 ||
        offer >= selling) {
      return const SizedBox.shrink();
    }

    final savings = selling - offer;
    final percent = ((savings / selling) * 100).round();

    return Padding(
      padding: const EdgeInsets.only(top: AppConstants.paddingSm + 2),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingMd,
          vertical: AppConstants.paddingSm,
        ),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.local_offer_rounded,
              size: 16,
              color: AppColors.secondary,
            ),
            const SizedBox(width: AppConstants.paddingSm),
            Expanded(
              child: Text(
                'Customer saves ₹${savings.toStringAsFixed(savings == savings.truncateToDouble() ? 0 : 2)} ($percent% OFF)',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VisibilityBannerTile extends StatelessWidget {
  const _VisibilityBannerTile({
    required this.isAvailable,
    required this.isSubmitting,
    required this.onChanged,
  });

  final bool isAvailable;
  final bool isSubmitting;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMd,
        vertical: AppConstants.paddingSm + 4,
      ),
      decoration: BoxDecoration(
        color: isAvailable
            ? AppColors.primarySoft.withValues(alpha: 0.5)
            : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(
          color: isAvailable
              ? AppColors.primary.withValues(alpha: 0.2)
              : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isAvailable
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: isAvailable ? AppColors.primary : AppColors.textMuted,
            size: 22,
          ),
          const SizedBox(width: AppConstants.paddingSm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Storefront Visibility',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isAvailable
                      ? 'Control whether customers can see this item'
                      : 'Hidden from active customer orders',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppConstants.paddingSm),
          Switch.adaptive(
            value: isAvailable,
            activeTrackColor: AppColors.primary,
            onChanged: isSubmitting ? null : onChanged,
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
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
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
