import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'app_label.dart';

/// Grand champ de saisie étiqueté des écrans d'inscription.
class BigField extends StatefulWidget {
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
    this.leading,
    this.error,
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

  /// Élément collé au bord gauche, dans le cadre.
  final Widget? leading;

  /// Ce qui ne va pas dans la saisie.
  final String? error;

  @override
  State<BigField> createState() => _BigFieldState();
}

class _BigFieldState extends State<BigField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BigField(
      :label,
      :hint,
      :controller,
      :onChanged,
      :onSubmitted,
      :keyboardType,
      :autofillHints,
      :formatters,
      :height,
      :fontSize,
      :letterSpacing,
      :centered,
      :capitalization,
      :leading,
      :error,
    ) = widget;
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
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: error == null ? AppColors.indigo : AppColors.kola,
              width: 2,
            ),
          ),
          child: _withLeading(
            Semantics(
              label: label,
              child: Material(
                type: MaterialType.transparency,
                child: TextField(
                  controller: controller,
                  focusNode: _focus,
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
        ),
        if (error case final error?) ...[
          const SizedBox(height: 8),
          AppLabel(
            error,
            weight: FontWeight.w600,
            color: AppColors.kola,
            liveRegion: true,
          ),
        ],
      ],
    );
  }

  Widget _withLeading(Widget input) {
    final BigField(:leading, :centered, :letterSpacing) = widget;
    // Équilibre l'espace ajouté après le dernier chiffre d'un code.
    final left = centered ? 18 + (letterSpacing ?? 0.0) : 18.0;
    // Tout le cadre ouvre le clavier, pas seulement la ligne de texte.
    final area = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: _focus.requestFocus,
      child: Container(
        alignment: Alignment.center,
        padding: EdgeInsets.only(
          left: leading == null ? left : 12,
          right: leading == null ? 18 : 8,
        ),
        child: input,
      ),
    );
    if (leading == null) return area;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        leading,
        Expanded(child: area),
      ],
    );
  }
}
