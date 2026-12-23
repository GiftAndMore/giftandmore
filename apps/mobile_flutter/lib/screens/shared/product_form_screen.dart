import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

const List<String> _formCategories = [
  'Birthday',
  'Valentine',
  'Baby',
  'Anniversary',
  'Wedding',
  'Celebration',
  'Thank You',
  'Baby Shower',
  'General',
];

const List<String> _formGenders = ['Male', 'Female', 'Unisex'];
const List<String> _adultSizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL'];
final List<String> _numericSizes =
    List.generate(33, (i) => (14 + i).toString());
const List<String> _babySizes = [
  '0-3m',
  '3-6m',
  '6-9m',
  '9-12m',
  '12-18m',
  '18-24m',
];

class ProductFormScreen extends StatefulWidget {
  final String? productId; // null => create new

  const ProductFormScreen({super.key, this.productId});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  final _salesPriceCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _picker = ImagePicker();

  bool _loading = false;
  bool _saving = false;
  bool _canEdit = true;
  StoreProduct? _existing;

  List<String> _categories = ['General'];
  String _gender = 'Unisex';
  String _startDate = '';
  String _endDate = '';
  List<String> _images = [];
  List<String> _colors = [];
  List<String> _selectedSizes = [];
  String _sizeType = 'Standard';

