import 'package:flutter/painting.dart';

/// Palette Warugal. Toute couleur de l'interface vient d'ici.
abstract final class AppColors {
  static const indigo = Color(0xFF1B2160);
  static const thioup = Color(0xFF4457C8);
  static const kola = Color(0xFFC22F5C);
  static const saffron = Color(0xFFF4B62E);
  static const thread = Color(0xFFF1F4FC);
  static const white = Color(0xFFFFFFFF);

  /// Rouge kola éclairci, lisible sur fond indigo.
  static const kolaLight = Color(0xFFF0668D);

  /// Texte secondaire (contraste ≥ 4,5:1 sur blanc et sur [thread]).
  static const muted = Color(0xFF555C87);
  static const line = Color(0xFFD5DBEF);
  static const fieldBorder = Color(0xFF7C84AD);

  /// Fils de chaîne encore nus (étapes à venir).
  static const bareThread = Color(0xFF9AA5D6);
  static const placeholder = Color(0xFF757575);
}
