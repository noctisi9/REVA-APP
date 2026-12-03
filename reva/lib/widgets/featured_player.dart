import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../models/content_item.dart';
import '../utils/youtube.dart';

/// A YouTube video that plays on the feed itself, inside the app. It starts
/// on its own (muted, as phones require) once its page is the one on screen,
/// and pauses when the user switches tab or opens another screen.
class FeaturedPlayer extends StatefulWidget {
  const FeaturedPlayer({super.key, required this.item});

  final ContentItem item;

  @override
  State<FeaturedPlayer> createState() => _FeaturedPlayerState();
}

class _FeaturedPlayerState extends State<FeaturedPlayer> {
  YoutubePlayerController? _controller;
  bool _active = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // TickerMode is switched off for a tab that is not showing and for a
    // screen that has another screen on top of it.
    final active = TickerMode.of(context);
    final controller = _controller;
    if (controller == null) {
      final id = youtubeIdOf(widget.item.externalUrl);
      if (id == null) return;
      _controller = YoutubePlayerController.fromVideoId(
        videoId: id,
        autoPlay: active,
        params: const YoutubePlayerParams(
          mute: true,
          origin: 'https://www.youtube-nocookie.com',
          showControls: true,
          showFullscreenButton: true,
          strictRelatedVideos: true,
        ),
      );
    } else if (active != _active) {
      if (active) {
        controller.playVideo();
      } else {
        controller.pauseVideo();
      }
    }
    _active = active;
  }

  @override
  void dispose() {
    _controller?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0x1F4169E1), blurRadius: 14, offset: Offset(0, 3)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: YoutubePlayerScaffold(
          controller: controller,
          aspectRatio: 16 / 9,
          builder: (context, player) => player,
        ),
      ),
    );
  }
}
