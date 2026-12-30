import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/utils/event_icons.dart';
import '../../../../core/widgets/async_error_view.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../providers/event_providers.dart';
import '../widgets/event_picker_fields.dart';

/// E-02 Create / edit event (PRD §4.3).
/// Editing name/icon/color never touches historical records.
class EventEditorPage extends ConsumerStatefulWidget {
  const EventEditorPage({super.key, this.eventId});

  final String? eventId;

  @override
  ConsumerState<EventEditorPage> createState() => _EventEditorPageState();
}

class _EventEditorPageState extends ConsumerState<EventEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _icon = 'water_drop';
  String _color = EventStyle.presetColors.first;
  bool _initialized = false;
  bool _saving = false;

  bool get _isEditing => widget.eventId != null;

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
      final repository = ref.read(eventRepositoryProvider);
      if (_isEditing) {
        await repository.updateEvent(
          id: widget.eventId!,
          name: _nameController.text,
          icon: _icon,
          color: _color,
          description: description.isEmpty ? null : description,
        );
      } else {
        await repository.createEvent(
          name: _nameController.text,
          icon: _icon,
          color: _color,
          description: description.isEmpty ? null : description,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ref.read(stringsProvider).eventSaved)),
        );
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
      title: strings.deleteEventTitle,
      message: strings.deleteEventMessage,
      confirmLabel: strings.delete,
      cancelLabel: strings.cancel,
    );
    if (!confirmed) return;
    await ref.read(eventRepositoryProvider).deleteEvent(widget.eventId!);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.eventDeleted)));
      context.go(AppRoutes.events);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final eventAsync = _isEditing
        ? ref.watch(eventDetailProvider(widget.eventId!))
        : const AsyncValue<Event?>.data(null);

    if (eventAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editEventTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (eventAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editEventTitle)),
        body: AsyncErrorView(
          title: strings.loadError,
          detail: '${eventAsync.error}',
          retryLabel: strings.retry,
          onRetry: () => ref.invalidate(eventDetailProvider(widget.eventId!)),
        ),
      );
    }
    final event = eventAsync.valueOrNull;
    if (_isEditing && event == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editEventTitle)),
        body: Center(child: Text(strings.eventMissing)),
      );
    }
    if (!_initialized) {
      if (event != null) {
        _nameController.text = event.name;
        _descriptionController.text = event.description ?? '';
        _icon = event.icon;
        _color = event.color;
      }
      _initialized = true;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? strings.editEventTitle : strings.newEventTitle),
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
                  labelText: strings.eventNameLabel,
                  border: const OutlineInputBorder(),
                ),
                textInputAction: TextInputAction.next,
                maxLength: 40,
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) return strings.eventNameRequired;
                  if (trimmed.length > 40) return strings.eventNameTooLong;
                  return null;
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: strings.descriptionLabel,
                  hintText: strings.optional,
                  border: const OutlineInputBorder(),
                ),
                maxLines: 3,
                maxLength: 200,
              ),
              const SizedBox(height: 16),
              EventIconPicker(
                label: strings.iconLabel,
                value: _icon,
                accent: EventStyle.color(_color),
                onChanged: (value) => setState(() => _icon = value),
              ),
              const SizedBox(height: 24),
              EventColorPicker(
                label: strings.colorLabel,
                value: _color,
                onChanged: (value) => setState(() => _color = value),
              ),
              const SizedBox(height: 32),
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
