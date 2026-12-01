import 'package:cloud_firestore/cloud_firestore.dart';
import 'youtube_id.dart';

enum ContentType { video, article, quote, externalLink }

enum SourceType { self, youtube, external }

enum ContentCategory { discovery, healing }

ContentType contentTypeFromString(String value) =>
    ContentType.values.firstWhere((e) => e.name == value, orElse: () => ContentType.article);

SourceType sourceTypeFromString(String value) =>
    SourceType.values.firstWhere((e) => e.name == value, orElse: () => SourceType.external);

ContentCategory categoryFromString(String value) => ContentCategory.values
    .firstWhere((e) => e.name == value, orElse: () => ContentCategory.discovery);

/// A single piece of REVA content — a video, article, quote, or link.
/// New items appear in the app the moment they're written to Firestore;
/// no app rebuild required.
class ContentItem {
  const ContentItem({
    required this.id,
    required this.title,
    required this.type,
    required this.sourceType,
    required this.category,
    required this.createdAt,
    this.description = '',
    this.tags = const [],
    this.topic,
    this.creator,
    this.creatorUrl,
    this.thumbnailUrl,
    this.mediaUrl,
    this.externalUrl,
    this.youtubeId,
    this.series,
    this.playlistId,
    this.position,
    this.embeddable = true,
  });

  final String id;
  final String title;

  /// Optional, and always written by a person — REVA does not publish
  /// AI-generated descriptions or content.
  final String description;
  final ContentType type;
  final SourceType sourceType;
  final ContentCategory category;
  final List<String> tags;
  final DateTime createdAt;

  /// One of the keys in lib/models/topics.dart (e.g. "triggers").
  final String? topic;

  /// Who made it, shown on every card with a link to their channel.
  final String? creator;
  final String? creatorUrl;
  final String? thumbnailUrl;

  /// Set when the file lives in Firebase Storage (self-uploaded media).
  final String? mediaUrl;

  /// Set when the content points off-platform (e.g. a YouTube video).
  final String? externalUrl;

  /// The YouTube video id, when this is a YouTube video.
  final String? youtubeId;

  /// Playlist title (shown as the series name), playlist id, and the
  /// video's place in that playlist.
  final String? series;
  final String? playlistId;
  final int? position;

  /// False when the video's owner has switched embedding off; the app then
  /// links out to YouTube instead of playing it in place.
  final bool embeddable;

  /// The id to play, from the stored field or parsed from the link.
  String? get videoId => youtubeId ?? extractYoutubeId(externalUrl);

  bool get isPlayableYoutube =>
      sourceType == SourceType.youtube && videoId != null && embeddable;

  factory ContentItem.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return ContentItem(
      id: doc.id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      type: contentTypeFromString(data['type'] as String? ?? 'article'),
      sourceType: sourceTypeFromString(data['sourceType'] as String? ?? 'external'),
      category: categoryFromString(data['category'] as String? ?? 'discovery'),
      tags: List<String>.from(data['tags'] as List? ?? const []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      topic: data['topic'] as String?,
      creator: data['creator'] as String?,
      creatorUrl: data['creatorUrl'] as String?,
      thumbnailUrl: data['thumbnailUrl'] as String?,
      mediaUrl: data['mediaUrl'] as String?,
      externalUrl: data['externalUrl'] as String?,
      youtubeId: data['youtubeId'] as String?,
      series: data['series'] as String?,
      playlistId: data['playlistId'] as String?,
      position: (data['position'] as num?)?.toInt(),
      embeddable: data['embeddable'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'type': type.name,
      'sourceType': sourceType.name,
      'category': category.name,
      'tags': tags,
      'createdAt': FieldValue.serverTimestamp(),
      'embeddable': embeddable,
      if (topic != null) 'topic': topic,
      if (creator != null && creator!.isNotEmpty) 'creator': creator,
      if (creatorUrl != null && creatorUrl!.isNotEmpty) 'creatorUrl': creatorUrl,
      if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty) 'thumbnailUrl': thumbnailUrl,
      if (mediaUrl != null) 'mediaUrl': mediaUrl,
      if (externalUrl != null) 'externalUrl': externalUrl,
      if (youtubeId != null) 'youtubeId': youtubeId,
      if (series != null) 'series': series,
      if (playlistId != null) 'playlistId': playlistId,
      if (position != null) 'position': position,
    };
  }
}
