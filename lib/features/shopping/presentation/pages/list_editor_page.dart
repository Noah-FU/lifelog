import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/widgets/async_error_view.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../providers/shopping_providers.dart';

/// S-03 Create / edit shopping list (PRD §5.3).
/// Archived lists are read-only until restored (§10.2).
class ListEditorPage extends ConsumerStatefulWidget {
  const ListEditorPage({super.key, this.listId});

  final String? listId;

  @override
  ConsumerState<ListEditorPage> createState() => _ListEditorPageState();
}

class _ListEditorPageState extends ConsumerState<ListEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _initialized = false;
  bool _saving = false;

  bool get _isEditing => widget.listId != null;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final description = _descriptionController.text.trim();
    try {
      final repository = ref.read(shoppingRepositoryProvider);
      final strings = ref.read(stringsProvider);
      if (_isEditing) {
        await repository.updateList(
          id: widget.listId!,
          name: _nameController.text,
          description: description.isEmpty ? null : description,
        );
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(strings.listSaved)));
          context.pop();
        }
      } else {
        // PRD §5.3: creating a list consistently opens its detail page.
        final id = await repository.createList(
          name: _nameController.text,
          description: description.isEmpty ? null : description,
        );
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(strings.listSaved)));
          context.go(AppRoutes.listDetail(id));
        }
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

  Future<void> _restore() async {
    final strings = ref.read(stringsProvider);
    await ref.read(shoppingRepositoryProvider).restoreList(widget.listId!);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.listRestored)));
    }
  }

  Future<void> _delete() async {
    final strings = ref.read(stringsProvider);
    final confirmed = await showConfirmDialog(
      context,
      title: strings.deleteListTitle,
      message: strings.deleteListMessage,
      confirmLabel: strings.delete,
      cancelLabel: strings.cancel,
    );
    if (!confirmed) return;
    await ref.read(shoppingRepositoryProvider).deleteList(widget.listId!);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.listDeleted)));
      context.go(AppRoutes.shopping);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final listAsync = _isEditing
        ? ref.watch(shoppingListProvider(widget.listId!))
        : null;

    if (listAsync != null && listAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editListTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (listAsync != null && listAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editListTitle)),
        body: AsyncErrorView(
          title: strings.loadError,
          detail: '${listAsync.error}',
          retryLabel: strings.retry,
          onRetry: () => ref.invalidate(shoppingListProvider(widget.listId!)),
        ),
      );
    }
    final list = listAsync?.valueOrNull;
    if (_isEditing && listAsync?.hasValue == true && list == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editListTitle)),
        body: Center(child: Text(strings.listMissing)),
      );
    }
    if (!_initialized && (list != null || !_isEditing)) {
      if (list != null) {
        _nameController.text = list.name;
        _descriptionController.text = list.description ?? '';
      }
      _initialized = true;
    }

    final archived = list?.status == 'archived';
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? strings.editListTitle : strings.newListTitle),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (archived) ...[
                Card(
                  color: theme.colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(strings.archivedReadOnly),
                        const SizedBox(height: 12),
                        FilledButton.tonalIcon(
                          onPressed: _restore,
                          icon: const Icon(Icons.unarchive_outlined),
                          label: Text(strings.restoreToEdit),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _nameController,
                enabled: !archived,
                decoration: InputDecoration(
                  labelText: strings.listNameLabel,
                  border: const OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.next,
                maxLength: 60,
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) return strings.listNameRequired;
                  if (trimmed.length > 60) return strings.listNameTooLong;
                  return null;
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                enabled: !archived,
                decoration: InputDecoration(
                  labelText: strings.descriptionLabel,
                  hintText: strings.optional,
                  border: const OutlineInputBorder(),
                ),
                maxLines: 3,
                maxLength: 200,
              ),
              const SizedBox(height: 24),
              if (!archived)
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.check),
                  label: Text(_isEditing ? strings.save : strings.create),
                ),
              if (_isEditing) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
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
