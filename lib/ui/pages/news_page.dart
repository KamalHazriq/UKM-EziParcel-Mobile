import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Announcements from counter staff, newest first.
class NewsPage extends StatefulWidget {
  const NewsPage({super.key});

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  /// Kept while the page is open, so marks do not vanish as you look at them.
  final Set<String> _unread = {};

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = Strings.of(context);
    if (state.unreadCount > 0) {
      _unread.addAll(state.announcements.where(state.isUnread).map((a) => a.docId));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) state.markAnnouncementsSeen();
      });
    }
    return SafeArea(
      bottom: false,
      child: Watch<List<Announcement>>(
        stream: (repository) => repository.watchAnnouncements(),
        loading: const Center(child: CircularProgressIndicator()),
        builder: (context, posts) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: [
            Semantics(
                header: true, child: Text(s.tabNews, style: AppType.heading)),
            const SizedBox(height: 8),
            if (posts.isEmpty)
              StateMessage(title: s.noNewsTitle, body: s.noNewsBody),
            for (final post in posts)
              _Post(
                key: ValueKey(post.docId),
                post: post,
                unread: _unread.contains(post.docId),
                when: s.dayAndTime(post.postedAt, state.repository.now()),
              ),
          ],
        ),
      ),
    );
  }
}

class _Post extends StatelessWidget {
  const _Post({
    super.key,
    required this.post,
    required this.unread,
    required this.when,
  });

  final Announcement post;
  final bool unread;
  final String when;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final p = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.line))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(when, style: AppType.small.copyWith(color: p.soft)),
                if (unread)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.ready.ground,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      child: Text(s.unread,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: p.ready.ink)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(post.title, style: AppType.title.copyWith(fontSize: 22)),
            const SizedBox(height: 6),
            Text(post.body, style: AppType.body),
            const SizedBox(height: 8),
            Text(post.author, style: AppType.small.copyWith(color: p.soft)),
          ],
        ),
      ),
    );
  }
}
