import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/widgets/async_error_view.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../providers/event_providers.dart';

/// E-04 Create / edit event record (PRD §4.5).
/// `recordTime` is the actual occurrence; `createdAt` stays separate.
class RecordEditorPage extends ConsumerStatefulWidget {
  const RecordEditorPage({
    super.key,
    required this.eventId,
    this.recordId,
  });

  final String eventId;
  final String? recordId;

  @override
  ConsumerState<RecordEditorPage> createState() => _RecordEditorPageState();
}

class _RecordEditorPageState extends ConsumerState<RecordEditorPage> {
  DateTime _selectedTime = DateTime.now().toUtc();
  final _noteController = TextEditingController();
  bool _initialized = false;
  bool _saving = false;

  bool get _isEditing => widget.recordId != null;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final strings = ref.read(stringsProvider);
    final now = DateTime.now();
    final initial = _selectedTime.toLocal().isAfter(now)
        ? now
        : _selectedTime.toLocal();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final timeOfDay = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (timeOfDay == null || !mounted) return;
    final local = DateTime(
      date.year,
      date.month,
      date.day,
      timeOfDay.hour,
      timeOfDay.minute,
    );
    if (local.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.futureTimeNotAllowed)),
      );
      return;
    }
    setState(() => _selectedTime = local.toUtc());
  }

  Future<void> _save() async {
    final strings = ref.read(stringsProvider);
    if (_selectedTime.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.futureTimeNotAllowed)),
      );
      return;
    }
    setState(() => _saving = true);
    final note = _noteController.text.trim();
    try {
      final repository = ref.read(eventRepositoryProvider);
      if (_isEditing) {
        final current = await repository.findRecord(widget.recordId!);
        if (current == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(strings.recordMissing)),
            );
          }
          return;
        }
        await repository.updateRecord(
          current: current,
          time: _selectedTime,
          note: note.isEmpty ? null : note,
        );
      } else {
        await repository.addRecord(
          eventId: widget.eventId,
          time: _selectedTime,
          note: note.isEmpty ? null : note,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.recordSavedToast)),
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
      title: strings.deleteRecordTitle,
      message: strings.deleteRecordMessage,
      confirmLabel: strings.delete,
      cancelLabel: strings.cancel,
    );
    if (!confirmed) return;
    await ref.read(eventRepositoryProvider).deleteRecord(widget.recordId!);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.recordDeleted)));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final recordsAsync = _isEditing
        ? ref.watch(eventRecordsProvider(widget.eventId))
        : null;

    if (recordsAsync != null && recordsAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editRecordTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (recordsAsync != null && recordsAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editRecordTitle)),
        body: AsyncErrorView(
          title: strings.loadError,
          detail: '${recordsAsync.error}',
          retryLabel: strings.retry,
          onRetry: () =>
              ref.invalidate(eventRecordsProvider(widget.eventId)),
        ),
      );
    }
    if (_isEditing) {
      final matches = (recordsAsync?.valueOrNull ?? const [])
          .where((record) => record.id == widget.recordId);
      if (recordsAsync?.hasValue == true && matches.isEmpty) {
        return Scaffold(
          appBar: AppBar(title: Text(strings.editRecordTitle)),
          body: Center(child: Text(strings.recordMissing)),
        );
      }
      if (!_initialized && matches.isNotEmpty) {
        final record = matches.first;
        _selectedTime = record.recordTime;
        _noteController.text = record.note ?? '';
        _initialized = true;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? strings.editRecordTitle : strings.addRecordTitle),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.event_outlined),
                title: Text(strings.recordTimeLabel),
                subtitle: Text(strings.formatDateTime(_selectedTime)),
                trailing: const Icon(Icons.edit_calendar_outlined),
                onTap: _pickTime,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _noteController,
              decoration: InputDecoration(
                labelText: strings.noteLabel,
                hintText: strings.noteHint,
                border: const OutlineInputBorder(),
              ),
              maxLines: 3,
              maxLength: 200,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(strings.save),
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
    );
  }
}