  bool get _isEdit => widget.productId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _loadProduct();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _salesPriceCtrl.dispose();
    _colorCtrl.dispose();
    super.dispose();
  }

  bool get _useLive =>
      SupabaseService.isReady && !context.read<AuthProvider>().isDemoSession;

  Future<void> _loadProduct() async {
    setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    final data = _useLive
        ? await SupabaseService.fetchProductById(widget.productId!)
        : await MockStore.instance.getProduct(widget.productId!);
    final currentUser = (!_useLive && auth.currentUser != null)
        ? await MockStore.instance.getUser(auth.currentUser!.id)
        : auth.currentUser;

    if (!mounted) return;
    _canEdit = auth.isAdmin ||
        (currentUser?.hasTask(AssistantTasks.manageProducts) ?? false);

    if (data == null) {
      setState(() => _loading = false);
      await showFeedbackDialog(
        context,
        title: 'Error',
        message: 'Product not found',
        type: FeedbackType.error,
        actions: [FeedbackAction(text: 'OK', onPressed: () => context.pop())],
      );
      return;
    }

    setState(() {
      _existing = data;
      _nameCtrl.text = data.name;
      _descCtrl.text = data.description;
      _priceCtrl.text = data.price.toStringAsFixed(0);
      _stockCtrl.text = data.stock.toString();
      _categories = List<String>.from(data.categories);
      _gender = data.gender;
      _images = List<String>.from(data.images);
      _colors = List<String>.from(data.colors);
      _selectedSizes = List<String>.from(data.sizes);
      _salesPriceCtrl.text =
          data.salesPrice != null ? data.salesPrice!.toStringAsFixed(0) : '';
      _startDate = data.salesStartDate ?? '';
      _endDate = data.salesEndDate ?? '';
      if (_selectedSizes.isNotEmpty &&
          int.tryParse(_selectedSizes.first) != null) {
        _sizeType = 'Numeric';
      }
      _loading = false;
    });
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (_useLive) {
      final url = await SupabaseService.uploadStoreImage(
        bytes,
        folder: 'products',
        ext: picked.name.split('.').lastOrNull ?? 'jpg',
        contentType: picked.mimeType ?? 'image/jpeg',
      );
      if (!mounted) return;
      if (url == null) {
        await showFeedbackDialog(
          context,
          title: 'Upload Failed',
          message: 'Could not upload image.',
          type: FeedbackType.error,
        );
        return;
      }
      setState(() => _images.add(url));
      return;
    }
    final uri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    if (!mounted) return;
    setState(() => _images.add(uri));
  }

  Future<void> _pickDate(bool isStart) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    final str =
        '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    setState(() {
      if (isStart) {
        _startDate = str;
      } else {
        _endDate = str;
      }
    });
  }

  void _addColor() {
    final c = _colorCtrl.text.trim();
    if (c.isNotEmpty && !_colors.contains(c)) {
      setState(() {
        _colors.add(c);
        _colorCtrl.clear();
      });
    }
  }

  List<String> _availableSizes() {
    if (_categories.contains('Baby')) return _babySizes;
    return _sizeType == 'Standard' ? _adultSizes : _numericSizes;
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final priceText = _priceCtrl.text.trim();
    if (name.isEmpty || priceText.isEmpty || _categories.isEmpty) {
      await showFeedbackDialog(
        context,
        title: 'Error',
        message: 'Please fill in Name, Price, and at least one Category',
        type: FeedbackType.error,
      );
      return;
    }

    final salesPriceVal = double.tryParse(_salesPriceCtrl.text.trim());
    if (salesPriceVal != null && _startDate.isNotEmpty && _endDate.isNotEmpty) {
      final s = DateTime.tryParse(_startDate);
      final e = DateTime.tryParse(_endDate);
      if (s != null && e != null && s.isAfter(e)) {
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: 'Sales End Date must be after Start Date',
          type: FeedbackType.error,
        );
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final price = double.tryParse(priceText) ?? 0;
      final stock = int.tryParse(_stockCtrl.text.trim()) ?? 0;
      if (_useLive) {
        final payload = StoreProduct(
          id: _existing?.id ?? '',
          name: name,
          description: _descCtrl.text.trim(),
          price: price,
          categories: _categories,
          gender: _gender,
          stock: stock,
          images: _images,
          colors: _colors,
          sizes: _selectedSizes,
        );
        if (_isEdit && _existing != null) {
          await SupabaseService.updateProduct(payload);
        } else {
          await SupabaseService.createProduct(payload);
        }
        if (!mounted) return;
        await showFeedbackDialog(
          context,
          title: 'Success',
          message: _isEdit
              ? 'Product updated successfully'
              : 'Product created successfully',
          type: FeedbackType.success,
          actions: _isEdit
              ? null
              : [FeedbackAction(text: 'OK', onPressed: () => context.pop())],
        );
        return;
      }
      if (_isEdit && _existing != null) {
        await MockStore.instance.updateProduct(
          _existing!.id,
          (p) => p.copyWith(
            name: name,
            description: _descCtrl.text.trim(),
            price: price,
            salesPrice: salesPriceVal,
            clearSalesPrice: salesPriceVal == null,
            salesStartDate: _startDate,
            salesEndDate: _endDate,
            categories: _categories,
            gender: _gender,
            stock: stock,
            images: _images,
            colors: _colors,
            sizes: _selectedSizes,
          ),
        );
        if (!mounted) return;
        await showFeedbackDialog(
          context,
          title: 'Success',
          message: 'Product updated successfully',
          type: FeedbackType.success,
        );
      } else {
        await MockStore.instance.createProduct(
          StoreProduct(
            id: '',
            name: name,
            description: _descCtrl.text.trim(),
            price: price,
            salesPrice: salesPriceVal,
            salesStartDate: _startDate.isEmpty ? null : _startDate,
            salesEndDate: _endDate.isEmpty ? null : _endDate,
            categories: _categories,
            gender: _gender,
            stock: stock,
            images: _images,
            colors: _colors,
            sizes: _selectedSizes,
          ),
        );
        if (!mounted) return;
        await showFeedbackDialog(
          context,
          title: 'Success',
          message: 'Product created successfully',
          type: FeedbackType.success,
          actions: [FeedbackAction(text: 'OK', onPressed: () => context.pop())],
        );
      }
    } catch (_) {
      if (mounted) {
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: _isEdit
              ? 'Failed to update product'
              : 'Failed to create product',
          type: FeedbackType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (_existing == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Product',
      message:
          'Are you sure you want to delete this product? This action cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      if (_useLive) {
        await SupabaseService.deleteProduct(_existing!.id);
      } else {
        await MockStore.instance.deleteProduct(_existing!.id);
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: 'Failed to delete product',
          type: FeedbackType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(
          _isEdit ? 'Edit Product' : 'Add New Product',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (_isEdit && _canEdit)
            IconButton(
              icon: Icon(Icons.delete_outline, color: scheme.error),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 48),
        children: [
          Text(
            'Product Images',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 108,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (var i = 0; i < _images.length; i++)
                  Container(
                    width: 100,
                    height: 100,
                    margin: const EdgeInsets.only(right: 10),
                    child: Stack(
                      children: [
                        SmartImage(
                          url: _images[i],
                          width: 100,
                          height: 100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        Positioned(
                          top: -4,
                          right: -4,
                          child: IconButton.filledTonal(
                            iconSize: 16,
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                setState(() => _images.removeAt(i)),
                            icon: const Icon(Icons.close),
                          ),
                        ),
                      ],
                    ),
                  ),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _pickImage,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: scheme.primary),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined, color: scheme.primary),
                        const SizedBox(height: 4),
                        Text('Add Media',
                            style: TextStyle(
                                color: scheme.primary, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Basic Details',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Product Name *'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Description',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Price (₦) *'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _stockCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Stock'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Sales & Offers',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _salesPriceCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Sales Price (₦)'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _pickDate(true),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Start Date',
                      suffixIcon: Icon(Icons.calendar_today, size: 18),
                    ),
                    child: Text(_startDate),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: () => _pickDate(false),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'End Date',
                      suffixIcon: Icon(Icons.calendar_today, size: 18),
                    ),
                    child: Text(_endDate),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Categories',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _formCategories.map((cat) {
              final selected = _categories.contains(cat);
              return FilterChip(
                label: Text(cat),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    if (selected) {
                      _categories.remove(cat);
                    } else {
                      _categories.add(cat);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Text(
            'Gender',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: _formGenders
                .map((g) => ButtonSegment(value: g, label: Text(g)))
                .toList(),
            selected: {_gender},
            onSelectionChanged: (s) => setState(() => _gender = s.first),
          ),
          const SizedBox(height: 24),
          Text(
            'Variants',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _colorCtrl,
            onSubmitted: (_) => _addColor(),
            decoration: InputDecoration(
              labelText: 'Add Color',
              suffixIcon: IconButton(
                icon: const Icon(Icons.add),
                onPressed: _addColor,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _colors
                .map((c) => InputChip(
                      label: Text(c),
                      onDeleted: () => setState(() => _colors.remove(c)),
                    ))
                .toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'Sizes (${_categories.contains('Baby') ? 'Age' : _sizeType})',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          if (!_categories.contains('Baby')) ...[
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Standard', label: Text('XS - XXL')),
                ButtonSegment(value: 'Numeric', label: Text('14 - 46')),
              ],
              selected: {_sizeType},
              onSelectionChanged: (s) => setState(() => _sizeType = s.first),
            ),
            const SizedBox(height: 12),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _availableSizes().map((s) {
              final selected = _selectedSizes.contains(s);
              return FilterChip(
                label: Text(s),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    if (selected) {
                      _selectedSizes.remove(s);
                    } else {
                      _selectedSizes.add(s);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 28),
          if (_canEdit || !_isEdit)
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isEdit ? 'Save Changes' : 'Create Product'),
            )
          else
            Text(
              'You do not have permission to edit products.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}
