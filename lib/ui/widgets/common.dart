import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/parcel_repository.dart';
import '../../core/strings.dart';
import '../theme.dart';

/// Listens to one repository stream. Unlike a bare [StreamBuilder] it keeps the
/// same subscription across rebuilds, starts again when the backend changes,
/// and offers a retry when loading fails.
class Watch<T> extends StatefulWidget {
  const Watch({
    super.key,
    required this.stream,
    required this.builder,
    this.loading,
  });

  final Stream<T> Function(ParcelRepository repository) stream;
  final Widget Function(BuildContext context, T value) builder;
  final Widget? loading;

  @override
  State<Watch<T>> createState() => _WatchState<T>();
}

class _WatchState<T> extends State<Watch<T>> {
  ParcelRepository? _repository;
  StreamSubscription<T>? _sub;
  bool _hasValue = false;
  bool _failed = false;
  late T _value;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository = AppScope.of(context).repository;
    if (repository != _repository) {
      _repository = repository;
      _listen();
    }
  }

  void _listen() {
    _sub?.cancel();
    _hasValue = false;
    _failed = false;
    _sub = widget.stream(_repository!).listen(
          (value) => setState(() {
            _value = value;
            _hasValue = true;
            _failed = false;
          }),
          onError: (Object error) => setState(() => _failed = true),
        );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasValue) return widget.builder(context, _value);
    if (_failed) {
      final s = Strings.of(context);
      return StateMessage(
        title: s.loadFailed,
        body: s.loadFailedBody,
        action: OutlinedButton(
          onPressed: () => setState(_listen),
          child: Text(s.retry),
        ),
      );
    }
    return widget.loading ??
        const Padding(
          padding: EdgeInsets.all(Space.section),
          child: Center(child: CircularProgressIndicator()),
        );
  }
}

/// What to show when there is nothing to list, or something went wrong.
class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.title,
    required this.body,
    this.action,
  });

  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppType.strong),
          const SizedBox(height: Space.x1),
          Text(body, style: AppType.body.copyWith(color: p.soft)),
          if (action != null) ...[const SizedBox(height: Space.x4), action!],
        ],
      ),
    );
  }
}

/// A page or section title. Follows the reader's text size up to a point: it is
/// large already, and past that long words would break in the middle.
class Headline extends StatelessWidget {
  const Headline(this.text, {super.key, this.style = AppType.title, this.color});

  const Headline.page(this.text, {super.key, this.color})
      : style = AppType.heading;

  final String text;
  final TextStyle style;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(
          text,
          textScaler:
              MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
          style: style.copyWith(color: color),
        ),
      );
}

/// The name of a field, above it, where it stays while you type.
class Labelled extends StatelessWidget {
  const Labelled(this.label, {super.key, required this.color, required this.child});

  final String label;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
              child: Text(label, style: AppType.label.copyWith(color: color))),
          const SizedBox(height: Space.x1),
          Semantics(label: label, child: child),
        ],
      );
}

/// The largest text on a page, on one line, shrunk to fit if it must be.
class HeroText extends StatelessWidget {
  const HeroText(this.text, {super.key, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Transform.translate(
        // Letters this large carry visible space on their left. Without it they
        // line up with the text above and below.
        offset: const Offset(-3, 0),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(text,
              maxLines: 1, style: AppType.hero.copyWith(color: color)),
        ),
      );
}

/// A surface you can press. Shows a solid ring when reached by keyboard.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onTap,
    required this.child,
    required this.ring,
    this.shape = const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Corner.tag))),
    this.color = Colors.transparent,
    this.ringOutside = false,
  });

  final VoidCallback? onTap;
  final Widget child;
  final Color ring;
  final OutlinedBorder shape;
  final Color color;

  /// For rows whose text runs to their edge, so the ring clears the letters.
  final bool ringOutside;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final byKeyboard = _focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return Material(
      color: widget.color,
      shape: widget.shape,
      child: InkWell(
        customBorder: widget.shape,
        focusColor: Colors.transparent,
        onFocusChange: (focused) => setState(() => _focused = focused),
        onTap: widget.onTap,
        child: CustomPaint(
          foregroundPainter:
              byKeyboard ? _Ring(widget.shape, widget.ring, widget.ringOutside) : null,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Drawn just inside the edge, so it shows even when it has the page's colour.
class _Ring extends CustomPainter {
  const _Ring(this.shape, this.color, this.outside);

  final OutlinedBorder shape;
  final Color color;
  final bool outside;

  @override
  void paint(Canvas canvas, Size size) => shape
      .copyWith(side: BorderSide(color: color, width: 3))
      .paint(canvas, (Offset.zero & size).inflate(outside ? 5 : -3));

  @override
  bool shouldRepaint(_Ring old) =>
      old.shape != shape || old.color != color || old.outside != outside;
}

/// A name and its value on one ruled row.
class FactRow extends StatelessWidget {
  const FactRow(this.name, this.value, {super.key, this.trailing});

  /// Shared with the chart of quiet hours, so both line up on one page.
  static const nameWidth = 120.0;

  final String name;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final label = Text(name, style: AppType.small.copyWith(color: p.soft));
    final fact = Text(value, style: AppType.strong);
    // Large text needs the whole width.
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.line))),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            if (!stacked) ...[
              SizedBox(width: nameWidth, child: label),
              const SizedBox(width: Space.x3),
            ],
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.x4),
                child: stacked
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [label, fact],
                      )
                    : fact,
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Rebuilds every few seconds so countdowns stay correct.
class Ticking extends StatefulWidget {
  const Ticking({super.key, required this.builder});

  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  State<Ticking> createState() => _TickingState();
}

class _TickingState extends State<Ticking> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer =
        Timer.periodic(const Duration(seconds: 10), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, AppScope.of(context).repository.now());
}

void showNote(BuildContext context, String message, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      action: action,
      persist: false,
      duration: Duration(seconds: action == null ? 3 : 5),
    ));
}
