import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The ribbon in the EziParcel "P" ends in 45° cuts. The same cut marks the
/// corner of a parcel slip and the ends of the progress ribbon.

/// Rounded on three corners, cut at 45° on the top right.
class SlipBorder extends OutlinedBorder {
  const SlipBorder({super.side, this.radius = 18, this.cut = 30});

  final double radius;
  final double cut;

  Path _path(Rect r) {
    final corner = Radius.circular(radius);
    return Path()
      ..moveTo(r.left + radius, r.top)
      ..lineTo(r.right - cut, r.top)
      ..lineTo(r.right, r.top + cut)
      ..lineTo(r.right, r.bottom - radius)
      ..arcToPoint(Offset(r.right - radius, r.bottom), radius: corner)
      ..lineTo(r.left + radius, r.bottom)
      ..arcToPoint(Offset(r.left, r.bottom - radius), radius: corner)
      ..lineTo(r.left, r.top + radius)
      ..arcToPoint(Offset(r.left + radius, r.top), radius: corner)
      ..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.width));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(_path(rect.deflate(side.width / 2)), side.toPaint());
  }

  @override
  SlipBorder copyWith({BorderSide? side}) =>
      SlipBorder(side: side ?? this.side, radius: radius, cut: cut);

  @override
  ShapeBorder scale(double t) =>
      SlipBorder(side: side.scale(t), radius: radius * t, cut: cut * t);
}

/// Three steps drawn as one ribbon, filled up to [reached] (1 to 3).
class ProgressRibbon extends StatelessWidget {
  const ProgressRibbon({
    super.key,
    required this.reached,
    required this.labels,
    required this.ink,
    required this.soft,
  });

  final int reached;
  final List<String> labels;
  final Color ink;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${labels[reached - 1]}, $reached / ${labels.length}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: reached.toDouble()),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 600),
            curve: Curves.easeInOutCubic,
            builder: (context, value, _) => CustomPaint(
              size: const Size(double.infinity, 14),
              painter: _RibbonPainter(
                  value, labels.length, ink, ink.withValues(alpha: .2)),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final (i, label) in labels.indexed)
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.2,
                      fontWeight:
                          i < reached ? FontWeight.w600 : FontWeight.w400,
                      color: i < reached ? ink : soft,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter(this.value, this.count, this.ink, this.rest);

  final double value;
  final int count;
  final Color ink;
  final Color rest;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 4.0;
    final h = size.height;
    final step = size.width / count;
    for (var i = 0; i < count; i++) {
      final left = i * step;
      final right = left + step - gap;
      final piece = Path()
        ..moveTo(left, 0)
        ..lineTo(right - h, 0)
        ..lineTo(right, h)
        ..lineTo(left + (i == 0 ? 0 : h), h)
        ..close();
      canvas.drawPath(piece, Paint()..color = rest);
      final filled = (value - i).clamp(0.0, 1.0);
      if (filled > 0) {
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(left, 0, left + step * filled, h));
        canvas.drawPath(piece, Paint()..color = ink);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_RibbonPainter old) =>
      old.value != value || old.ink != ink || old.rest != rest;
}

/// A field of colour that changes with a 45° sweep, so booking a time visibly
/// turns the slip from yellow to navy.
class SweepField extends StatefulWidget {
  const SweepField({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  State<SweepField> createState() => _SweepFieldState();
}

class _SweepFieldState extends State<SweepField>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
    value: 1,
  );
  late Color _from = widget.color;

  @override
  void didUpdateWidget(SweepField old) {
    super.didUpdateWidget(old);
    if (old.color == widget.color) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _from = widget.color;
      return;
    }
    _from = old.color;
    _sweep.forward(from: 0);
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _sweep,
        builder: (context, child) => CustomPaint(
          painter: _SweepPainter(_from, widget.color,
              Curves.easeInOutCubic.transform(_sweep.value)),
          child: child,
        ),
        child: widget.child,
      );
}

class _SweepPainter extends CustomPainter {
  const _SweepPainter(this.from, this.to, this.t);

  final Color from;
  final Color to;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    if (t >= 1) {
      canvas.drawRect(all, Paint()..color = to);
      return;
    }
    canvas.drawRect(all, Paint()..color = from);
    final edge = (size.width + size.height) * t;
    canvas.save();
    canvas.clipRect(all);
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(edge, 0)
        ..lineTo(edge - size.height, size.height)
        ..lineTo(0, size.height)
        ..close(),
      Paint()..color = to,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SweepPainter old) =>
      old.t != t || old.to != to || old.from != from;
}

