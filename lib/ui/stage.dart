import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/app_state.dart';
import '../core/demo_repository.dart';
import '../core/links.dart';
import '../core/models.dart';
import '../core/strings.dart';
import 'theme.dart';
import 'widgets/shapes.dart';

/// On a phone this is just the app. On a wide screen it shows the app at phone
/// size, with controls that play the counter staff beside it.
class Stage extends StatelessWidget {
  const Stage({super.key, required this.child});

  final Widget child;

  static const _phone = Size(390, 844);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    if (screen.width < 700 || screen.height < 480) return child;

    final height = (screen.height - 48).clamp(420.0, _phone.height);
    // A tablet keyboard first covers the space below the phone frame.
    final below = (screen.height - height) / 2 + 10;
    final keyboard =
        (media.viewInsets.bottom - below).clamp(0.0, height - 20);
    final phone = Container(
      width: _phone.width + 20,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF05061C),
        borderRadius: BorderRadius.circular(48),
      ),
      padding: const EdgeInsets.all(10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(38),
        child: MediaQuery(
          data: media.copyWith(
            size: Size(_phone.width, height - 20),
            padding: const EdgeInsets.only(top: 14),
            viewPadding: const EdgeInsets.only(top: 14),
            viewInsets: EdgeInsets.only(bottom: keyboard),
          ),
          child: child,
        ),
      ),
    );

    return Theme(
      data: buildTheme(Brightness.light),
      child: Material(
        color: Brand.yellow,
        child: Center(
          child: SizedBox(
            width: 1080,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.x8),
              child: Row(
                children: [
                  if (screen.width >= 860) ...[
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                              vertical: Space.x6),
                          child: const _StagePanel(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 56),
                  ] else
                    const Spacer(),
                  // Theme above is for the panel; the app keeps its own.
                  Theme(data: Theme.of(context), child: phone),
                  if (screen.width < 860) const Spacer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StagePanel extends StatefulWidget {
  const _StagePanel();

  @override
  State<_StagePanel> createState() => _StagePanelState();
}

class _StagePanelState extends State<_StagePanel> {
  String? _note;

  void _record(AppState state, DemoRepository demo, Strings s) {
    // Deliver whatever the visitor is watching for, or surprise them.
    final waiting = state.savedNumbers
        .where((n) => state.isLoaded(n) && state.savedView(n) == null)
        .firstOrNull;
    final number = waiting ??
        'SPXMY05${DateTime.now().millisecondsSinceEpoch % 10000000}B';
    if (waiting == null) state.save(number);
    // Let the app start following the number before it arrives.
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      final id = demo.staffRecordParcel(number);
      setState(() => _note = s.arrived(id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = Strings.of(context);
    final repository = state.repository;
    const ink = TextStyle(color: Brand.navy);
    final button = OutlinedButton.styleFrom(
      foregroundColor: Brand.navy,
    ).copyWith(
        side: focusRing(
            Brand.navy, const BorderSide(color: Brand.navy, width: 1.5)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const BrandMark(size: 72, color: Brand.navy),
        const SizedBox(height: Space.x6),
        Text('UKM EziParcel', style: AppType.display.merge(ink)),
        const SizedBox(height: Space.x3),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(s.stageBody, style: AppType.body.merge(ink)),
        ),
        if (repository is DemoRepository) ...[
          const SizedBox(height: Space.section),
          Text(s.stageStaff, style: AppType.title.merge(ink)),
          const SizedBox(height: Space.x1),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Text(s.stageStaffBody, style: AppType.small.merge(ink)),
          ),
          const SizedBox(height: Space.x4),
          StreamBuilder<CounterHours?>(
            stream: repository.watchCounter(),
            builder: (context, _) => Wrap(
              spacing: Space.x2,
              runSpacing: Space.x2,
              children: [
                OutlinedButton(
                  style: button,
                  onPressed: () => _record(state, repository, s),
                  child: Text(s.staffRecord),
                ),
                OutlinedButton(
                  style: button,
                  onPressed: () {
                    final id = repository.staffHandOver();
                    setState(() => _note =
                        id == null ? s.nothingBooked : s.collectedEvent(id));
                  },
                  child: Text(s.staffHandOver),
                ),
                OutlinedButton(
                  style: button,
                  onPressed: () => setState(() {
                    repository.staffToggleCounter();
                    _note = null;
                  }),
                  child: Text(
                      repository.counterOpen ? s.staffClose : s.staffOpen),
                ),
                OutlinedButton(
                  style: button,
                  onPressed: () => setState(() {
                    repository.staffAnnounce();
                    _note = null;
                  }),
                  child: Text(s.staffAnnounce),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Semantics(
                liveRegion: true,
                child: Text(_note ?? '', style: AppType.strong.merge(ink)),
              ),
            ),
          ),
        ],
        if (Links.app.isNotEmpty) ...[
          const SizedBox(height: Space.x6),
          Row(
            children: [
              QrImageView(
                data: Links.app,
                size: 112,
                padding: EdgeInsets.zero,
                eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square, color: Brand.navy),
                dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Brand.navy),
              ),
              const SizedBox(width: Space.x4),
              Expanded(
                child:
                    Text(s.openOnPhone, style: AppType.strong.merge(ink)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
