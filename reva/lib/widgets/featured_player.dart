import 'package:flutter/material.dart';
import '../models/content_item.dart';
import '../utils/youtube.dart';
import 'youtube_embed.dart';

/// A YouTube video that plays on the feed itself, inside the app. It starts
/// on its own (muted, as phones require) once its page is the one on screen,
/// and pauses when the user switches tab or opens another screen.
class FeaturedPlayer extends StatelessWidget {
  const FeaturedPlayer({super.key, required this.item});

  final ContentItem item;

  @override
  Widget build(BuildContext context) {
    final id = youtubeIdOf(item.externalUrl);
    if (id == null) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0x1F4169E1), blurRadius: 14, offset: Offset(0, 3)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: YoutubeEmbed(videoId: id, mute: true),
      ),
    );
  }
}
