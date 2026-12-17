import 'package:flutter_test/flutter_test.dart';
import 'package:warugal/features/meet/swipe_card.dart';

void main() {
  Swipe? swipe(double offset, [double velocity = 0]) =>
      resolveSwipe(offset: offset, velocity: velocity, width: 340);

  test('un long geste lent répond', () {
    expect(swipe(200), Swipe.interest);
    expect(swipe(-200), Swipe.pass);
  });

  test('un petit geste vif répond aussi', () {
    expect(swipe(60, 900), Swipe.interest);
    expect(swipe(-60, -900), Swipe.pass);
  });

  test('un geste hésitant ramène la carte', () {
    expect(swipe(80), isNull);
    expect(swipe(10, 3000), isNull);
  });

  test('revenir en arrière avant de lâcher annule', () {
    expect(swipe(200, -800), isNull);
    expect(swipe(-200, 2500), isNull);
  });

  test('la vitesse vient des derniers instants du geste', () {
    Duration ms(int value) => Duration(milliseconds: value);
    final speed = SwipeSpeed()..start();
    for (var i = 0; i <= 5; i++) {
      speed.add(ms(i * 10), i * 12);
    }
    expect(speed.at(ms(55)), closeTo(1200, 1));
    expect(speed.at(ms(400)), 0, reason: 'le doigt s’est arrêté');
  });
}
