import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/strings.dart';
import 'pages/counter_page.dart';
import 'pages/home_page.dart';
import 'pages/news_page.dart';
import 'pages/parcel_page.dart';
import 'pages/settings_page.dart';
import 'theme.dart';
import 'widgets/common.dart';

/// The four tabs of the new design.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tab = 0;
  StreamSubscription<ParcelEvent>? _events;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _events ??= AppScope.read(context).events.listen(_onParcelEvent);
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  void _onParcelEvent(ParcelEvent event) {
    if (!mounted) return;
    final s = Strings(AppScope.read(context).isEnglish);
    final parcel = event.view.parcel;
    // Booking and cancelling already say so themselves.
    final message = switch (event.view.phase) {
      ParcelPhase.collected => s.collectedEvent(parcel.id),
      _ when event.previous == null => s.arrived(parcel.id),
      _ => null,
    };
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        persist: false,
        action: SnackBarAction(
          label: s.view,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ParcelPage(trackingNo: parcel.trackingNo),
            ),
          ),
        ),
      ));
  }

  void _go(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _go(0);
      },
      child: Scaffold(
        body: switch (_tab) {
          0 => HomePage(
              onOpenCounter: () => _go(1), onOpenNews: () => _go(2)),
          1 => const CounterPage(),
          2 => const NewsPage(),
          _ => const SettingsPage(),
        },
        bottomNavigationBar: _TabBar(current: _tab, onSelect: _go),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.current, required this.onSelect});

  final int current;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final p = Palette.of(context);
    final unread = AppScope.of(context).unreadCount;
    final tabs = [
      (Icons.inventory_2_outlined, Icons.inventory_2, s.tabParcels),
      (Icons.schedule_outlined, Icons.watch_later, s.tabCounter),
      (Icons.campaign_outlined, Icons.campaign, s.tabNews),
      (Icons.settings_outlined, Icons.settings, s.tabSettings),
    ];
    // All names share one size, as large as lets the longest of them, 89 wide,
    // fit its quarter of the bar.
    final scaler = MediaQuery.textScalerOf(context).clamp(
        maxScaleFactor:
            (MediaQuery.sizeOf(context).width / tabs.length / 89).clamp(0, 1.2));
    return Material(
      color: p.ground,
      shape: Border(top: BorderSide(color: p.line)),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (final (i, (icon, activeIcon, label)) in tabs.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == current,
                    label: i == 2 && unread > 0
                        ? '$label, $unread ${s.unread.toLowerCase()}'
                        : label,
                    excludeSemantics: true,
                    child: Pressable(
                      ring: p.ink,
                      onTap: () => onSelect(i),
                      child: Column(
                        children: [
                          // The active tab hangs from the edge by a piece of
                          // the logo's ribbon.
                          CustomPaint(
                            size: const Size(36, 4),
                            painter:
                                _TabRibbon(i == current ? p.ink : null),
                          ),
                          const SizedBox(height: Space.x2),
                          // A dot: a number this small would not be readable.
                          Badge(
                            isLabelVisible: i == 2 && unread > 0,
                            backgroundColor: p.alert,
                            smallSize: 10,
                            child: Icon(
                              i == current ? activeIcon : icon,
                              size: 24,
                              color: i == current ? p.ink : p.soft,
                            ),
                          ),
                          const SizedBox(height: Space.x1),
                          Text(
                            label,
                            maxLines: 1,
                            textScaler: scaler,
                            style: i == current
                                ? AppType.label.copyWith(color: p.ink)
                                : AppType.small.copyWith(color: p.soft),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabRibbon extends CustomPainter {
  const _TabRibbon(this.color);

  final Color? color;

  @override
  void paint(Canvas canvas, Size size) {
    if (color == null) return;
    canvas.drawPath(
      Path()
        ..lineTo(size.width - size.height, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(size.height, size.height)
        ..close(),
      Paint()..color = color!,
    );
  }

  @override
  bool shouldRepaint(_TabRibbon old) => old.color != color;
}
