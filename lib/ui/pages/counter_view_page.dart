import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models.dart';
import '../../core/strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// The parcel ID as large as the screen allows, turned sideways so staff can
/// read it across the counter.
class CounterViewPage extends StatelessWidget {
  const CounterViewPage({super.key, required this.view});

  final ParcelView view;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Brand.yellow,
        body: DefaultTextStyle.merge(
          style: const TextStyle(color: Brand.navy),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.all(Space.x2),
                    child: IconButton(
                      tooltip: s.close,
                      style: iconOn(Brand.navy),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.x3),
                    child: RotatedBox(
                      quarterTurns: 1,
                      child: FittedBox(
                        child: Text(
                          view.parcel.id,
                          style: AppType.hero,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      Space.page, Space.x4, Space.page, Space.x6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Headline(s.sayThis),
                      const SizedBox(height: Space.x1),
                      Text(
                        [
                          view.parcel.name,
                          if (view.parcel.location.isNotEmpty)
                            view.parcel.location,
                        ].join('\n'),
                        style: AppType.body,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
