import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_state.dart';
import '../../core/demo_repository.dart';
import '../../core/models.dart';
import '../../core/strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/parcel_slip.dart';
import '../widgets/shapes.dart';
import 'parcel_page.dart';

/// Look up a tracking number, and see the parcels this device knows about.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onOpenCounter, required this.onOpenNews});

  final VoidCallback onOpenCounter;
  final VoidCallback onOpenNews;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _field = TextEditingController();
  final _focus = FocusNode();
  bool _checking = false;
  String? _error;
  String? _missing;

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final s = Strings(AppScope.read(context).isEnglish);
    final number = normaliseTracking(_field.text);
    if (number.isEmpty) {
      setState(() {
        _error = s.trackingEmpty;
        _missing = null;
      });
      _focus.requestFocus();
      return;
    }
    _focus.unfocus();
    setState(() {
      _checking = true;
      _error = null;
      _missing = null;
    });
    final state = AppScope.read(context);
    try {
      final view = await state.repository
          .watchParcel(number)
          .first
          .timeout(const Duration(seconds: 12));
      if (!mounted) return;
      if (view == null) {
        setState(() => _missing = number);
      } else {
        state.save(view.parcel.trackingNo);
        _field.clear();
        _open(view.parcel.trackingNo);
      }
    } catch (_) {
      if (mounted) setState(() => _error = s.loadFailedBody);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _open(String trackingNo) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ParcelPage(trackingNo: trackingNo),
        ),
      );

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty || !mounted) return;
    setState(() {
      _field.text = normaliseTracking(text);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = Strings.of(context);
    final p = Palette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header(state, s, p)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                Space.page, Space.x6, Space.page, 0),
            sliver: SliverToBoxAdapter(
              child: Headline(s.myParcels),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                Space.page, Space.x3, Space.page, 0),
            sliver: SliverToBoxAdapter(child: _savedParcels(state, s)),
          ),
          if (state.announcements.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                  Space.page, Space.x8, Space.page, Space.x8),
              sliver: SliverToBoxAdapter(
                child: _latestNews(state, s, p),
              ),
            ),
        ],
      ),
    );
  }

  Widget _header(AppState state, Strings s, Palette p) {
    final note = AppType.small.copyWith(color: const Color(0xFFC5C8F2));
    return ColoredBox(
      color: Brand.navy,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              Space.page, Space.x3, Space.page, Space.x6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const BrandMark(size: 24, color: Colors.white),
                  const SizedBox(width: Space.x2),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('UKM EziParcel',
                          style: AppType.strong.copyWith(
                              fontWeight: FontWeight.w800,
                              color: Colors.white)),
                    ),
                  ),
                  const SizedBox(width: Space.x3),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 190),
                    child: _CounterChip(onTap: widget.onOpenCounter),
                  ),
                ],
              ),
              const SizedBox(height: Space.x6),
              Headline.page(s.homeQuestion, color: Colors.white),
              const SizedBox(height: Space.x4),
              Labelled(
                s.trackingLabel,
                color: Colors.white,
                child: TextField(
                  controller: _field,
                  focusNode: _focus,
                  textInputAction: TextInputAction.search,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  enableSuggestions: false,
                  onSubmitted: (_) => _check(),
                  onChanged: (_) {
                    if (_error != null || _missing != null) {
                      setState(() => _error = _missing = null);
                    }
                  },
                  style: AppType.lead.copyWith(color: Brand.navy),
                  decoration: InputDecoration(
                    hintText: s.trackingExample,
                    hintStyle: AppType.lead.copyWith(
                        fontWeight: FontWeight.w400, color: Palette.light.soft),
                    fillColor: Colors.white,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(Corner.control),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(Corner.control),
                      borderSide:
                          const BorderSide(color: Brand.yellow, width: 3),
                    ),
                    // Browsers ask for permission before a page reads the
                    // clipboard; long-press paste works there without asking.
                    suffixIcon: kIsWeb
                        ? null
                        : IconButton(
                            tooltip: s.paste,
                            onPressed: _paste,
                            style: iconOn(Brand.navy),
                            icon: const Icon(Icons.content_paste),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: Space.x3),
              FilledButton(
                onPressed: _checking ? null : _check,
                style: FilledButton.styleFrom(
                  backgroundColor: Brand.yellow,
                  foregroundColor: Brand.navy,
                  disabledBackgroundColor: Brand.yellow,
                  disabledForegroundColor: Brand.navy,
                ).copyWith(side: focusRing(Colors.white)),
                child: _checking
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(
                            strokeWidth: 3, color: Brand.navy),
                      )
                    : Text(s.check),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: _feedback(state, s, note),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _feedback(AppState state, Strings s, TextStyle note) {
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.only(top: Space.x3),
        child: Semantics(
          liveRegion: true,
          child: Text(_error!,
              style: AppType.strong.copyWith(color: Brand.yellow)),
        ),
      );
    }
    final missing = _missing;
    if (missing != null) {
      return Padding(
        padding: const EdgeInsets.only(top: Space.x4),
        child: Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.notRecorded(missing),
                  style: AppType.strong.copyWith(color: Colors.white)),
              const SizedBox(height: Space.x1),
              Text(s.notRecordedBody, style: note),
              const SizedBox(height: Space.x3),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                ).copyWith(
                    side: focusRing(Brand.yellow,
                        const BorderSide(color: Colors.white54, width: 1.5))),
                onPressed: () {
                  state.save(missing);
                  _field.clear();
                  setState(() => _missing = null);
                },
                child: Text(s.watch),
              ),
            ],
          ),
        ),
      );
    }
    if (!state.repository.isDemo) return const SizedBox(width: double.infinity);
    return Padding(
      padding: const EdgeInsets.only(top: Space.x2),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(s.tryDemoNumber, style: note),
          TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: Space.x2),
              ).copyWith(side: focusRing(Brand.yellow)),
              onPressed: () {
                _field.text = DemoRepository.sampleTracking;
                _check();
              },
              child: Text(
                DemoRepository.sampleTracking,
                style: AppType.label.copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: Colors.white70,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _savedParcels(AppState state, Strings s) {
    final numbers = state.savedNumbers;
    if (numbers.isEmpty) {
      return StateMessage(title: s.noSavedTitle, body: s.noSavedBody);
    }
    // What needs you first, what is finished last.
    int rank(String number) => switch (state.savedView(number)?.phase) {
          ParcelPhase.ready => 0,
          ParcelPhase.booked => 1,
          null => 2,
          ParcelPhase.collected => 3,
        };
    final ordered = [...numbers]..sort((a, b) {
        final byRank = rank(a).compareTo(rank(b));
        return byRank != 0
            ? byRank
            : numbers.indexOf(a).compareTo(numbers.indexOf(b));
      });
    return Ticking(
      builder: (context, now) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final number in ordered)
            Padding(
              key: ValueKey(number),
              padding: const EdgeInsets.only(bottom: Space.x2),
              child: switch (state.savedView(number)) {
                final view? => ParcelSlip(
                    view: view, now: now, onTap: () => _open(number)),
                null => PendingSlip(
                    trackingNo: number, loaded: state.isLoaded(number)),
              },
            ),
        ],
      ),
    );
  }

  Widget _latestNews(AppState state, Strings s, Palette p) {
    final post = state.announcements.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Headline(s.latestNews),
        const SizedBox(height: Space.x1),
        Pressable(
          ring: p.ink,
          ringOutside: true,
          onTap: widget.onOpenNews,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.x2),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(post.title, style: AppType.strong),
                      Text(
                        s.dayAndTime(post.postedAt, state.repository.now()),
                        style: AppType.small.copyWith(color: p.soft),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: p.soft),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Whether the counter is open right now, always in view.
class _CounterChip extends StatelessWidget {
  const _CounterChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Watch<CounterHours?>(
      stream: (repository) => repository.watchCounter(),
      loading: const SizedBox(height: 48),
      builder: (context, hours) => Ticking(builder: (context, now) {
        final counter = hours?.stateAt(now) ?? CounterState.unknown;
        final (color, label) = switch (counter) {
          CounterState.open => (Brand.green, s.counterOpen),
          CounterState.unknown => (const Color(0xFF3A3F9E), s.counterUnknown),
          _ => (Brand.red, s.counterClosed),
        };
        return Semantics(
          button: true,
          label: '${s.tabCounter}: $label',
          excludeSemantics: true,
          child: Pressable(
            onTap: onTap,
            ring: Brand.yellow,
            shape: const StadiumBorder(),
            child: SizedBox(
              height: 48,
              child: Center(
                widthFactor: 1,
                child: DecoratedBox(
                  decoration:
                      ShapeDecoration(color: color, shape: const StadiumBorder()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: Space.x3, vertical: Space.x2),
                    child: Text('${s.tabCounter} ${label.toLowerCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textScaler: MediaQuery.textScalerOf(context)
                            .clamp(maxScaleFactor: 1.3),
                        style: AppType.label.copyWith(color: Colors.white)),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
