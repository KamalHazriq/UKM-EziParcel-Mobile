import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/parcel_photo.dart';
import '../widgets/parcel_slip.dart';
import '../widgets/shapes.dart';
import 'booking_page.dart';
import 'counter_view_page.dart';

/// One parcel. The field at the top takes the colour of its status.
class ParcelPage extends StatefulWidget {
  const ParcelPage({super.key, required this.trackingNo});

  final String trackingNo;

  @override
  State<ParcelPage> createState() => _ParcelPageState();
}

class _ParcelPageState extends State<ParcelPage> {
  bool _working = false;

  Future<void> _chooseTime(ParcelView view) async {
    final booking = await Navigator.of(context).push(
      MaterialPageRoute<Appointment>(
        builder: (_) => BookingPage(parcel: view.parcel, current: view.appointment),
      ),
    );
    if (booking == null || !mounted) return;
    HapticFeedback.mediumImpact();
    final state = AppScope.read(context);
    final s = Strings(state.isEnglish);
    showNote(context, s.booked(s.time(booking.at(state.repository.now()))));
  }

  Future<void> _cancel(ParcelView view) async {
    final state = AppScope.read(context);
    final s = Strings(state.isEnglish);
    final booking = view.appointment!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title:
            Text(s.cancelQuestion(s.time(booking.at(state.repository.now())))),
        content: Text(s.cancelBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.keepBooking),
          ),
          TextButton(
            style: TextButton.styleFrom(
                foregroundColor: Palette.of(context).alert),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.cancelBooking),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _working = true);
    try {
      await state.cancel(view.parcel, booking);
      if (mounted) showNote(context, s.cancelled);
    } on BookingException catch (error) {
      if (mounted) showNote(context, s.problem(error.problem));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _toggleSaved() {
    final state = AppScope.read(context);
    final s = Strings(state.isEnglish);
    if (state.isSaved(widget.trackingNo)) {
      state.remove(widget.trackingNo);
      showNote(context, s.removed,
          action: SnackBarAction(
              label: s.undo, onPressed: () => state.save(widget.trackingNo)));
    } else {
      state.save(widget.trackingNo);
      showNote(context, s.savedToList);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Watch<ParcelView?>(
      stream: (repository) => repository.watchParcel(widget.trackingNo),
      loading: Scaffold(
        appBar: AppBar(backgroundColor: Colors.transparent),
        body: const Center(child: CircularProgressIndicator()),
      ),
      builder: (context, view) => view == null
          ? Scaffold(
              appBar: AppBar(backgroundColor: Colors.transparent),
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: StateMessage(
                    title: widget.trackingNo, body: s.parcelGone),
              ),
            )
          : _page(context, view, s),
    );
  }

  Widget _page(BuildContext context, ParcelView view, Strings s) {
    final p = Palette.of(context);
    final field = fieldFor(p, view.phase);
    final light = ThemeData.estimateBrightnessForColor(field.ground) ==
        Brightness.light;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Scaffold(
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            _hero(context, view, field, s),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: _details(context, view, s, p),
            ),
          ],
        ),
        bottomNavigationBar: _action(view, s, p),
      ),
    );
  }

  Widget _hero(
      BuildContext context, ParcelView view, Field field, Strings s) {
    final saved = AppScope.of(context).isSaved(widget.trackingNo);
    final booking = view.appointment;
    return SweepField(
      color: field.ground,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Transform.translate(
                offset: const Offset(-12, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: s.back,
                      color: field.ink,
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const Spacer(),
                    Transform.translate(
                      offset: const Offset(24, 0),
                      child: IconButton(
                        tooltip: saved ? s.removeFromList : s.saveToList,
                        color: field.ink,
                        onPressed: _toggleSaved,
                        icon: Icon(
                            saved ? Icons.bookmark : Icons.bookmark_outline),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(s.phase(view.phase),
                  style: AppType.title.copyWith(color: field.ink)),
              Semantics(
                header: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    view.parcel.id,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 116,
                      height: 1.04,
                      letterSpacing: -3,
                      fontWeight: FontWeight.w800,
                      color: field.ink,
                    ),
                  ),
                ),
              ),
              if (booking != null)
                Ticking(builder: (context, now) {
                  final at = booking.at(now);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.time(at),
                          style: AppType.title
                              .copyWith(fontSize: 32, color: field.ink)),
                      Text(s.bookingCountdown(at, now),
                          style: AppType.body.copyWith(color: field.soft)),
                    ],
                  );
                }),
              const SizedBox(height: 22),
              ProgressRibbon(
                reached: view.phase.index + 1,
                labels: [s.stepRecorded, s.stepBooked, s.stepCollected],
                ink: field.ink,
                soft: field.soft,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _details(
      BuildContext context, ParcelView view, Strings s, Palette p) {
    final state = AppScope.of(context);
    final parcel = view.parcel;
    final booking = view.appointment;
    final mine = booking != null && state.isMyBooking(booking);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (view.missedBooking) ...[
          Text(s.missedBooking, style: AppType.body),
          const SizedBox(height: 20),
        ],
        if (booking != null) ...[
          if (mine)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _working ? null : () => _chooseTime(view),
                    child: Text(s.changeTime),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: p.alert,
                        padding: const EdgeInsets.symmetric(horizontal: 8)),
                    onPressed: _working ? null : () => _cancel(view),
                    child: Text(s.cancelBooking, textAlign: TextAlign.center),
                  ),
                ),
              ],
            )
          else
            Text(s.bookedElsewhere,
                style: AppType.small.copyWith(color: p.soft)),
          const SizedBox(height: 20),
        ],
        if (parcel.photo.isNotEmpty) ...[
          AspectRatio(
            aspectRatio: 16 / 10,
            child: ClipPath(
              clipper: const ShapeBorderClipper(shape: SlipBorder()),
              child: ParcelPhoto(parcel: parcel),
            ),
          ),
          const SizedBox(height: 8),
        ],
        FactRow(
          s.trackingShort,
          parcel.trackingNo,
          trailing: IconButton(
            tooltip: s.copy,
            onPressed: () async {
              try {
                await Clipboard.setData(ClipboardData(text: parcel.trackingNo));
                if (context.mounted) showNote(context, s.copied);
              } catch (_) {
                // Some browsers refuse; the number is still selectable text.
              }
            },
            icon: Icon(Icons.copy, size: 20, color: p.soft),
          ),
        ),
        FactRow(s.recipient, parcel.name),
        if (booking != null && booking.collector.isNotEmpty)
          FactRow(s.collector, booking.collector),
        if (parcel.location.isNotEmpty) FactRow(s.shelf, parcel.location),
        if (parcel.recordedAt case final recorded?)
          FactRow(s.recorded, s.dayAndTime(recorded, state.repository.now())),
        if (parcel.staff.isNotEmpty) FactRow(s.staff, parcel.staff),
      ],
    );
  }

  Widget? _action(ParcelView view, Strings s, Palette p) {
    final button = switch (view.phase) {
      ParcelPhase.ready => FilledButton(
          onPressed: _working ? null : () => _chooseTime(view),
          child: Text(s.chooseTime),
        ),
      ParcelPhase.booked => FilledButton(
          onPressed: () {
            ScaffoldMessenger.of(context).clearSnackBars();
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => CounterViewPage(view: view),
              ),
            );
          },
          child: Text(s.showAtCounter),
        ),
      ParcelPhase.collected => null,
    };
    if (button == null) return null;
    return ActionBar(child: button);
  }
}

/// Holds the main button of a page within reach of a thumb.
class ActionBar extends StatelessWidget {
  const ActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.ground,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}
