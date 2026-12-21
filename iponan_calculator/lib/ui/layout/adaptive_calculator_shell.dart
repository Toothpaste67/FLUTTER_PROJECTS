import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/models/calculation_result.dart';
import '../widgets/latex_text.dart';
import '../widgets/step_by_step_panel.dart';

class ShowStepsNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool value) => state = value;
}

final showStepsProvider = NotifierProvider<ShowStepsNotifier, bool>(
  ShowStepsNotifier.new,
);

class AdaptiveCalculatorShell extends ConsumerWidget {
  final String moduleTitle;
  final String formulaLatex;
  final Widget inputArea;
  final CalculationResult<dynamic>? result;
  final String? errorMessage;

  const AdaptiveCalculatorShell({
    super.key,
    required this.moduleTitle,
    required this.formulaLatex,
    required this.inputArea,
    required this.result,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showSteps = ref.watch(showStepsProvider);
    final colors = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktopOrTablet = constraints.maxWidth >= 820;

          final mainWorkspace = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Compact Live Result & Formula Banner
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  border: Border(
                    bottom: BorderSide(color: colors.outlineVariant),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: formulaLatex.isNotEmpty
                              ? LatexText(formulaLatex, fontSize: 15)
                              : const SizedBox.shrink(),
                        ),
                        if (result != null)
                          IconButton(
                            tooltip: 'Copy Answer',
                            icon: const Icon(Icons.copy_rounded, size: 19),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: result!.formattedValue),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Copied: ${result!.formattedValue}',
                                  ),
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                            },
                          ),
                        const Text('Steps', style: TextStyle(fontSize: 13)),
                        Switch.adaptive(
                          value: showSteps,
                          onChanged: (v) =>
                              ref.read(showStepsProvider.notifier).set(v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (errorMessage != null)
                      Text(
                        errorMessage!,
                        style: TextStyle(
                          color: colors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else if (result != null)
                      LatexText(
                        result!.latexResult,
                        fontSize: 22,
                        color: colors.primary,
                      )
                    else
                      const SizedBox(height: 28),
                  ],
                ),
              ),

              // Scrollable Input / Keypad Workspace
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: inputArea,
                ),
              ),

              // Mobile Bottom Action Bar (SafeArea protects Android gesture bar & iOS Home Indicator)
              if (!isDesktopOrTablet && showSteps)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.format_list_numbered),
                      label: Text(
                        result == null
                            ? 'Show Step-by-Step'
                            : 'Show Step-by-Step (${result!.steps.length} steps)',
                      ),
                      onPressed: () => _openMobileStepsSheet(context),
                    ),
                  ),
                ),
            ],
          );

          if (!isDesktopOrTablet) return mainWorkspace;

          return Row(
            children: [
              Expanded(flex: 5, child: mainWorkspace),
              if (showSteps) ...[
                const VerticalDivider(width: 1),
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        color: colors.surfaceContainer,
                        child: Text(
                          'Step-by-Step Solution',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Expanded(
                        child: StepByStepPanel(
                          result: result,
                          errorMessage: errorMessage,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  void _openMobileStepsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (_, _) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Step-by-Step Solution',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StepByStepPanel(
                result: result,
                errorMessage: errorMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}