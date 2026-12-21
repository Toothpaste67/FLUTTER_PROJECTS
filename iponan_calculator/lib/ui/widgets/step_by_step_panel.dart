import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/models/calculation_result.dart';
import 'latex_text.dart';

class StepByStepPanel extends StatelessWidget {
  final CalculationResult<dynamic>? result;
  final String? errorMessage;

  const StepByStepPanel({
    super.key,
    required this.result,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            errorMessage!,
            style: TextStyle(color: colors.error, fontSize: 15),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (result == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Enter values and press Solve to inspect step-by-step derivations.',
            style: TextStyle(color: colors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: result!.steps.length + (result!.alternateRepresentations.isNotEmpty ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index < result!.steps.length) {
          final step = result!.steps[index];
          return Card(
            elevation: step.isFinal ? 2 : 0,
            color: step.isFinal ? colors.primaryContainer : colors.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: step.isFinal ? colors.primary : colors.secondaryContainer,
                        child: Text(
                          '${step.stepNumber}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: step.isFinal ? colors.onPrimary : colors.onSecondaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          step.title,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy, size: 16),
                        tooltip: 'Copy expression',
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: step.latex),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Copied to clipboard'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    step.explanation,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: step.isFinal ? colors.onPrimaryContainer : colors.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 10),
                  LatexText(
                    step.latex,
                    fontSize: step.isFinal ? 20 : 17,
                    color: step.isFinal ? colors.onPrimaryContainer : null,
                  ),
                ],
              ),
            ),
          );
        }

        return Card(
          color: colors.surfaceContainerLowest,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Equivalent Units', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: result!.alternateRepresentations.entries
                      .map((e) => Chip(label: Text(e.value)))
                      .toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}