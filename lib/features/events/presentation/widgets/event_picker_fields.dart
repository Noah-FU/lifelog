import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/event_icons.dart';

/// Built-in icon palette for E-02 (PRD §4.3).
class EventIconPicker extends StatelessWidget {
  const EventIconPicker({
    super.key,
    required this.label,
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  final String label;
  final String value;
  final Color accent;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.titleSmall),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final entry in EventStyle.icons.entries)
              GestureDetector(
                onTap: () => onChanged(entry.key),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: entry.key == value
                        ? accent.withValues(alpha: 0.18)
                        : theme.colorScheme.onSurface.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: entry.key == value
                        ? Border.all(color: accent, width: 2)
                        : null,
                  ),
                  child: Icon(
                    entry.value,
                    color: entry.key == value
                        ? accent
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Preset color palette for E-02 (PRD §4.3).
class EventColorPicker extends StatelessWidget {
  const EventColorPicker({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final hex in EventStyle.presetColors)
              GestureDetector(
                onTap: () => onChanged(hex),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: EventStyle.color(hex),
                    shape: BoxShape.circle,
                    border: hex == value
                        ? Border.all(
                            color: Theme.of(context).colorScheme.onSurface,
                            width: 3,
                          )
                        : null,
                  ),
                  child: hex == value
                      ? const Icon(Icons.check, color: Colors.white, size: 20)
                      : null,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
