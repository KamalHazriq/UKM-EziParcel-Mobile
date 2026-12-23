import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/strings.dart';
import '../theme.dart';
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

    return Material(
      color: field.ground,
      shape: const SlipBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, quiet ? 14 : 16, 18, quiet ? 14 : 18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.phase(view.phase),
                        style: AppType.strong
                            .copyWith(fontSize: 15, color: field.ink)),
                    const SizedBox(height: 2),
                    Text(
                      view.parcel.id,
                      style: TextStyle(
                        fontSize: quiet ? 28 : 46,
                        height: 1.05,
                        letterSpacing: quiet ? -.5 : -1.5,
                        fontWeight: FontWeight.w800,
                        color: field.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(view.parcel.trackingNo,
                        style: AppType.small.copyWith(color: field.soft)),
                  ],
                ),
              ),
              if (at != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const SizedBox(height: 16),
                    Text(s.time(at),
                        style: AppType.strong
                            .copyWith(fontSize: 20, color: field.ink)),
                    Text(s.bookingCountdown(at, now),
                        style: AppType.small.copyWith(color: field.soft)),
                  ],
                ),
            ],
          ),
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
        padding: const EdgeInsets.fromLTRB(18, 12, 30, 12),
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
