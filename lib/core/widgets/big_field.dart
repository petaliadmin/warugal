import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'app_label.dart';

/// Grand champ de saisie étiqueté des écrans d'inscription.
class BigField extends StatelessWidget {
  const BigField({
    super.key,
    required this.label,
    required this.hint,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.autofillHints,
    this.formatters,
    this.height = 68,
    this.fontSize = 26,
    this.letterSpacing,
    this.centered = false,
    this.capitalization = TextCapitalization.none,
  });

  final String label;
  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? formatters;
  final double height;
  final double fontSize;
  final double? letterSpacing;
  final bool centered;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    final style = AppText.body(
      size: fontSize,
      weight: FontWeight.w600,
      height: 1.2,
    ).copyWith(letterSpacing: letterSpacing);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: AppLabel(label, weight: FontWeight.w600)),
        const SizedBox(height: 8),
        Container(
          height: height,
          alignment: Alignment.center,
          padding: EdgeInsets.only(left: centered ? 40 : 18, right: 18),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.indigo, width: 2),
          ),
          child: Semantics(
            label: label,
            child: Material(
              type: MaterialType.transparency,
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                keyboardType: keyboardType,
                autofillHints: autofillHints,
                inputFormatters: formatters,
                textCapitalization: capitalization,
                textAlign: centered ? TextAlign.center : TextAlign.start,
                style: style,
                decoration: InputDecoration.collapsed(
                  hintText: hint,
                  hintStyle: style.copyWith(color: AppColors.placeholder),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
