import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models.dart';
import '../../core/strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/shapes.dart';

/// Is the counter open, and when is it quiet?
class CounterPage extends StatelessWidget {
  const CounterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Watch<CounterHours?>(
        stream: (repository) => repository.watchCounter(),
        loading: const Center(child: CircularProgressIndicator()),
        builder: (context, hours) => Ticking(
          builder: (context, now) {
            final counter = hours?.stateAt(now) ?? CounterState.unknown;
            return ListView(
              padding: EdgeInsets.zero,
              children: [
                _hero(context, s, hours, counter, now),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (hours != null) _hours(s, hours, counter, now),
                      if (counter == CounterState.open ||
                          counter == CounterState.opensLater)
                        _QuietTimes(now: now),
                      const SizedBox(height: 36),
                      Text(s.howItWorks, style: AppType.title),
                      const SizedBox(height: 16),
                      for (final (i, step) in s.steps.indexed)
                        _Step(number: i + 1, title: step.$1, body: step.$2),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _hero(BuildContext context, Strings s, CounterHours? hours,
      CounterState counter, DateTime now) {
    final p = Palette.of(context);
    final field = switch (counter) {
      CounterState.open => p.open,
      CounterState.unknown => p.booked,
      _ => p.closed,
    };
    final (word, detail) = switch (counter) {
      CounterState.open => (
          s.counterOpen,
          s.closesIn(
              s.time(hours!.closes), s.span(hours.closes.difference(now)))
        ),
      CounterState.opensLater => (
          s.counterClosed,
          s.opensIn(s.time(hours!.opens), s.span(hours.opens.difference(now)))
        ),
      CounterState.closed => (
          s.counterClosed,
          s.closedSince(s.time(hours!.closes))
        ),
      CounterState.unknown => (s.counterUnknown, s.noHoursToday),
    };
    return SweepField(
      color: field.ground,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.tabCounter,
                  style: AppType.title.copyWith(color: field.ink)),
              Semantics(
                header: true,
                liveRegion: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    word,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 108,
                      height: 1.05,
                      letterSpacing: -3,
                      fontWeight: FontWeight.w800,
                      color: field.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(detail, style: AppType.strong.copyWith(color: field.ink)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hours(
      Strings s, CounterHours hours, CounterState counter, DateTime now) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
            counter == CounterState.unknown ? s.lastPosted : s.hoursToday,
            style: AppType.title),
        const SizedBox(height: 6),
        FactRow(s.date, s.dayName(hours.day)),
        FactRow(s.hours, s.until(s.time(hours.opens), s.time(hours.closes))),
        if (hours.updatedAt case final updated?)
          FactRow(s.updated, s.dayAndTime(updated, now)),
      ],
    );
  }
}

/// Places left per hour, as one bar for each hour still to come.
class _QuietTimes extends StatelessWidget {
  const _QuietTimes({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final p = Palette.of(context);
    return Watch<List<PickupSlot>>(
      stream: (repository) => repository.watchSlots(),
      loading: const SizedBox.shrink(),
      builder: (context, slots) {
        final free = <int, int>{};
        final total = <int, int>{};
        for (final slot in slots.where((x) => x.time.isAfter(now))) {
          free.update(slot.time.hour, (v) => v + slot.free,
              ifAbsent: () => slot.free);
          total.update(slot.time.hour, (v) => v + slot.total,
              ifAbsent: () => slot.total);
        }
        if (free.isEmpty) return const SizedBox.shrink();
        final most = total.values.reduce((a, b) => a > b ? a : b);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 36),
            Text(s.quietTimes, style: AppType.title),
            const SizedBox(height: 4),
            Text(s.quietTimesBody, style: AppType.small.copyWith(color: p.soft)),
            const SizedBox(height: 14),
            for (final hour in free.keys)
              Semantics(
                label: '${s.time(DateTime(now.year, now.month, now.day, hour))}'
                    ', ${s.free(free[hour]!)}',
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 128,
                        child: Text(
                          s.time(DateTime(now.year, now.month, now.day, hour)),
                          style: AppType.small,
                        ),
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor:
                                (free[hour]! / most).clamp(0.015, 1.0),
                            child: Container(
                              height: 14,
                              decoration: BoxDecoration(
                                color: p.ink,
                                borderRadius: const BorderRadius.horizontal(
                                    right: Radius.circular(4)),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 78,
                        child: Text(
                          free[hour] == 0 ? s.full : s.free(free[hour]!),
                          textAlign: TextAlign.end,
                          style: AppType.small
                              .copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.body});

  final int number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            child: Text('$number',
                style: const TextStyle(
                    fontSize: 34, height: .95, fontWeight: FontWeight.w800)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppType.strong),
                const SizedBox(height: 2),
                Text(body, style: AppType.body.copyWith(color: p.soft)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
