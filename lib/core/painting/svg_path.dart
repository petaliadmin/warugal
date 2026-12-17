import 'dart:ui';

/// Convertit l'attribut `d` d'un tracé SVG en [Path].
///
/// Couvre les commandes utilisées par les dessins Warugal :
/// M L H V C S Q T A Z, en absolu et en relatif. Les résultats sont mis en
/// cache : un même tracé n'est analysé qu'une fois.
Path svgPath(String d) =>
    _cache.putIfAbsent(d, () => _SvgPathParser(d).parse());

final Map<String, Path> _cache = {};

class _SvgPathParser {
  _SvgPathParser(this._source);

  final String _source;
  int _index = 0;

  static final _number = RegExp(r'[+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?');

  void _skipSeparators() {
    while (_index < _source.length) {
      final c = _source.codeUnitAt(_index);
      final isSeparator = c == 0x20 || c == 0x2C || (c >= 0x09 && c <= 0x0D);
      if (!isSeparator) return;
      _index++;
    }
  }

  bool get _hasNumber {
    _skipSeparators();
    return _number.matchAsPrefix(_source, _index) != null;
  }

  double _readNumber() {
    _skipSeparators();
    final match = _number.matchAsPrefix(_source, _index);
    if (match == null) {
      throw FormatException('Nombre attendu', _source, _index);
    }
    _index = match.end;
    return double.parse(match[0]!);
  }

  /// Les drapeaux d'un arc tiennent sur un caractère et peuvent être collés.
  bool _readFlag() {
    _skipSeparators();
    final flag = _source[_index];
    if (flag != '0' && flag != '1') {
      throw FormatException('Drapeau 0 ou 1 attendu', _source, _index);
    }
    _index++;
    return flag == '1';
  }

  Path parse() {
    final path = Path();
    var x = 0.0, y = 0.0;
    var startX = 0.0, startY = 0.0;
    var controlX = 0.0, controlY = 0.0;
    var previous = '';

    _skipSeparators();
    while (_index < _source.length) {
      final command = _source[_index];
      if (!'MmLlHhVvCcSsQqTtAaZz'.contains(command)) {
        throw FormatException(
          'Commande inconnue « $command »',
          _source,
          _index,
        );
      }
      _index++;
      var first = true;
      do {
        final relative = command == command.toLowerCase();
        final ox = relative ? x : 0.0;
        final oy = relative ? y : 0.0;
        final kind = command.toUpperCase();
        switch (kind) {
          case 'M':
            x = ox + _readNumber();
            y = oy + _readNumber();
            if (first) {
              path.moveTo(x, y);
              startX = x;
              startY = y;
            } else {
              path.lineTo(x, y);
            }
          case 'L':
            x = ox + _readNumber();
            y = oy + _readNumber();
            path.lineTo(x, y);
          case 'H':
            x = ox + _readNumber();
            path.lineTo(x, y);
          case 'V':
            y = oy + _readNumber();
            path.lineTo(x, y);
          case 'C':
            final x1 = ox + _readNumber(), y1 = oy + _readNumber();
            controlX = ox + _readNumber();
            controlY = oy + _readNumber();
            x = ox + _readNumber();
            y = oy + _readNumber();
            path.cubicTo(x1, y1, controlX, controlY, x, y);
          case 'S':
            final smooth = previous == 'C' || previous == 'S';
            final x1 = smooth ? 2 * x - controlX : x;
            final y1 = smooth ? 2 * y - controlY : y;
            controlX = ox + _readNumber();
            controlY = oy + _readNumber();
            x = ox + _readNumber();
            y = oy + _readNumber();
            path.cubicTo(x1, y1, controlX, controlY, x, y);
          case 'Q':
            controlX = ox + _readNumber();
            controlY = oy + _readNumber();
            x = ox + _readNumber();
            y = oy + _readNumber();
            path.quadraticBezierTo(controlX, controlY, x, y);
          case 'T':
            final smooth = previous == 'Q' || previous == 'T';
            controlX = smooth ? 2 * x - controlX : x;
            controlY = smooth ? 2 * y - controlY : y;
            x = ox + _readNumber();
            y = oy + _readNumber();
            path.quadraticBezierTo(controlX, controlY, x, y);
          case 'A':
            final rx = _readNumber(), ry = _readNumber();
            final rotation = _readNumber();
            final largeArc = _readFlag(), clockwise = _readFlag();
            x = ox + _readNumber();
            y = oy + _readNumber();
            path.arcToPoint(
              Offset(x, y),
              radius: Radius.elliptical(rx, ry),
              rotation: rotation,
              largeArc: largeArc,
              clockwise: clockwise,
            );
          case 'Z':
            path.close();
            x = startX;
            y = startY;
        }
        previous = kind;
        first = false;
      } while (previous != 'Z' && _hasNumber);
      _skipSeparators();
    }
    return path;
  }
}
