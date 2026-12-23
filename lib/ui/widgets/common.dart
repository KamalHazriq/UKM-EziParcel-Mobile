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
          padding: EdgeInsets.all(40),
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
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppType.strong),
          const SizedBox(height: 4),
          Text(body, style: AppType.body.copyWith(color: p.soft)),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

/// A name and its value on one ruled row.
class FactRow extends StatelessWidget {
  const FactRow(this.name, this.value, {super.key, this.trailing});

  final String name;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.line))),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            SizedBox(
              width: 128,
              child: Text(name, style: AppType.small.copyWith(color: p.soft)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(value, style: AppType.strong),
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
