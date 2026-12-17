import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text.dart';

ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.indigo,
    onPrimary: AppColors.white,
    secondary: AppColors.saffron,
    onSecondary: AppColors.indigo,
    tertiary: AppColors.kola,
    onTertiary: AppColors.white,
    error: AppColors.kola,
    onError: AppColors.white,
    surface: AppColors.white,
    onSurface: AppColors.indigo,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: AppText.bodyFamily,
    scaffoldBackgroundColor: AppColors.white,
    splashFactory: NoSplash.splashFactory,
    highlightColor: const Color(0x00000000),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.kola,
      selectionColor: Color(0x66F4B62E),
      selectionHandleColor: AppColors.kola,
    ),
  );
}
