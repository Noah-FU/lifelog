import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../app/router.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/utils/id.dart';
import '../../../../core/widgets/async_error_view.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../providers/price_providers.dart';

/// P-03 Create / edit product (PRD §6.3). Basic info edits never touch price
/// history; deletion is a confirmed soft delete that preserves references.
class ProductEditorPage extends ConsumerStatefulWidget {
  const ProductEditorPage({super.key, this.productId});

  final String? productId;

  @override
  ConsumerState<ProductEditorPage> createState() => _ProductEditorPageState();
}

class _ProductEditorPageState extends ConsumerState<ProductEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _specController = TextEditingController();
  final _categoryController = TextEditingController();
  final _unitController = TextEditingController();
  final _noteController = TextEditingController();
  String? _imagePath;
  bool _initialized = false;
  bool _saving = false;

  bool get _isEditing => widget.productId != null;

  @override
  void dispose() {
    for (final c in [
      _nameController,
      _brandController,
      _specController,
      _categoryController,
      _unitController,
      _noteController,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Copy the picked file into the app's documents directory so the image
  /// survives gallery temp-file cleanup and app restarts (PRD §9.5).
  Future<String?> _persistImage(XFile picked) async {
    final directory = await getApplicationDocumentsDirectory();
    final target = Directory('${directory.path}/product_images');
    if (!target.existsSync()) target.createSync(recursive: true);
    final extension = picked.name.split('.').last.toLowerCase();
    final safe = (extension.isNotEmpty && extension.length <= 5)
        ? extension
        : 'jpg';
    final destination = '${target.path}/${newId()}.$safe';
    await File(picked.path).copy(destination);
    return destination;
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      final saved = await _persistImage(picked);
      if (mounted) setState(() => _imagePath = saved);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final strings = ref.read(stringsProvider);
    final repository = ref.read(priceRepositoryProvider);
    String? emptyToNull(String text) {
      final value = text.trim();
      return value.isEmpty ? null : value;
    }

    try {
      if (_isEditing) {
        await repository.updateProduct(
          id: widget.productId!,
          name: _nameController.text,
          brand: emptyToNull(_brandController.text),
          specification: emptyToNull(_specController.text),
          category: emptyToNull(_categoryController.text),
          defaultUnit: emptyToNull(_unitController.text),
          note: emptyToNull(_noteController.text),
          imagePath: _imagePath,
        );
      } else {
        await repository.createProduct(
          name: _nameController.text,
          brand: emptyToNull(_brandController.text),
          specification: emptyToNull(_specController.text),
          category: emptyToNull(_categoryController.text),
          defaultUnit: emptyToNull(_unitController.text),
          note: emptyToNull(_noteController.text),
          imagePath: _imagePath,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.productSaved)));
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
    final repository = ref.read(priceRepositoryProvider);
    final records = await repository.watchPriceRecords(widget.productId!).first;
    final references =
        await repository.countShoppingReferences(widget.productId!);
    if (!mounted) return;
    final confirmed = await showConfirmDialog(
      context,
      title: strings.deleteProductTitle,
      message: strings.deleteProductMessage(records.length, references),
      confirmLabel: strings.delete,
      cancelLabel: strings.cancel,
    );
    if (!confirmed) return;
    await repository.softDeleteProduct(widget.productId!);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.productDeleted)));
      context.go(AppRoutes.prices);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final productAsync = _isEditing
        ? ref.watch(productDetailProvider(widget.productId!))
        : null;

    if (productAsync != null && productAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editProductTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (productAsync != null && productAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editProductTitle)),
        body: AsyncErrorView(
          title: strings.loadError,
          detail: '${productAsync.error}',
          retryLabel: strings.retry,
          onRetry: () => ref.invalidate(productDetailProvider(widget.productId!)),
        ),
      );
    }
    final product = productAsync?.valueOrNull;
    if (_isEditing && productAsync?.hasValue == true && product == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editProductTitle)),
        body: Center(child: Text(strings.productMissing)),
      );
    }
    if (!_initialized && product != null) {
      _nameController.text = product.name;
      _brandController.text = product.brand ?? '';
      _specController.text = product.specification ?? '';
      _categoryController.text = product.category ?? '';
      _unitController.text = product.defaultUnit ?? '';
      _noteController.text = product.note ?? '';
      _imagePath = product.imagePath;
      _initialized = true;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
            _isEditing ? strings.editProductTitle : strings.newProductTitle),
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
                  labelText: strings.productNameLabel,
                  border: const OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.next,
                maxLength: 80,
                validator: (value) => (value?.trim() ?? '').isEmpty
                    ? strings.productNameRequired
                    : null,
              ),
              const SizedBox(height: 8),
              _ImageField(
                path: _imagePath,
                strings: strings,
                onPick: _pickImage,
                onRemove: () => setState(() => _imagePath = null),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _brandController,
                      decoration: InputDecoration(
                        labelText: strings.brandLabel,
                        hintText: strings.optional,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _specController,
                      decoration: InputDecoration(
                        labelText: strings.specificationLabel,
                        hintText: strings.optional,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _categoryController,
                      decoration: InputDecoration(
                        labelText: strings.categoryLabel,
                        hintText: strings.optional,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _unitController,
                      decoration: InputDecoration(
                        labelText: strings.defaultUnitLabel,
                        hintText: strings.optional,
                        border: const OutlineInputBorder(),
                      ),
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
}

class _ImageField extends StatelessWidget {
  const _ImageField({
    required this.path,
    required this.strings,
    required this.onPick,
    required this.onRemove,
  });

  final String? path;
  final AppStrings strings;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasImage = path != null && path!.isNotEmpty && File(path!).existsSync();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(8)),
              child: hasImage
                  ? Image.file(File(path!),
                      width: 64, height: 64, fit: BoxFit.cover)
                  : Container(
                      width: 64,
                      height: 64,
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.image_outlined),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(strings.imageLabel, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: onPick,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(strings.pickImage),
                      ),
                      if (path != null)
                        TextButton.icon(
                          onPressed: onRemove,
                          icon: const Icon(Icons.close),
                          label: Text(strings.removeImage),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
