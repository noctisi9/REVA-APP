import 'package:flutter/material.dart';
import '../models/content_item.dart';
import '../models/topics.dart';
import '../services/content_service.dart';
import '../services/youtube_oembed_service.dart';
import '../theme/reva_theme.dart';

/// One line per video:   link | section | topic
///   https://youtu.be/XXXXXXXXXXX | healing | triggers
/// Section is "discovery" or "healing". Topic is one of the keys listed on
/// screen. Lines starting with # are ignored (so you can paste seed/video_seed.txt).
///
/// Nothing is saved until you press Publish — Preview first shows what
/// YouTube says each link actually is (title and creator), so a wrong link
/// or wrong channel is obvious before it goes live.
class AdminBulkImportScreen extends StatefulWidget {
  const AdminBulkImportScreen({super.key});

  @override
  State<AdminBulkImportScreen> createState() => _AdminBulkImportScreenState();
}

class _PreviewRow {
  _PreviewRow({
    required this.line,
    this.info,
    this.category,
    this.topic,
    this.error,
    this.duplicate = false,
  });

  final String line;
  final YoutubeVideoInfo? info;
  final ContentCategory? category;
  final String? topic;
  final String? error;
  final bool duplicate;

  bool get canPublish => error == null && !duplicate && info != null;
}

class _AdminBulkImportScreenState extends State<AdminBulkImportScreen> {
  final _controller = TextEditingController();
  final _oembed = YoutubeOembedService();
  final _contentService = ContentService();

  List<_PreviewRow> _rows = [];
  bool _isWorking = false;
  bool _confirmedHuman = false;

  Future<void> _preview() async {
    setState(() {
      _isWorking = true;
      _rows = [];
    });

    final lines = _controller.text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty && !l.startsWith('#'))
        .toList();

    final rows = <_PreviewRow>[];
    for (final line in lines) {
      final parts = line.split('|').map((p) => p.trim()).toList();
      if (parts.length != 3) {
        rows.add(_PreviewRow(line: line, error: 'Use: link | section | topic'));
        continue;
      }

      final category = parts[1].toLowerCase() == 'healing'
          ? ContentCategory.healing
          : (parts[1].toLowerCase() == 'discovery' ? ContentCategory.discovery : null);
      if (category == null) {
        rows.add(_PreviewRow(line: line, error: 'Section must be discovery or healing'));
        continue;
      }
      if (!isValidTopicKey(parts[2])) {
        rows.add(_PreviewRow(line: line, error: 'Unknown topic "${parts[2]}"'));
        continue;
      }

      try {
        final info = await _oembed.fetch(parts[0]);
        final duplicate = info.videoId != null
            ? await _contentService.existsByYoutubeId(info.videoId!)
            : await _contentService.existsByExternalUrl(parts[0]);
        rows.add(_PreviewRow(
          line: line,
          info: info,
          category: category,
          topic: parts[2],
          duplicate: duplicate,
        ));
      } catch (e) {
        rows.add(_PreviewRow(line: line, error: e.toString().replaceFirst('Exception: ', '')));
      }
    }

    if (mounted) {
      setState(() {
        _rows = rows;
        _isWorking = false;
      });
    }
  }

  Future<void> _publish() async {
    if (!_confirmedHuman) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please confirm these were made by real people.')),
      );
      return;
    }

    setState(() => _isWorking = true);
    var published = 0;
    for (final row in _rows.where((r) => r.canPublish)) {
      final info = row.info!;
      await _contentService.addContent(ContentItem(
        id: '',
        title: info.title,
        type: ContentType.video,
        sourceType: SourceType.youtube,
        category: row.category!,
        topic: row.topic,
        creator: info.authorName,
        creatorUrl: info.authorUrl,
        thumbnailUrl: info.thumbnailUrl,
        createdAt: DateTime.now(),
        externalUrl: info.url,
        youtubeId: info.videoId,
      ));
      published++;
    }

    if (mounted) {
      setState(() {
        _isWorking = false;
        _rows = [];
        _controller.clear();
        _confirmedHuman = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Published $published video${published == 1 ? '' : 's'}.')),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final publishable = _rows.where((r) => r.canPublish).length;

    return Scaffold(
      backgroundColor: RevaTheme.background,
      appBar: AppBar(title: const Text('Bulk import')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'One video per line:  link | section | topic\n'
            'Section: discovery or healing\n'
            'Topics: $_topicKeys',
            style: TextStyle(color: RevaTheme.textSecondary, fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLines: 10,
            style: const TextStyle(fontSize: 12),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'https://youtu.be/XXXXXXXXXXX | healing | triggers',
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _isWorking ? null : _preview,
            child: Text(_isWorking ? 'Working…' : 'Preview'),
          ),
          const SizedBox(height: 16),
          ..._rows.map(_buildRow),
          if (_rows.isNotEmpty) ...[
            CheckboxListTile(
              value: _confirmedHuman,
              onChanged: (v) => setState(() => _confirmedHuman = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'These were made by real people (not AI-generated).',
                style: TextStyle(color: RevaTheme.textSecondary, fontSize: 13),
              ),
            ),
            FilledButton(
              onPressed: (_isWorking || publishable == 0) ? null : _publish,
              style: FilledButton.styleFrom(backgroundColor: RevaTheme.accent),
              child: Text('Publish $publishable'),
            ),
          ],
        ],
      ),
    );
  }

  String get _topicKeys => kTopics.map((t) => t.key).join(', ');

  Widget _buildRow(_PreviewRow row) {
    final info = row.info;
    final ok = row.canPublish;
    final subtitle = row.error ??
        (row.duplicate
            ? 'Already published — will be skipped'
            : '${info!.authorName}  ·  ${row.category!.name}  ·  ${topicLabel(row.topic)}');

    return Card(
      color: RevaTheme.surface,
      child: ListTile(
        leading: Icon(
          ok ? Icons.check_circle : Icons.error_outline,
          color: ok ? Colors.greenAccent : Colors.orangeAccent,
        ),
        title: Text(
          info?.title ?? row.line,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: RevaTheme.textPrimary, fontSize: 14),
        ),
        subtitle: Text(subtitle, style: const TextStyle(color: RevaTheme.textSecondary, fontSize: 12)),
      ),
    );
  }
}
