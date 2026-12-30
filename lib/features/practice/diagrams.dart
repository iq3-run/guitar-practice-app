import 'dart:math';

import 'package:guitar_practice/features/practice/exercise.dart';
import 'package:material_ui/material_ui.dart';

const _fretsShown = 4;

/// The fret at the top of the diagram.
int _baseFret(ChordShape chord) {
  final pressed = [
    for (final f in chord.frets)
      if (f != null && f > 0) f,
  ];
  if (pressed.isEmpty || pressed.reduce(max) <= _fretsShown) return 1;
  return pressed.reduce(min);
}

class ChordDiagram extends StatelessWidget {
  const new(this.chord, {super.key});

  final ChordShape chord;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final frets = chord.frets.map((f) => f ?? '弾かない').join('、');
    return Semantics(
      label: '${chord.name}。6弦から順に、$frets',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(chord.name, style: Theme.of(context).textTheme.titleMedium),
          SizedBox(
            width: 104,
            height: 116,
            child: CustomPaint(painter: _ChordPainter(chord, scheme)),
          ),
        ],
      ),
    );
  }
}

class _ChordPainter extends CustomPainter {
  const new(this.chord, this.scheme);

  final ChordShape chord;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 22.0;
    const top = 20.0;
    final gapX = (size.width - left - 8) / 5;
    final gapY = (size.height - top - 4) / _fretsShown;
    final base = _baseFret(chord);
    final line = Paint()
      ..color = scheme.outline
      ..strokeWidth = 1.2;
    for (var s = 0; s < 6; s++) {
      final x = left + s * gapX;
      canvas.drawLine(Offset(x, top), Offset(x, size.height - 4), line);
    }
    for (var f = 0; f <= _fretsShown; f++) {
      final y = top + f * gapY;
      canvas.drawLine(
        Offset(left, y),
        Offset(left + 5 * gapX, y),
        // The nut.
        f == 0 && base == 1
            ? (Paint()
                ..color = scheme.onSurface
                ..strokeWidth = 4)
            : line,
      );
    }
    if (base > 1) {
      _text(canvas, '$base', Offset(8, top + gapY / 2), scheme.onSurface);
    }
    for (final (s, fret) in chord.frets.indexed) {
      final x = left + s * gapX;
      if (fret == null || fret == 0) {
        _text(
          canvas,
          fret == null ? '×' : '○',
          Offset(x, 9),
          scheme.onSurfaceVariant,
        );
      } else {
        canvas.drawCircle(
          Offset(x, top + (fret - base + 0.5) * gapY),
          6,
          Paint()..color = scheme.primary,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ChordPainter old) =>
      old.chord != chord || old.scheme != scheme;
}

class ScaleDiagram extends StatelessWidget {
  const new(this.scale, {super.key});

  final ScaleShape scale;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spoken = [
      for (var i = 0; i < 6; i++) '${6 - i}弦 ${scaleFrets(scale, i).join('、')}',
    ].join('。');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: '押さえるフレット。$spoken',
          child: SizedBox(
            height: 190,
            width: double.infinity,
            child: CustomPaint(painter: _ScalePainter(scale, scheme)),
          ),
        ),
        Text(
          '上が1弦、下の数字はフレット。色の濃い丸が基準の音（ルート）です。',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _ScalePainter extends CustomPainter {
  const new(this.scale, this.scheme);

  final ScaleShape scale;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 24.0;
    const top = 14.0;
    final count = scale.toFret - scale.fromFret + 1;
    final gapX = (size.width - left - 4) / count;
    final gapY = (size.height - top - 32) / 5;
    double fretX(int fret) => left + (fret - scale.fromFret + 0.5) * gapX;
    final line = Paint()
      ..color = scheme.outline
      ..strokeWidth = 1.2;
    for (var row = 0; row < 6; row++) {
      final y = top + row * gapY;
      canvas.drawLine(Offset(left, y), Offset(size.width - 4, y), line);
      _text(canvas, '${row + 1}', Offset(10, y), scheme.onSurfaceVariant);
    }
    for (var i = 0; i <= count; i++) {
      final x = left + i * gapX;
      canvas.drawLine(Offset(x, top), Offset(x, top + 5 * gapY), line);
    }
    for (var fret = scale.fromFret; fret <= scale.toFret; fret++) {
      _text(
        canvas,
        '$fret',
        Offset(fretX(fret), size.height - 10),
        scheme.onSurface,
      );
    }
    for (var i = 0; i < 6; i++) {
      final y = top + (5 - i) * gapY;
      for (final fret in scaleFrets(scale, i)) {
        final isRoot = (openStrings[i] + fret) % 12 == scale.root;
        canvas.drawCircle(
          Offset(fretX(fret), y),
          10,
          Paint()..color = isRoot ? scheme.primary : scheme.primaryContainer,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ScalePainter old) =>
      old.scale != scale || old.scheme != scheme;
}

void _text(Canvas canvas, String text, Offset center, Color color) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(color: color, fontSize: 13),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter
    ..paint(canvas, center - Offset(painter.width / 2, painter.height / 2))
    ..dispose();
}
