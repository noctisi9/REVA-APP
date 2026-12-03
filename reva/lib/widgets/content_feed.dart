import 'package:flutter/material.dart';
import '../models/content_item.dart';
import '../services/content_service.dart';
import '../theme/reva_theme.dart';
import '../utils/youtube.dart';
import 'featured_player.dart';
import 'page_hero.dart';
import 'reveal_on_scroll.dart';
import 'section_title.dart';
import 'video_card.dart';

/// Topic keys and headings, the same ones the website's video catalog uses.
/// A video is filed under its first tag; the order here is the order shown.
const Map<String, String> kTopicLabels = {
  'understanding': 'Understanding C-PTSD',
  'triggers': 'Triggers & Flashbacks',
  'body': 'Body & Nervous System',
  'inner_child': 'Inner Child & Parts',
  'relationships': 'Relationships & Attachment',
  'family': 'Family & Estrangement',
  'narcissistic_abuse': 'Narcissistic Abuse',
  'addiction': 'Addiction & Coping',
  'rebuilding': 'Rebuilding Identity',
};

const String _otherKey = '_other';
const String _otherLabel = 'More to explore';

/// Cards shown per topic before "Show all", as on the website.
const int _previewCount = 6;

/// One page of content (Discovery or Healing): the blue hero, topic chips,
/// then the videos grouped by topic.
class ContentFeed extends StatefulWidget {
  const ContentFeed({
    super.key,
    required this.category,
    required this.contentService,
    required this.badge,
    required this.title,
    required this.accent,
    required this.intro,
  });

  final ContentCategory category;
  final ContentService contentService;
  final String badge;
  final String title;
  final String accent;
  final String intro;

  @override
  State<ContentFeed> createState() => _ContentFeedState();
}

class _ContentFeedState extends State<ContentFeed> {
  late final Stream<List<ContentItem>> _stream;
  String? _topic; // null means "All"
  final Set<String> _expanded = {};

  @override
  void initState() {
    super.initState();
    _stream = widget.contentService.streamByCategory(widget.category);
  }

  Widget _hero() {
    return PageHero(
      badge: widget.badge,
      title: widget.title,
      accent: widget.accent,
      intro: widget.intro,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ContentItem>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Something went wrong loading content. Pull to refresh.',
                textAlign: TextAlign.center,
                style: TextStyle(color: RevaTheme.textSecondary),
              ),
            ),
          );
        }

        final items = snapshot.data ?? const <ContentItem>[];
        if (items.isEmpty) {
          return ListView(
            children: [
              _hero(),
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Nothing here yet — new content is on the way.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: RevaTheme.textSecondary),
                ),
              ),
            ],
          );
        }

        // Group by first tag, keeping the order the videos arrived in.
        final groups = <String, List<ContentItem>>{};
        for (final item in items) {
          final first = item.tags.isNotEmpty ? item.tags.first : '';
          final key = kTopicLabels.containsKey(first) ? first : _otherKey;
          groups.putIfAbsent(key, () => <ContentItem>[]).add(item);
        }
        final keys = <String>[
          for (final k in kTopicLabels.keys)
            if (groups.containsKey(k)) k,
          if (groups.containsKey(_otherKey)) _otherKey,
        ];
        final active = (_topic != null && keys.contains(_topic)) ? _topic : null;
        final shownKeys = active == null ? keys : <String>[active];

        // The newest YouTube video plays right here, as soon as the page is
        // on screen (muted, with controls). Everything else opens in-app.
        ContentItem? featured;
        for (final item in items) {
          if (item.type == ContentType.video && youtubeIdOf(item.externalUrl) != null) {
            featured = item;
            break;
          }
        }

        final rows = <Widget>[
          _hero(),
          if (featured != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: FeaturedPlayer(key: ValueKey('featured_${featured.id}'), item: featured),
            ),
          _chips(keys, active),
        ];

        for (final key in shownKeys) {
          final list = groups[key]!;
          final label = key == _otherKey ? _otherLabel : kTopicLabels[key]!;
          final showAll = active != null || _expanded.contains(key);
          final visible = showAll ? list : list.take(_previewCount).toList();

          rows.add(SectionTitle(label));
          for (var i = 0; i < visible.length; i++) {
            final item = visible[i];
            rows.add(
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                child: RevealOnScroll(
                  key: ValueKey('card_${item.id}'),
                  delay: Duration(milliseconds: (i % 3) * 100),
                  child: VideoCard(item: item),
                ),
              ),
            );
          }

          if (active == null && list.length > _previewCount) {
            final open = _expanded.contains(key);
            rows.add(
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      if (open) {
                        _expanded.remove(key);
                      } else {
                        _expanded.add(key);
                      }
                    }),
                    child: Text(open ? 'Show fewer' : 'Show all ${list.length}'),
                  ),
                ),
              ),
            );
          }
        }
        rows.add(const SizedBox(height: 24));

        return ListView.builder(
          itemCount: rows.length,
          itemBuilder: (context, index) => rows[index],
        );
      },
    );
  }

  Widget _chips(List<String> keys, String? active) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _TopicChip(
            label: 'All',
            selected: active == null,
            onTap: () => setState(() => _topic = null),
          ),
          for (final key in keys)
            _TopicChip(
              label: key == _otherKey ? _otherLabel : kTopicLabels[key]!,
              selected: active == key,
              onTap: () => setState(() => _topic = key),
            ),
        ],
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? RevaTheme.primary : Colors.transparent,
      shape: const StadiumBorder(side: BorderSide(color: RevaTheme.primary, width: 1.5)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : RevaTheme.primary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
