import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/shapes.dart';
import 'parcel_page.dart';

/// Pick a 15 minute slot and who is collecting. Pops with the booking.
class BookingPage extends StatefulWidget {
  const BookingPage({super.key, required this.parcel, this.current});

  final Parcel parcel;

  /// The booking being moved, if there is one.
  final Appointment? current;

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  late final _name = TextEditingController(
      text: _byProxy ? widget.current!.collector : '');
  late bool _proxy = _byProxy;
  final _nameFocus = FocusNode();
  late String? _time = widget.current?.time;
  String? _nameError;
  bool _saving = false;

  bool get _byProxy =>
      widget.current != null &&
      widget.current!.collector.isNotEmpty &&
      widget.current!.collector != widget.parcel.name;

  bool _isCurrent(PickupSlot slot) =>
      toClock(slot.time) == widget.current?.time;

  /// The student's own time stays available when the slot is full, so they can
  /// change only who collects.
  bool _isOpen(PickupSlot slot) => !slot.isFull || _isCurrent(slot);

  // Staff see this name in their list, so it is never left empty.
  String get _collectorName =>
      _proxy ? _name.text.trim().toUpperCase() : widget.parcel.name;

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _save(PickupSlot slot) async {
    final state = AppScope.read(context);
    final s = Strings(state.isEnglish);
    if (_collectorName.isEmpty && _proxy) {
      setState(() => _nameError = s.collectorMissing);
      _nameFocus.requestFocus();
      return;
    }
    setState(() => _saving = true);
    try {
      final booking = await state.book(
        widget.parcel,
        slot,
        collector: _collectorName,
        replacing: widget.current,
      );
      if (mounted) Navigator.pop(context, booking);
    } on BookingException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        if (error.problem == BookingProblem.slotTaken) _time = null;
      });
      showNote(context, s.problem(error.problem));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final p = Palette.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: p.ground,
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.ink,
      ),
      body: Watch<List<PickupSlot>>(
        stream: (repository) => repository.watchSlots(),
        builder: (context, slots) => Ticking(
          builder: (context, now) {
            final upcoming = [
              for (final slot in slots)
                if (slot.time.isAfter(now)) slot
            ];
            final chosen = upcoming
                .where((x) => toClock(x.time) == _time && _isOpen(x))
                .firstOrNull;
            final unchanged = chosen != null &&
                _isCurrent(chosen) &&
                _collectorName == widget.current?.collector;
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                        Space.page, 0, Space.page, Space.x8),
                    children: [
                      Headline.page(s.chooseTime),
                      const SizedBox(height: Space.x1),
                      Text('${widget.parcel.id}, ${s.dayName(now)}',
                          style: AppType.body.copyWith(color: p.soft)),
                      if (!upcoming.any(_isOpen))
                        StateMessage(title: s.noSlotsTitle, body: s.noSlotsBody)
                      else ...[
                        ..._groups(upcoming, s, p),
                        const SizedBox(height: Space.section),
                        ..._collector(s, p),
                      ],
                    ],
                  ),
                ),
                if (upcoming.any(_isOpen))
                  ActionBar(
                    child: FilledButton(
                      onPressed: chosen == null || unchanged || _saving
                          ? null
                          : () => _save(chosen),
                      child: _saving
                          ? const SizedBox.square(
                              dimension: 24,
                              child: CircularProgressIndicator(strokeWidth: 3))
                          : Text(chosen == null
                              ? s.pickATime
                              : widget.current == null
                                  ? s.bookAt(s.time(chosen.time))
                                  : _isCurrent(chosen)
                                      ? s.saveChanges
                                      : s.moveTo(s.time(chosen.time))),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _groups(List<PickupSlot> slots, Strings s, Palette p) {
    final parts = [
      (s.morning, slots.where((x) => x.time.hour < 12)),
      (s.midday, slots.where((x) => x.time.hour >= 12 && x.time.hour < 14)),
      (s.afternoon, slots.where((x) => x.time.hour >= 14 && x.time.hour < 19)),
      (s.evening, slots.where((x) => x.time.hour >= 19)),
    ];
    return [
      for (final (name, group) in parts)
        if (group.isNotEmpty) ...[
          const SizedBox(height: Space.x6),
          Text(name, style: AppType.strong),
          const SizedBox(height: Space.x2),
          LayoutBuilder(builder: (context, box) {
            const gap = Space.x2;
            final columns = (box.maxWidth / 112).floor().clamp(2, 6);
            final width = (box.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final slot in group)
                  SizedBox(width: width, child: _slot(slot, s, p)),
              ],
            );
          }),
        ],
    ];
  }

  Widget _slot(PickupSlot slot, Strings s, Palette p) {
    final clock = toClock(slot.time);
    final open = _isOpen(slot);
    final selected = clock == _time && open;
    final enabled = open && !_saving;
    final ink = selected
        ? p.booked.ink
        : enabled
            ? p.ink
            : p.soft;
    final status = _isCurrent(slot)
        ? s.yourTime
        : slot.isFull
            ? s.full
            : s.free(slot.free);
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: '${s.time(slot.time)}, $status',
      excludeSemantics: true,
      // Free times are outlined like every other button; full ones lie flat.
      child: Pressable(
        color: selected
            ? p.booked.ground
            : enabled
                ? p.ground
                : p.fill,
        ring: ink,
        shape: SlipBorder(
          radius: Corner.control,
          cut: selected ? Space.page : Space.x3,
          side: selected || !enabled
              ? BorderSide.none
              : BorderSide(color: p.edge, width: 1.5),
        ),
        onTap: enabled ? () => setState(() => _time = clock) : null,
        child: Padding(
          padding: const EdgeInsets.all(Space.x3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.time(slot.time).split(' ').first,
                style: AppType.lead.copyWith(
                  fontWeight: enabled ? null : FontWeight.w400,
                  color: ink,
                  decoration: open ? null : TextDecoration.lineThrough,
                ),
              ),
              Text(status,
                  style: AppType.small.copyWith(
                      color: selected ? p.booked.soft : p.soft)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _collector(Strings s, Palette p) => [
        Headline(s.whoCollects),
        const SizedBox(height: Space.x3),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          expandedInsets: EdgeInsets.zero,
          style: segmentStyle(p),
          segments: [
            ButtonSegment(value: false, label: Text(s.myself)),
            ButtonSegment(value: true, label: Text(s.someoneElse)),
          ],
          selected: {_proxy},
          onSelectionChanged: _saving
              ? null
              : (value) => setState(() {
                    _proxy = value.first;
                    _nameError = null;
                  }),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: !_proxy
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: Space.x4),
                  child: Labelled(
                    s.collectorName,
                    color: p.ink,
                    child: TextField(
                      controller: _name,
                      focusNode: _nameFocus,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.words,
                      onChanged: (_) => setState(() => _nameError = null),
                      decoration: InputDecoration(
                        helperText: s.collectorHint,
                        helperMaxLines: 2,
                        errorText: _nameError,
                      ),
                    ),
                  ),
                ),
        ),
      ];
}

/// The two or three way switch used for booking and settings.
ButtonStyle segmentStyle(Palette p) => ButtonStyle(
      // Sets the height, the same 56 as a field: it ignores a minimum size.
      padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: Space.x2, vertical: Space.x4)),
      textStyle: WidgetStatePropertyAll(
          AppType.strong.copyWith(fontFamily: AppType.family)),
      backgroundColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? p.booked.ground : p.ground),
      foregroundColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? p.booked.ink : p.ink),
      // One outline is shared by all parts, so focus tints the part instead.
      overlayColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.focused)
              ? (states.contains(WidgetState.selected) ? p.booked.ink : p.ink)
                  .withValues(alpha: .4)
              : null),
      side: WidgetStatePropertyAll(BorderSide(color: p.edge, width: 1.5)),
      shape: WidgetStatePropertyAll(RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Corner.control))),
    );
