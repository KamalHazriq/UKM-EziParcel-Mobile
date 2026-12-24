import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_state.dart';
import '../../core/links.dart';
import '../../core/strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/shapes.dart';
import 'booking_page.dart' show segmentStyle;

/// Design, language, appearance and data source.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, this.showBack = false});

  /// True when opened from the original design, which has no settings tab.
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = Strings.of(context);
    final p = Palette.of(context);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
            Space.page, Space.x6, Space.page, Space.section),
        children: [
          if (showBack)
            Align(
              alignment: Alignment.centerLeft,
              child: Transform.translate(
                offset: const Offset(-12, -8),
                child: IconButton(
                  tooltip: s.back,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                ),
              ),
            ),
          Headline.page(s.tabSettings),
          _Heading(s.designTitle, s.designBody),
          Row(
            children: [
              Expanded(
                child: _DesignChoice(
                  label: s.designNew,
                  selected: state.design == AppDesign.modern,
                  preview: const _NewPreview(),
                  onTap: () => state.setDesign(AppDesign.modern),
                ),
              ),
              const SizedBox(width: Space.x3),
              Expanded(
                child: _DesignChoice(
                  label: s.designOriginal,
                  selected: state.design == AppDesign.classic,
                  preview: const _OriginalPreview(),
                  onTap: () => state.setDesign(AppDesign.classic),
                ),
              ),
            ],
          ),
          _Heading(s.language),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            expandedInsets: EdgeInsets.zero,
            style: segmentStyle(p),
            segments: const [
              ButtonSegment(value: false, label: Text('Bahasa Melayu')),
              ButtonSegment(value: true, label: Text('English')),
            ],
            selected: {state.isEnglish},
            onSelectionChanged: (value) => state.setEnglish(value.first),
          ),
          _Heading(s.appearance),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            expandedInsets: EdgeInsets.zero,
            style: segmentStyle(p),
            segments: [
              ButtonSegment(
                  value: ThemeMode.system, label: Text(s.themeSystem)),
              ButtonSegment(value: ThemeMode.light, label: Text(s.themeLight)),
              ButtonSegment(value: ThemeMode.dark, label: Text(s.themeDark)),
            ],
            selected: {state.themeMode},
            onSelectionChanged: (value) => state.setThemeMode(value.first),
          ),
          if (liveDataAvailable) ...[
            _Heading(s.dataTitle),
            SegmentedButton<DataSource>(
              showSelectedIcon: false,
              expandedInsets: EdgeInsets.zero,
              style: segmentStyle(p),
              segments: [
                ButtonSegment(value: DataSource.demo, label: Text(s.dataDemo)),
                ButtonSegment(
                  value: DataSource.live,
                  label: state.switchingSource
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.5))
                      : Text(s.dataLive),
                ),
              ],
              selected: {state.source},
              onSelectionChanged: state.switchingSource
                  ? null
                  : (value) async {
                      final ok = await state.setSource(value.first);
                      if (!ok && context.mounted) {
                        showNote(context, s.dataFailed);
                      }
                    },
            ),
            const SizedBox(height: Space.x2),
            Text(
              state.source == DataSource.demo ? s.dataDemoBody : s.dataLiveBody,
              style: AppType.small.copyWith(color: p.soft),
            ),
          ] else
            _Heading(s.dataTitle, s.dataDemoBody),
          if (state.repository.isDemo) ...[
            const SizedBox(height: Space.x3),
            OutlinedButton(
              onPressed: () {
                state.resetDemo();
                showNote(context, s.demoReset);
              },
              child: Text(s.resetDemo),
            ),
          ],
          _Heading(s.about, s.aboutBody),
          _LinkRow(s.staffSite, Links.staffSite),
          _LinkRow(s.video, Links.video),
          _LinkRow(s.sourceCode, Links.source),
          FactRow(s.version, Links.version),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, [this.body]);

  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Space.section, bottom: Space.x3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Headline(title),
            if (body != null) ...[
              const SizedBox(height: Space.x1),
              Text(body!,
                  style: AppType.small
                      .copyWith(color: Palette.of(context).soft)),
            ],
          ],
        ),
      );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow(this.label, this.url);

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) => Pressable(
        ring: Palette.of(context).ink,
        ringOutside: true,
        onTap: () async {
          try {
            await launchUrl(Uri.parse(url),
                mode: LaunchMode.externalApplication);
          } catch (_) {
            if (context.mounted) showNote(context, url);
          }
        },
        child: FactRow(
          label,
          Uri.parse(url).host.replaceFirst('www.', ''),
          trailing: Icon(Icons.open_in_new,
              size: 20, color: Palette.of(context).soft),
        ),
      );
}

class _DesignChoice extends StatelessWidget {
  const _DesignChoice({
    required this.label,
    required this.selected,
    required this.preview,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Widget preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        ring: p.ink,
        ringOutside: true,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Corner.slip)),
        child: Column(
          children: [
            Container(
              height: 192,
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Corner.slip),
                border: Border.all(
                  color: selected ? p.ink : p.edge,
                  width: selected ? 3 : 1.5,
                ),
              ),
              child: ClipRRect(
                  borderRadius: BorderRadius.circular(Corner.slip),
                  child: preview),
            ),
            const SizedBox(height: Space.x1),
            SizedBox(
              height: 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: 20,
                    color: selected ? p.ink : p.soft,
                  ),
                  const SizedBox(width: Space.x2),
                  Text(label, style: AppType.strong),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A sketch of the new home screen.
class _NewPreview extends StatelessWidget {
  const _NewPreview();

  @override
  Widget build(BuildContext context) {
    Widget slip(Color color, String id, Color ink) => Container(
          height: 34,
          margin: const EdgeInsets.only(bottom: 5),
          padding: const EdgeInsets.only(left: 8),
          alignment: Alignment.centerLeft,
          decoration: ShapeDecoration(
              color: color, shape: const SlipBorder(radius: 6, cut: 11)),
          child: Text(id,
              textScaler: TextScaler.noScaling,
              style: AppType.strong
                  .copyWith(fontWeight: FontWeight.w800, color: ink)),
        );
    return ColoredBox(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: Brand.navy,
            height: 84,
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrandMark(size: 14, color: Colors.white),
                const Spacer(),
                Container(
                  height: 13,
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(3)),
                ),
                const SizedBox(height: 4),
                Container(
                  height: 13,
                  decoration: BoxDecoration(
                      color: Brand.yellow,
                      borderRadius: BorderRadius.circular(3)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
            child: Column(
              children: [
                slip(Brand.yellow, 'B0142', Brand.navy),
                slip(Brand.navy, 'B0139', Colors.white),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A sketch of the 2024 home screen.
class _OriginalPreview extends StatelessWidget {
  const _OriginalPreview();

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon) => Container(
          height: 30,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(width: 1.5),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Center(child: Icon(icon, size: 17, color: Brand.navy)),
        );
    return ColoredBox(
      color: const Color(0xFFECEDDA),
      child: Column(
        children: [
          Container(height: 24, color: Brand.navy),
          const Spacer(),
          button(Icons.search),
          button(Icons.timer_sharp),
          button(Icons.notifications),
          const Spacer(),
          Container(
            height: 26,
            color: Brand.navy,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.all(4),
            child: Container(
              width: 44,
              decoration: BoxDecoration(
                  color: const Color(0xFFFF3131),
                  borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }
}
