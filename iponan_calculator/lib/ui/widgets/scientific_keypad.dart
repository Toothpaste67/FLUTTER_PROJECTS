import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class ScientificKeypad extends StatelessWidget {
  final TextEditingController controller;
  final bool isDegrees;
  final ValueChanged<bool> onToggleDegrees;
  final VoidCallback onEvaluate;

  const ScientificKeypad({
    super.key,
    required this.controller,
    required this.isDegrees,
    required this.onToggleDegrees,
    required this.onEvaluate,
  });

  void _insert(String token) {
    HapticFeedback.selectionClick();
    final text = controller.text;
    final sel = controller.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final updated = text.replaceRange(start, end, token);
    controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + token.length),
    );
  }

  void _backspace() {
    HapticFeedback.lightImpact();
    final text = controller.text;
    if (text.isEmpty) return;
    final sel = controller.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    if (start != end) {
      controller.value = TextEditingValue(
        text: text.replaceRange(start, end, ''),
        selection: TextSelection.collapsed(offset: start),
      );
    } else if (start > 0) {
      controller.value = TextEditingValue(
        text: text.replaceRange(start - 1, start, ''),
        selection: TextSelection.collapsed(offset: start - 1),
      );
    }
  }

  void _clear() {
    HapticFeedback.mediumImpact();
    controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final sciRow1 = [
      ('sin', 'sin('),
      ('cos', 'cos('),
      ('tan', 'tan('),
      ('ln', 'ln('),
      ('log', 'log('),
    ];
    final sciRow2 = [
      ('√', 'sqrt('),
      ('xʸ', '^'),
      ('π', 'pi'),
      ('e', 'e'),
      ('!', '!'),
    ];
    final mainGrid = [
      ['(', ')', '%', '÷'],
      ['7', '8', '9', '×'],
      ['4', '5', '6', '-'],
      ['1', '2', '3', '+'],
      ['0', '.', '⌫', '='],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Angle mode + Clear bar
        Row(
          children: [
            ChoiceChip(
              label: const Text('DEG'),
              selected: isDegrees,
              onSelected: (_) => onToggleDegrees(true),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('RAD'),
              selected: !isDegrees,
              onSelected: (_) => onToggleDegrees(false),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: _clear,
              icon: const Icon(Icons.backspace_outlined, size: 18),
              label: const Text('AC'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Scientific function rows
        for (final row in [sciRow1, sciRow2]) ...[
          Row(
            children: row
                .map(
                  (btn) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(2.5),
                      child: SizedBox(
                        height: 40,
                        child: FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () => _insert(btn.$2),
                          child: Text(btn.$1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
        const SizedBox(height: 4),
        // Primary number & operator pad (48dp+ touch targets for iOS/Android)
        for (final row in mainGrid)
          Row(
            children: row.map((key) {
              final isEquals = key == '=';
              final isBackspace = key == '⌫';
              final isOp = ['÷', '×', '-', '+', '(', ')', '%'].contains(key);

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        padding: EdgeInsets.zero,
                        backgroundColor: isEquals
                            ? colors.primary
                            : isBackspace
                                ? colors.errorContainer
                                : isOp
                                    ? colors.secondaryContainer
                                    : colors.surfaceContainerHighest,
                        foregroundColor: isEquals
                            ? colors.onPrimary
                            : isBackspace
                                ? colors.onErrorContainer
                                : isOp
                                    ? colors.onSecondaryContainer
                                    : colors.onSurface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        if (isEquals) {
                          HapticFeedback.mediumImpact();
                          onEvaluate();
                        } else if (isBackspace) {
                          _backspace();
                        } else {
                          _insert(key);
                        }
                      },
                      child: Text(
                        key,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}