/// The EziParcel "P", redrawn as a vector from `images/logo6.png`.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size(size * 327 / 457, size), painter: _MarkPainter(color));
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.height / 457;
    canvas.scale(k);
    canvas.translate(-98, -36);
    canvas.drawPath(
      Path()
        ..moveTo(98, 36)
        ..lineTo(297, 36)
        ..arcToPoint(const Offset(297, 297),
            radius: const Radius.circular(130.5))
        ..lineTo(225, 297)
        ..arcToPoint(const Offset(168, 354),
            radius: const Radius.circular(57), clockwise: false)
        ..lineTo(168, 426)
        ..lineTo(100, 493)
        ..lineTo(100, 370)
        ..arcToPoint(const Offset(241, 229),
            radius: const Radius.circular(141))
        ..lineTo(297, 229)
        ..arcToPoint(const Offset(297, 104),
            radius: const Radius.circular(62.5), clockwise: false)
        ..lineTo(165, 104)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color;
}

/// A parcel with its ID written on the label. Stands in for the counter's photo
/// in the sample data.
class ParcelDrawing extends StatelessWidget {
  const ParcelDrawing({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _ParcelPainter(id));
}

class _ParcelPainter extends CustomPainter {
  const _ParcelPainter(this.id);

  final String id;

  @override
  void paint(Canvas canvas, Size size) {
    Paint fill(int color) => Paint()..color = Color(color);
    final all = Offset.zero & size;
    canvas.save();
    canvas.clipRect(all);

    // Shelf and back wall.
    canvas.drawRect(all, fill(0xFFC9CCDB));
    final shelfTop = size.height * .84;
    canvas.drawRect(
        Rect.fromLTRB(0, shelfTop, size.width, size.height), fill(0xFF7D82A3));
    canvas.drawRect(Rect.fromLTWH(0, shelfTop, size.width, 5), fill(0xFF9CA1BF));

    final h = math.min(size.height * .62, size.width * .42);
    final w = h * 1.35;
    final depth = h * .3;
    final left = (size.width - w - depth) / 2;
    final top = shelfTop - h;

    // Neighbouring parcels, cropped by the frame.
    canvas.drawRect(Rect.fromLTRB(-10, shelfTop - h * .7, left - 26, shelfTop),
        fill(0xFFB08A55));
    canvas.drawRect(
        Rect.fromLTRB(left + w + depth + 22, shelfTop - h * .95,
            size.width + 10, shelfTop),
        fill(0xFFEFEFF3));

    // Box: front, top and side.
    final front = Rect.fromLTWH(left, top, w, h);
    canvas.drawRect(front, fill(0xFFCF9F62));
    canvas.drawPath(
      Path()
        ..moveTo(left, top)
        ..lineTo(left + depth, top - depth * .6)
        ..lineTo(left + w + depth, top - depth * .6)
        ..lineTo(left + w, top)
        ..close(),
      fill(0xFFE0B77F),
    );
    canvas.drawPath(
      Path()
        ..moveTo(left + w, top)
        ..lineTo(left + w + depth, top - depth * .6)
        ..lineTo(left + w + depth, shelfTop - depth * .6)
        ..lineTo(left + w, shelfTop)
        ..close(),
      fill(0xFFA97C45),
    );

    // Tape over the top and down the front.
    final tape = w * .15;
    final tapeLeft = left + w * .5 - tape / 2;
    canvas.drawPath(
      Path()
        ..moveTo(tapeLeft, top)
        ..lineTo(tapeLeft + depth, top - depth * .6)
        ..lineTo(tapeLeft + tape + depth, top - depth * .6)
        ..lineTo(tapeLeft + tape, top)
        ..close(),
      fill(0xFFF4E77B),
    );
    canvas.drawRect(Rect.fromLTWH(tapeLeft, top, tape, h * .2),
        fill(0xFFF0DE36));

    // Label with the ID in marker.
    final label = Rect.fromLTWH(left + w * .1, top + h * .3, w * .8, h * .56);
    canvas.drawRect(label, fill(0xFFFFFFFF));
    final text = TextPainter(
      text: TextSpan(
        text: id,
        style: TextStyle(
          fontFamily: 'AtkinsonNext',
          fontWeight: FontWeight.w800,
          fontSize: label.height * .56,
          letterSpacing: -1,
          color: const Color(0xFF15161F),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas,
        Offset(label.center.dx - text.width / 2, label.top + label.height * .02));
    for (var x = 0; x < 26; x++) {
      final wide = const [2.0, 1.0, 3.0, 1.0, 2.0][(x * 7 + id.hashCode) % 5];
      canvas.drawRect(
        Rect.fromLTWH(
            label.left + label.width * (.08 + x * .033),
            label.bottom - label.height * .26,
            wide * label.width / 160,
            label.height * .17),
        fill(0xFF15161F),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ParcelPainter old) => old.id != id;
}
