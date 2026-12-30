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
import '../../providers/price_providers.dart';

/// P-04 Create / edit price record (PRD §6.4): price, date, store, quantity,
/// specification and note. Currency uses the user's default currency and is
/// always displayed explicitly; past dates are allowed, future ones are not.
class PriceRecordEditorPage extends ConsumerStatefulWidget {
  const PriceRecordEditorPage({
    super.key,
    required this.productId,
    this.recordId,
  });

  final String productId;
  final String? recordId;

  @override
  ConsumerState<PriceRecordEditorPage> createState() =>
      _PriceRecordEditorPageState();
}

class _PriceRecordEditorPageState extends ConsumerState<PriceRecordEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _priceController = TextEditingController();
  final _storeController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _specController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _date = DateTime.now();
  String? _currency;
  bool _initialized = false;
  bool _saving = false;

  bool get _isEditing => widget.recordId != null;

  @override
  void dispose() {
    for (final c in [
      _priceController,
      _storeController,
      _quantityController,
      _specController,
      _noteController,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validatePrice(String? value) {
    final strings = ref.read(stringsProvider);
    final currency = ref.read(settingsProvider).valueOrNull?.currency ?? 'USD';
    final text = (value ?? '').trim();
    if (text.isEmpty) return strings.priceRequired;
    final dot = text.indexOf('.');
    if (dot >= 0 && text.length - dot - 1 > Money.fractionDigits(currency)) {
      return strings.priceTooManyDecimals;
    }
    if (Money.parseMinor(text, currency) == null) {
      return strings.priceInvalid;
    }
    return null;
  }

  String? _validateQuantity(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final quantity = Decimal.tryParse(text);
    if (quantity == null || quantity <= Decimal.zero) {
      return ref.read(stringsProvider).quantityInvalid;
    }
    return null;
  }

  /// Keeps the original time-of-day when editing so stable ordering within a
  /// single calendar day is preserved (PRD §10.3).
  DateTime _recordTime(PriceRecord? current) {
    final local = current?.recordTime.toLocal() ?? DateTime.now();
    return DateTime(
      _date.year,
      _date.month,
      _date.day,
      local.hour,
      local.minute,
      local.second,
    ).toUtc();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(now) ? now : _date,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final strings = ref.read(stringsProvider);
    final repository = ref.read(priceRepositoryProvider);
    final current = _isEditing
        ? await repository.findPriceRecord(widget.recordId!)
        : null;
    if (_isEditing && current == null) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.priceRecordMissing)));
      }
      return;
    }
    final currency = _currency ??
        ref.read(settingsProvider).valueOrNull?.currency ??
        'USD';
    final recordTime = _recordTime(current);
    if (recordTime.isAfter(DateTime.now().toUtc())) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.futureDateNotAllowed)),
        );
      }
      return;
    }

    setState(() => _saving = true);
    String? emptyToNull(String text) {
      final value = text.trim();
      return value.isEmpty ? null : value;
    }

    try {
      final priceMinor = Money.parseMinor(_priceController.text, currency)!;
      final quantity = emptyToNull(_quantityController.text);
      if (_isEditing) {
        await repository.updatePriceRecord(
          current: current!,
          priceMinor: priceMinor,
          recordTime: recordTime,
          store: emptyToNull(_storeController.text),
          quantity: quantity,
          specification: _specController.text.trim(),
          note: emptyToNull(_noteController.text),
        );
      } else {
        await repository.addPriceRecord(
          productId: widget.productId,
          priceMinor: priceMinor,
          currency: currency,
          recordTime: recordTime,
          store: emptyToNull(_storeController.text),
          quantity: quantity,
          specification: _specController.text.trim(),
          note: emptyToNull(_noteController.text),
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.priceRecordSaved)),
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
      title: strings.deletePriceRecordTitle,
      message: strings.deletePriceRecordMessage,
      confirmLabel: strings.delete,
      cancelLabel: strings.cancel,
    );
    if (!confirmed) return;
    await ref.read(priceRepositoryProvider).deletePriceRecord(widget.recordId!);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.priceRecordDeleted)),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final defaultCurrency =
        ref.watch(settingsProvider).valueOrNull?.currency ?? 'USD';
    final recordsAsync = _isEditing
        ? ref.watch(priceRecordsProvider(widget.productId))
        : null;
    final product = ref.watch(productDetailProvider(widget.productId)).valueOrNull;

    if (recordsAsync != null && recordsAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editPriceRecordTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (recordsAsync != null && recordsAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editPriceRecordTitle)),
        body: AsyncErrorView(
          title: strings.loadError,
          detail: '${recordsAsync.error}',
          retryLabel: strings.retry,
          onRetry: () =>
              ref.invalidate(priceRecordsProvider(widget.productId)),
        ),
      );
    }

    PriceRecord? current;
    if (_isEditing) {
      final matches = (recordsAsync?.valueOrNull ?? const <PriceRecord>[])
          .where((record) => record.id == widget.recordId);
      if (recordsAsync?.hasValue == true && matches.isEmpty) {
        return Scaffold(
          appBar: AppBar(title: Text(strings.editPriceRecordTitle)),
          body: Center(child: Text(strings.priceRecordMissing)),
        );
      }
      if (!_initialized && matches.isNotEmpty) {
        current = matches.first;
        _currency = current.currency;
        _date = current.recordTime.toLocal();
        _priceController.text = _majorText(current.priceMinor, current.currency);
        _storeController.text = current.store ?? '';
        _quantityController.text = current.quantity ?? '';
        _specController.text = current.specificationSnapshot;
        _noteController.text = current.note ?? '';
        _initialized = true;
      } else {
        current = matches.isEmpty ? null : matches.first;
      }
    }
    if (!_initialized && !_isEditing) {
      _specController.text = product?.specification ?? '';
      _initialized = true;
    }
    final currency = _currency ?? defaultCurrency;

    return Scaffold(
      appBar: AppBar(
        title: Text(
            _isEditing ? strings.editPriceRecordTitle : strings.newPriceRecordTitle),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      decoration: InputDecoration(
                        labelText: strings.priceLabel,
                        hintText: currency,
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: _validatePrice,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: strings.currencyLabel,
                        border: const OutlineInputBorder(),
                      ),
                      child: Text(currency),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.event_outlined),
                  title: Text(strings.dateLabel),
                  subtitle: Text(
                    '${_date.year.toString().padLeft(4, '0')}-'
                    '${_date.month.toString().padLeft(2, '0')}-'
                    '${_date.day.toString().padLeft(2, '0')}',
                  ),
                  trailing: const Icon(Icons.edit_calendar_outlined),
                  onTap: _pickDate,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _storeController,
                decoration: InputDecoration(
                  labelText: strings.storeLabel,
                  hintText: strings.optional,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      decoration: InputDecoration(
                        labelText: strings.quantityOptional,
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: _validateQuantity,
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
