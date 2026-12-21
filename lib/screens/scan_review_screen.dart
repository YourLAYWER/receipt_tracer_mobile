import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/receipt_models.dart';
import '../services/api_service.dart';

class ScanReviewScreen extends StatefulWidget {
  final ApiService apiService;

  const ScanReviewScreen({
    super.key,
    required this.apiService,
  });

  @override
  State<ScanReviewScreen> createState() => _ScanReviewScreenState();
}

class _ScanReviewScreenState extends State<ScanReviewScreen> {
  static const List<String> _defaultCategories = [
    'Dairy',
    'Pantry & Staples',
    'Bakery',
    'Snacks & Treats',
    'Household & Cleaning',
    'Bags & Fees',
    'Meat & Poultry',
    'Fresh Produce',
    'Discount',
    'Uncategorized',
  ];

  final ImagePicker _picker = ImagePicker();

  List<String> _categories = List<String>.from(_defaultCategories);
  File? _selectedImage;
  ScanResult? _scanResult;
  bool _isScanning = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await widget.apiService.getCategories();
      if (!mounted || categories.isEmpty) return;
      setState(() {
        _categories = categories;
      });
    } on ApiException {
      // Keep _fallbackCategories so editing remains usable offline or mid-outage
    }
  }

  String _formatRand(double value) => 'R${value.toStringAsFixed(2)}';

  Future<void> _pickAndScan(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 92);
      if (picked == null) return;

      final file = File(picked.path);
      setState(() {
        _selectedImage = file;
        _scanResult = null;
        _errorMessage = null;
        _isScanning = true;
      });

      final result = await widget.apiService.scanReceipt(file);
      if (!mounted) return;
      setState(() {
        _scanResult = result;
        _isScanning = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isScanning = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to pick or scan receipt image.';
        _isScanning = false;
      });
    }
  }

  void _updateItems(List<ReceiptItem> updated) {
    final current = _scanResult;
    if (current == null) return;
    setState(() {
      _scanResult = current.copyWithItems(updated);
    });
  }

  void _deleteItem(int index) {
    final current = _scanResult;
    if (current == null) return;
    final updated = List<ReceiptItem>.from(current.items)..removeAt(index);
    _updateItems(updated);
  }

  Future<void> _showItemEditor({int? index}) async {
    final current = _scanResult;
    if (current == null) return;

    final existing = index != null ? current.items[index] : null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.price.toStringAsFixed(2) : '',
    );
    final keywordCtrl = TextEditingController();
    String selectedCategory = existing?.category ?? 'Uncategorized';
    bool saveKeyword = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      existing == null ? 'Add Line Item' : 'Edit Line Item',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Item Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: priceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Price (use negative for discounts)',
                        prefixText: 'R ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _categories.contains(selectedCategory)
                          ? selectedCategory
                          : 'Uncategorized',
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                      ),
                      items: _categories
                          .map(
                            (cat) => DropdownMenuItem(
                          value: cat,
                          child: Text(cat),
                        ),
                      )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setModalState(() {
                          selectedCategory = value;
                        });
                      },
                    ),
                    if (selectedCategory != 'Uncategorized' &&
                        selectedCategory != 'Discount') ...[
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: saveKeyword,
                        title: Text(
                          'Remember keyword for $selectedCategory',
                        ),
                        subtitle: const Text(
                          'Saves to config/categories.json on the backend',
                        ),
                        onChanged: (val) {
                          setModalState(() {
                            saveKeyword = val ?? false;
                          });
                        },
                      ),
                      if (saveKeyword)
                        TextField(
                          controller: keywordCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Keyword (e.g., MILK, WATER)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(existing == null ? 'Add Item' : 'Save Item'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (saved != true) return;

    final name = nameCtrl.text.trim();
    final price = double.tryParse(priceCtrl.text.trim());
    if (name.isEmpty || price == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid item name and price.')),
      );
      return;
    }

    final updatedItem = ReceiptItem(
      name: name,
      price: price,
      isDiscount: price < 0 || selectedCategory == 'Discount',
      category: selectedCategory,
    );

    final updatedList = List<ReceiptItem>.from(current.items);
    if (index == null) {
      updatedList.add(updatedItem);
    } else {
      updatedList[index] = updatedItem;
    }
    _updateItems(updatedList);

    final kw = keywordCtrl.text.trim();
    if (saveKeyword && kw.isNotEmpty) {
      try {
        await widget.apiService.addCategoryKeyword(
          category: selectedCategory,
          keyword: kw,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Saved '${kw.toUpperCase()}' → $selectedCategory")),
        );
      } on ApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  Future<void> _saveReceipt() async {
    final result = _scanResult;
    if (result == null || result.items.isEmpty) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final imageName = _selectedImage?.uri.pathSegments.last ?? 'mobile_upload.jpg';
    final payload = SaveReceiptPayload(
      store: result.store,
      date: result.date,
      imageName: imageName,
      items: result.items,
    );

    try {
      final receiptId = await widget.apiService.saveReceipt(payload);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved as Receipt #$receiptId')),
      );
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isSaving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unexpected error saving receipt.';
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _scanResult;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan & Review'),
        actions: [
          if (result != null)
            IconButton(
              onPressed: () => _showItemEditor(),
              tooltip: 'Add missed item',
              icon: const Icon(Icons.add),
            ),
        ],
      ),
      bottomNavigationBar: result == null
          ? null
          : SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _isSaving ? null : _saveReceipt,
            icon: _isSaving
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.save_outlined),
            label: Text(
              _isSaving
                  ? 'Saving...'
                  : result.totalsMatch
                  ? 'Save Receipt (${_formatRand(result.calculatedTotal)})'
                  : 'Save Anyway (${_formatRand(result.calculatedTotal)})',
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _isScanning
                      ? null
                      : () => _pickAndScan(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isScanning
                      ? null
                      : () => _pickAndScan(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isScanning)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Running OCR and parsing slip...'),
                ],
              ),
            ),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                color: colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(color: colorScheme.onErrorContainer),
                  ),
                ),
              ),
            ),
          if (result == null && !_isScanning)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  Icon(
                    Icons.document_scanner_outlined,
                    size: 56,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Pick a receipt photo or snap one to start.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          if (result != null) ...[
            _ReconciliationCard(
              result: result,
              formatAmount: _formatRand,
            ),
            const SizedBox(height: 16),
            Text(
              'Line Items (${result.items.length})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ...List.generate(result.items.length, (index) {
              final item = result.items[index];
              final isUncategorized = item.category == 'Uncategorized';
              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color: isUncategorized
                        ? colorScheme.error
                        : colorScheme.outlineVariant,
                  ),
                ),
                child: ListTile(
                  onTap: () => _showItemEditor(index: index),
                  title: Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    item.category,
                    style: TextStyle(
                      color: isUncategorized
                          ? colorScheme.error
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatRand(item.price),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: item.isDiscount
                              ? Colors.green.shade700
                              : colorScheme.onSurface,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        tooltip: 'Remove item',
                        onPressed: () => _deleteItem(index),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _ReconciliationCard extends StatelessWidget {
  final ScanResult result;
  final String Function(double) formatAmount;

  const _ReconciliationCard({
    required this.result,
    required this.formatAmount,
  });

  @override
  Widget build(BuildContext context) {
    final matched = result.totalsMatch;
    final receiptTotal = result.receiptTotal;
    final diff = receiptTotal != null
        ? (receiptTotal - result.calculatedTotal)
        : 0.0;

    final bgColor = matched
        ? Colors.green.withValues(alpha: 0.12)
        : Colors.amber.withValues(alpha: 0.18);
    final accentColor = matched ? Colors.green.shade800 : Colors.amber.shade900;

    return Card(
      elevation: 0,
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: accentColor.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  matched ? Icons.check_circle_outline : Icons.warning_amber,
                  color: accentColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${result.store} • ${result.date ?? 'No date'}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Calculated: ${formatAmount(result.calculatedTotal)}  |  '
                  'Receipt: ${receiptTotal != null ? formatAmount(receiptTotal) : 'Not found'}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (!matched) ...[
              const SizedBox(height: 4),
              Text(
                receiptTotal != null
                    ? 'Mismatch of ${formatAmount(diff.abs())} — tap any item to edit or + to add.'
                    : 'Receipt total not detected — verify items before saving.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
