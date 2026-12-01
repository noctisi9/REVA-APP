import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/youtube_id.dart';

class YoutubeVideoInfo {
  const YoutubeVideoInfo({
    required this.url,
    required this.videoId,
    required this.title,
    required this.authorName,
    required this.authorUrl,
    required this.thumbnailUrl,
  });

  final String url;
  final String? videoId;
  final String title;
  final String authorName;
  final String authorUrl;
  final String thumbnailUrl;
}

/// Turns a pasted YouTube link into verified details straight from YouTube,
/// so titles and creator names are never typed (or invented) by hand.
/// Works for public videos only, no API key needed.
class YoutubeOembedService {
  YoutubeOembedService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<YoutubeVideoInfo> fetch(String rawUrl) async {
    final url = rawUrl.trim();
    final uri = Uri.https('www.youtube.com', '/oembed', {
      'url': url,
      'format': 'json',
    });

    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception(
        'Could not read that link. Check that it is a public YouTube video.',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return YoutubeVideoInfo(
      url: url,
      videoId: extractYoutubeId(url),
      title: (data['title'] as String?) ?? '',
      authorName: (data['author_name'] as String?) ?? '',
      authorUrl: (data['author_url'] as String?) ?? '',
      thumbnailUrl: (data['thumbnail_url'] as String?) ?? '',
    );
  }
}
