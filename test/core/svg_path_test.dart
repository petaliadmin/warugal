import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:warugal/core/painting/svg_path.dart';

void main() {
  test('coordonnées absolues et relatives', () {
    expect(svgPath('M2 3H12V8Z').getBounds(), const Rect.fromLTRB(2, 3, 12, 8));
    expect(svgPath('M2 3h10v5z').getBounds(), const Rect.fromLTRB(2, 3, 12, 8));
  });

  test('nombres collés et drapeaux d’arc compacts', () {
    final path = svgPath('M0 0l10-5-4.500.500a4 4 0 01-8 0z');
    expect(path.getBounds().top, -5);
    expect(path.getBounds().right, 10);
  });

  test('un tracé invalide est signalé', () {
    expect(() => svgPath('M0 0X5'), throwsFormatException);
    expect(() => svgPath('M0'), throwsFormatException);
  });
}
