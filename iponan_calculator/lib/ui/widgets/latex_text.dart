import 'package:material_ui/material_ui.dart';
import 'package:flutter_math_fork/flutter_math.dart';

class LatexText extends StatelessWidget {
  final String latex;
  final double fontSize;
  final Color? color;

  const LatexText(
    this.latex, {
    super.key,
    this.fontSize = 18,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: fontSize,
      color: color ?? Theme.of(context).colorScheme.onSurface,
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Math.tex(
        latex.trim(),
        textStyle: style,
        onErrorFallback: (_) => SelectableText(
          latex,
          style: style.copyWith(
            fontFamily: 'monospace',
            fontSize: fontSize * 0.85,
          ),
        ),
      ),
    );
  }
}