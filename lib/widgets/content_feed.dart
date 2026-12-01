import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../models/content_item.dart';
import '../models/topics.dart';
import '../services/content_service.dart';
import '../theme/reva_theme.dart';
import '../screens/content_detail_screen.dart';
import 'reveal_on_scroll.dart';

class ContentFeed extends StatefulWidget {
  const ContentFeed({
    super.key,
    required this.category,
    required this.contentService,
  });

  final ContentCategory category;
  final ContentService contentService;

  @override
  State<ContentFeed> createState() => _ContentFeedState();
}

class _ContentFeedState extends State<ContentFeed> {
  /// null = show everything
  String? _selectedTopic;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ContentItem>>(
      stream: widget.contentService.streamByCategory(widget.category),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'Something went wrong loading content. Pull to refresh.',
              style: TextStyle(color: RevaTheme.textSecondary),
            ),
          );
        }

        final all = snapshot.data ?? const <ContentItem>[];
        if (all.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Nothing here yet — new content is on the way.',
                textAlign: TextAlign.center,
                style: TextStyle(color: RevaTheme.textSecondary),
              ),
            ),
          );
        }

        // Only offer topics that actually have content.
        final presentTopics = kTopics
            .where((t) => all.any((item) => item.topic == t.key))
            .toList();
        final selectedStillExists =
            _selectedTopic == null || presentTopics.any((t) => t.key == _selectedTopic);
        final activeTopic = selectedStillExists ? _selectedTopic : null;

        final items = _arrange(
          activeTopic == null
              ? all
              : all.where((item) => item.topic == activeTopic).toList(),
        );

        return Column(
          children: [
            if (presentTopics.isNotEmpty)
              SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  children: [
                    _chip('All', activeTopic == null, () => setState(() => _selectedTopic = null)),
                    ...presentTopics.map(
                      (t) => _chip(
                        t.label,
                        activeTopic == t.key,
                        () => setState(() => _selectedTopic = t.key),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final delayMs = (index % 4) * 70;
                  final showSeriesHeader = item.series != null &&
                      (index == 0 || items[index - 1].series != item.series);
                  return RevealOnScroll(
                    key: ValueKey(item.id),
                    delay: Duration(milliseconds: delayMs),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (showSeriesHeader)
                          Padding(
                            padding: const EdgeInsets.only(top: 10, bottom: 10),
                            child: Text(
                              item.series!,
                              style: const TextStyle(
                                color: RevaTheme.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        _ContentCard(item: item, queue: items, index: index),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  /// Keeps each playlist together, in its own order; groups and loose items
  /// stay newest-first.
  List<ContentItem> _arrange(List<ContentItem> input) {
    final groups = <String, List<ContentItem>>{};
    final order = <String>[];
    for (final item in input) {
      final key = item.playlistId ?? item.series ?? 'single:${item.id}';
      if (!groups.containsKey(key)) order.add(key);
      groups.putIfAbsent(key, () => []).add(item);
    }
    final result = <ContentItem>[];
    for (final key in order) {
      final group = groups[key]!;
      if (group.length > 1) {
        group.sort((a, b) => (a.position ?? 1 << 30).compareTo(b.position ?? 1 << 30));
      }
      result.addAll(group);
    }
    return result;
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: RevaTheme.accent,
        backgroundColor: RevaTheme.surface,
        labelStyle: TextStyle(
          color: selected ? Colors.white : RevaTheme.textSecondary,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _ContentCard extends StatelessWidget {
  const _ContentCard({required this.item, required this.queue, required this.index});

  final ContentItem item;
  final List<ContentItem> queue;
  final int index;

  @override
  Widget build(BuildContext context) {
    final label = topicLabel(item.topic);
    final byline = [
      if (item.creator != null && item.creator!.isNotEmpty) item.creator!,
      if (label != null) label,
      if (item.sourceType == SourceType.youtube && !item.embeddable) 'opens on YouTube',
    ].join('  ·  ');

    return Card(
      color: RevaTheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ContentDetailScreen(item: item, queue: queue, index: index),
            ),
          );
        },
        child: Row(
          children: [
            SizedBox(
              width: 112,
              height: 84,
              child: item.thumbnailUrl != null
                  ? CachedNetworkImage(
                      imageUrl: item.thumbnailUrl!,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => _iconBox(),
                    )
                  : _iconBox(),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: RevaTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    if (byline.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        byline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: RevaTheme.textSecondary, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconBox() {
    return Container(
      color: RevaTheme.accent.withOpacity(0.2),
      child: Icon(_iconFor(item.type), color: RevaTheme.accent),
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
