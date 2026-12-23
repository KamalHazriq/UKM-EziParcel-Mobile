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
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Text(s.myParcels, style: AppType.title),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            sliver: SliverToBoxAdapter(child: _savedParcels(state, s)),
          ),
          if (state.announcements.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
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
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const BrandMark(size: 26, color: Colors.white),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('UKM EziParcel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 190),
                    child: _CounterChip(onTap: widget.onOpenCounter),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              Semantics(
                header: true,
                child: Text(s.homeQuestion,
                    style: AppType.heading.copyWith(color: Colors.white)),
              ),
              const SizedBox(height: 20),
              TextField(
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
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Brand.navy),
                decoration: InputDecoration(
                  hintText: s.trackingLabel,
                  hintStyle: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF55587F)),
                  fillColor: Colors.white,
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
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
                          icon: const Icon(Icons.content_paste,
                              color: Brand.navy),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _checking ? null : _check,
                style: FilledButton.styleFrom(
                  backgroundColor: Brand.yellow,
                  foregroundColor: Brand.navy,
                  disabledBackgroundColor: Brand.yellow,
                  disabledForegroundColor: Brand.navy,
                ),
                child: _checking
                    ? const SizedBox.square(
                        dimension: 22,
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
        padding: const EdgeInsets.only(top: 14),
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
        padding: const EdgeInsets.only(top: 18),
        child: Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.notRecorded(missing),
                  style: AppType.strong.copyWith(color: Colors.white)),
              const SizedBox(height: 4),
              Text(s.notRecordedBody, style: note),
              const SizedBox(height: 14),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54, width: 1.5),
                ),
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
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(s.tryDemoNumber, style: note),
          TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              onPressed: () {
                _field.text = DemoRepository.sampleTracking;
                _check();
              },
              child: const Text(
                DemoRepository.sampleTracking,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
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
              padding: const EdgeInsets.only(bottom: 10),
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
        Text(s.latestNews, style: AppType.title),
        const SizedBox(height: 6),
        InkWell(
          onTap: widget.onOpenNews,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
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
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 48,
              child: Center(
                widthFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    child: Text('${s.tabCounter} ${label.toLowerCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textScaler: MediaQuery.textScalerOf(context)
                            .clamp(maxScaleFactor: 1.3),
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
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
