import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/models.dart';
import '../ui/widgets/common.dart' show Watch;
import 'classic_settings_button.dart';

class PengumumanPage extends StatelessWidget {
  const PengumumanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1282),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: const [ClassicSettingsButton()],
        title: const Row(
          children: [
            Image(
                image: AssetImage('images/logo4.png'),
                width: 200,
                height: 200,
              ),
          ],
        ),
      ),
      body: Container(
        color: const Color(0xFFECEDDA),
        child: const Column(
          children: [
            Padding(
              padding: EdgeInsets.only(top: 50.0, bottom: 10.0),
              child: Center(
                child: Text(
                  'PENGUMUMAN',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            Expanded(
              child: PengumumanList(),
            ),
          ],
        ),
      ),
    );
  }
}

class PengumumanList extends StatelessWidget {
  const PengumumanList({super.key});

  @override
  Widget build(BuildContext context) {
    return Watch<List<Announcement>>(
      stream: (repository) => repository.watchAnnouncements(),
      builder: (context, posts) {
        if (posts.isEmpty) {
          return const Center(child: Text('No announcements available'));
        }

        return ListView.builder(
          itemCount: posts.length,
          itemBuilder: (context, index) {
            final post = posts[index];
            return AnnouncementCard(
              title: post.title,
              author: post.author,
              content: post.body,
              timestamp: post.postedAt,
            );
          },
        );
      },
    );
  }
}

class AnnouncementCard extends StatelessWidget {
  final String title;
  final String author;
  final String content;
  final DateTime timestamp;

  const AnnouncementCard({
    required this.title,
    required this.author,
    required this.content,
    required this.timestamp,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final formattedTimestamp = DateFormat('dd-MM-yyyy HH:mm').format(timestamp.toLocal());

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Card(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                author,
                style: const TextStyle(
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                content,
                style: const TextStyle(
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Dimuat naik pada: $formattedTimestamp',
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

