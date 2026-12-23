import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/strings.dart';
import '../theme.dart';
import 'shapes.dart';

/// The photo staff took when they recorded the parcel.
class ParcelPhoto extends StatefulWidget {
  const ParcelPhoto({super.key, required this.parcel});

  final Parcel parcel;

  @override
  State<ParcelPhoto> createState() => _ParcelPhotoState();
}

class _ParcelPhotoState extends State<ParcelPhoto> {
  late Future<String?> _url = _resolve();

  Future<String?> _resolve() =>
      AppScope.read(context).repository.photoUrl(widget.parcel.photo);

  @override
  void didUpdateWidget(ParcelPhoto old) {
    super.didUpdateWidget(old);
    if (old.parcel.photo != widget.parcel.photo) _url = _resolve();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final p = Palette.of(context);
    if (widget.parcel.photo.startsWith('demo:')) {
      return Semantics(
        label: s.photoOf,
        image: true,
        child: ParcelDrawing(id: widget.parcel.id),
      );
    }
    final unavailable = ColoredBox(
      color: p.fill,
      child: Center(
        child: Text(s.noPhoto, style: AppType.small.copyWith(color: p.soft)),
      ),
    );
    return FutureBuilder<String?>(
      future: _url,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return ColoredBox(color: p.fill);
        }
        final url = snapshot.data;
        if (url == null) return unavailable;
        return Image.network(
          url,
          fit: BoxFit.cover,
          semanticLabel: s.photoOf,
          // Storage buckets rarely allow cross-origin reads, so let the browser
          // draw the photo itself when Flutter cannot fetch it.
          webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
          loadingBuilder: (_, child, progress) =>
              progress == null ? child : ColoredBox(color: p.fill),
          errorBuilder: (_, _, _) => unavailable,
        );
      },
    );
  }
}
