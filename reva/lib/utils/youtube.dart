import '../models/content_item.dart';

/// Pulls the video id out of a YouTube link (watch, youtu.be, live, embed
/// or shorts). Returns null for anything that is not a YouTube video.
String? youtubeIdOf(String? url) {
  if (url == null || url.isEmpty) return null;
  final uri = Uri.tryParse(url);
  if (uri == null) return null;

  final host = uri.host.toLowerCase();
  final segments = uri.pathSegments;

  if (host.contains('youtu.be')) {
    return segments.isNotEmpty ? segments.first : null;
  }

  if (host.contains('youtube.com') || host.contains('youtube-nocookie.com')) {
    final v = uri.queryParameters['v'];
    if (v != null && v.isNotEmpty) return v;
    if (segments.length >= 2 &&
        (segments[0] == 'live' || segments[0] == 'embed' || segments[0] == 'shorts')) {
      return segments[1];
    }
  }
  return null;
}

/// The same thumbnail the website shows on its video cards.
String? youtubeThumbOf(ContentItem item) {
  final id = youtubeIdOf(item.externalUrl);
  if (id == null) return null;
  return 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
}
