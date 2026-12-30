import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/async_error_view.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../providers/shopping_providers.dart';

const String _kNoProduct = '';
const String _kCreateProduct = '__create__';

/// S-04 Create / edit shopping item (PRD §5.5).
/// Item name, quantity, prices and specification are purchase-time snapshots;
/// editing never affects same-named items in other lists.
class ItemEditorPage extends ConsumerStatefulWidget {
  const ItemEditorPage({super.key, required this.listId, this.itemId});

  final String listId;
  final String? itemId;

  @override
  ConsumerState<ItemEditorPage> createState() => _ItemEditorPageState();
}

class _ItemEditorPageState extends ConsumerState<ItemEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _unitController = TextEditingController();
  final _specController = TextEditingController();
  final _estimatedController = TextEditingController();
  final _actualController = TextEditingController();
  final _noteController = TextEditingController();
  String _productId = _kNoProduct;
  String? _existingProductId;
  bool _existingDone = false;
  bool _syncPrice = false;
  bool _initialized = false;
  bool _saving = false;

  bool get _isEditing => widget.itemId != null;

  @override
  void dispose() {
    for (final c in [
      _nameController,
      _quantityController,
      _unitController,
      _specController,
      _estimatedController,
      _actualController,
      _noteController,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validateQuantity(String? value) {
    final quantity = Decimal.tryParse((value ?? '').trim());
    if (quantity == null || quantity <= Decimal.zero) {
      return ref.read(stringsProvider).quantityInvalid;
    }
    return null;
  }

  String? _validatePrice(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final currency = ref.read(settingsProvider).valueOrNull?.currency ?? 'USD';
    if (Money.parseMinor(text, currency) == null) {
      return ref.read(stringsProvider).priceInvalid;
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final strings = ref.read(stringsProvider);
    final currency = ref.read(settingsProvider).valueOrNull?.currency ?? 'USD';
    final repository = ref.read(shoppingRepositoryProvider);
    final quantity =
        Decimal.parse(_quantityController.text.trim()).toString();
    final estimated = Money.parseMinor(_estimatedController.text, currency);
    final actual = Money.parseMinor(_actualController.text, currency);
    final createProduct = _productId == _kCreateProduct;
    final linkedId = (_productId.isEmpty || createProduct) ? null : _productId;
    final spec = _specController.text.trim();
    final unit = _unitController.text.trim();
    final note = _noteController.text.trim();

    try {
      String id;
      if (_isEditing) {
        id = widget.itemId!;
        await repository.updateItem(
          id: id,
          name: _nameController.text,
          productId: linkedId,
          specification: spec.isEmpty ? null : spec,
          quantity: quantity,
          unit: unit.isEmpty ? null : unit,
          estimatedUnitPriceMinor: estimated,
          actualUnitPriceMinor: actual,
          note: note.isEmpty ? null : note,
        );
      } else {
        id = await repository.addItem(
          listId: widget.listId,
          name: _nameController.text,
          currency: currency,
          productId: linkedId,
          specification: spec.isEmpty ? null : spec,
          quantity: quantity,
          unit: unit.isEmpty ? null : unit,
          estimatedUnitPriceMinor: estimated,
          actualUnitPriceMinor: actual,
          note: note.isEmpty ? null : note,
        );
      }
      if (createProduct) await repository.createProductFromItem(id);

      if (_syncPrice) {
        final synced = await repository.syncPriceFromItem(id);
        if (mounted && synced == null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(strings.syncPriceHint)));
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.itemSaved)));
        context.pop();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final strings = ref.read(stringsProvider);
    final confirmed = await showConfirmDialog(
      context,
      title: strings.deleteItemTitle,
      message: strings.deleteItemMessage,
      confirmLabel: strings.delete,
      cancelLabel: strings.cancel,
    );
    if (!confirmed) return;
    await ref.read(shoppingRepositoryProvider).deleteItem(widget.itemId!);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.itemDeleted)));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final currency = ref.watch(settingsProvider).valueOrNull?.currency ?? 'USD';
    final itemsAsync = _isEditing
        ? ref.watch(shoppingItemsProvider(widget.listId))
        : null;
    final products = ref.watch(linkableProductsProvider).valueOrNull ??
        const <Product>[];

    if (itemsAsync != null && itemsAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editItemTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (itemsAsync != null && itemsAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editItemTitle)),
        body: AsyncErrorView(
          title: strings.loadError,
          detail: '${itemsAsync.error}',
          retryLabel: strings.retry,
          onRetry: () =>
              ref.invalidate(shoppingItemsProvider(widget.listId)),
        ),
      );
    }
    if (_isEditing) {
      final matches = (itemsAsync?.valueOrNull ?? [])
          .where((i) => i.id == widget.itemId);
      if (itemsAsync?.hasValue == true && matches.isEmpty) {
        return Scaffold(
          appBar: AppBar(title: Text(strings.editItemTitle)),
          body: Center(child: Text(strings.itemMissing)),
        );
      }
      if (!_initialized && matches.isNotEmpty) {
        final item = matches.first;
        _nameController.text = item.nameSnapshot;
        _quantityController.text = item.quantity;
        _unitController.text = item.unit ?? '';
        _specController.text = item.specificationSnapshot ?? '';
        _noteController.text = item.note ?? '';
        _estimatedController.text = item.estimatedUnitPriceMinor == null
            ? ''
            : _majorText(item.estimatedUnitPriceMinor!, item.currency);
        _actualController.text = item.actualUnitPriceMinor == null
            ? ''
            : _majorText(item.actualUnitPriceMinor!, item.currency);
        _existingProductId = item.productId;
        _productId = item.productId ?? _kNoProduct;
        _existingDone = item.status == 'done';
        _initialized = true;
      }
    }

    final dropdownItems = <DropdownMenuItem<String>>[
      DropdownMenuItem(
          value: _kNoProduct, child: Text(strings.noProductLink)),
      if (_existingProductId == null)
        DropdownMenuItem(
            value: _kCreateProduct, child: Text(strings.createProductOption)),
      for (final product in products)
        DropdownMenuItem(
          value: product.id,
          child: Text(
            product.specification == null || product.specification!.isEmpty
                ? product.name
                : '${product.name} · ${product.specification}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ];
    // A soft-deleted linked product must stay selectable so saving cannot
    // silently clear the association.
    if (_existingProductId != null &&
        !products.any((p) => p.id == _existingProductId) &&
        !dropdownItems.any((i) => i.value == _existingProductId)) {
      dropdownItems.insert(
        1,
        DropdownMenuItem(
          value: _existingProductId,
          child: Text(strings.productLinkLabel),
        ),
      );
    }
    final selected = dropdownItems.any((i) => i.value == _productId)
        ? _productId
        : _kNoProduct;
    final canSync = _existingDone &&
        (selected != _kNoProduct || _existingProductId != null);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? strings.editItemTitle : strings.newItemTitle),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: strings.itemNameLabel,
                  border: const OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.next,
                maxLength: 80,
                validator: (value) => (value?.trim() ?? '').isEmpty
                    ? strings.itemNameRequired
                    : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: selected,
                decoration: InputDecoration(
                  labelText: strings.productLinkLabel,
                  border: const OutlineInputBorder(),
                ),
                items: dropdownItems,
                onChanged: (value) =>
                    setState(() => _productId = value ?? _kNoProduct),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      decoration: InputDecoration(
                        labelText: strings.quantityLabel,
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      validator: _validateQuantity,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _unitController,
                      decoration: InputDecoration(
                        labelText: strings.unitLabel,
                        hintText: strings.optional,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _specController,
                decoration: InputDecoration(
                  labelText: strings.specificationLabel,
                  hintText: strings.optional,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _estimatedController,
                      decoration: InputDecoration(
                        labelText: strings.estimatedPriceLabel,
                        hintText: currency,
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      validator: _validatePrice,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _actualController,
                      decoration: InputDecoration(
                        labelText: strings.actualPriceLabel,
                        hintText: currency,
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      validator: _validatePrice,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                decoration: InputDecoration(
                  labelText: strings.noteLabel,
                  hintText: strings.optional,
                  border: const OutlineInputBorder(),
                ),
                maxLines: 2,
                maxLength: 200,
              ),
              if (canSync) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.syncPriceLabel),
                  subtitle: Text(strings.syncPriceHint),
                  value: _syncPrice,
                  onChanged: (value) => setState(() => _syncPrice = value),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check),
                label: Text(_isEditing ? strings.save : strings.create),
              ),
              if (_isEditing) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(strings.delete),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Reverses Money.parseMinor for pre-filling an editable price field.
  String _majorText(int minor, String currency) {
    final scale = Money.fractionDigits(currency);
    if (scale == 0) return '$minor';
    final text = minor.toString().padLeft(scale + 1, '0');
    final whole = text.substring(0, text.length - scale);
    final fraction = text.substring(text.length - scale);
    return '$whole.$fraction';
  }
}
