import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/strings.dart';
import '../theme.dart';
import 'common.dart';
import 'shapes.dart';

Field fieldFor(Palette p, ParcelPhase phase) => switch (phase) {
      ParcelPhase.ready => p.ready,
      ParcelPhase.booked => p.booked,
      ParcelPhase.collected => p.collected,
    };

/// One saved parcel. Its colour says what to do about it.
class ParcelSlip extends StatelessWidget {
  const ParcelSlip({
    super.key,
    required this.view,
    required this.now,
    required this.onTap,
  });

  final ParcelView view;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final field = fieldFor(Palette.of(context), view.phase);
    final quiet = view.phase == ParcelPhase.collected;
    final booking = view.appointment;
    final at = booking?.at(now);

    return Pressable(
      color: field.ground,
      shape: const SlipBorder(),
      ring: field.ink,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(Space.x4),
        // The countdown and the tracking number share the last line.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.phase(view.phase),
                      style: AppType.strong.copyWith(color: field.ink)),
                  Text(view.parcel.id,
                      style: (quiet ? AppType.title : AppType.heading)
                          .copyWith(color: field.ink)),
                  const SizedBox(height: Space.x1),
                  Text(view.parcel.trackingNo,
                      style: AppType.small.copyWith(color: field.soft)),
                ],
              ),
            ),
            if (at != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(s.time(at),
                      style: AppType.lead.copyWith(color: field.ink)),
                  const SizedBox(height: Space.x1),
                  Text(s.bookingCountdown(at, now),
                      style: AppType.small.copyWith(color: field.soft)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// A number being watched that staff have not recorded yet.
class PendingSlip extends StatelessWidget {
  const PendingSlip({super.key, required this.trackingNo, required this.loaded});

  final String trackingNo;
  final bool loaded;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final p = Palette.of(context);
    return Material(
      color: p.ground,
      shape: SlipBorder(side: BorderSide(color: p.line, width: 1.5)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            Space.x4, Space.x3, Space.x8, Space.x3),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(loaded ? s.watching : '…',
                      style: AppType.small.copyWith(color: p.soft)),
                  Text(trackingNo, style: AppType.strong),
                ],
              ),
            ),
            IconButton(
              tooltip: s.stopWatching,
              onPressed: () => AppScope.read(context).remove(trackingNo),
              icon: Icon(Icons.close, color: p.soft),
            ),
          ],
        ),
      ),
    );
  }
}
