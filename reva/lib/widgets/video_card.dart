import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../models/content_item.dart';
import '../screens/content_detail_screen.dart';
import '../theme/reva_theme.dart';
import '../utils/youtube.dart';

/// The website's video card: a rounded white card with the video's own
/// thumbnail and a white play button, then the title and creator.
class VideoCard extends StatelessWidget {
  const VideoCard({super.key, required this.item});

  final ContentItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: RevaTheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0x124169E1), blurRadius: 12, offset: Offset(0, 2)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ContentDetailScreen(item: item)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VideoThumb(item: item),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: RevaTheme.navy,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.35,
                        ),
                      ),
                      if (item.description.isNotEmpty) ...[
                        const SizedBox(height: 7),
                        Text(
                          item.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: RevaTheme.textSecondary,
                            fontSize: 12,
                            height: 1.6,
                          ),
                        ),
                      ],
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

/// 16:9 thumbnail with the website's darkening layer and play button.
/// Also used at the top of the detail screen.
class VideoThumb extends StatelessWidget {
  const VideoThumb({super.key, required this.item});

  final ContentItem item;

  @override
  Widget build(BuildContext context) {
    final thumbUrl = youtubeThumbOf(item);
    final isVideo = item.type == ContentType.video;

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (thumbUrl != null)
            CachedNetworkImage(
              imageUrl: thumbUrl,
              fit: BoxFit.cover,
              placeholder: (context, url) => const ColoredBox(color: Color(0xFFDCE6F2)),
              errorWidget: (context, url, error) => _fallback(),
            )
          else
            _fallback(),
          if (thumbUrl != null) const ColoredBox(color: Color(0x38000000)),
          if (isVideo)
            Center(
              child: Container(
                width: 58,
                height: 58,
                decoration: const BoxDecoration(
                  color: Color(0xEBFFFFFF),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: Color(0x47000000), blurRadius: 18, offset: Offset(0, 4)),
                  ],
                ),
                child: const Icon(Icons.play_arrow_rounded, color: RevaTheme.primary, size: 36),
              ),
            ),
        ],
      ),
    );
  }

  Widget _fallback() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [RevaTheme.navy, RevaTheme.heroEnd],
        ),
      ),
      child: Center(
        child: item.type == ContentType.video
            ? const SizedBox.shrink()
            : Icon(_iconFor(item.type), color: RevaTheme.snow, size: 40),
      ),
    );
  }

  IconData _iconFor(ContentType type) {
    switch (type) {
      case ContentType.video:
        return Icons.play_circle_outline;
      case ContentType.article:
        return Icons.article_outlined;
      case ContentType.quote:
        return Icons.format_quote;
      case ContentType.externalLink:
        return Icons.open_in_new;
    }
  }
}
