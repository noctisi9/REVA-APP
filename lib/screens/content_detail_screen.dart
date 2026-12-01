import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../models/content_item.dart';
import '../models/topics.dart';
import '../services/content_service.dart';
import '../services/user_prefs_service.dart';
import '../theme/reva_theme.dart';
import '../widgets/reva_video_player.dart';

class ContentDetailScreen extends StatefulWidget {
  const ContentDetailScreen({
    super.key,
    required this.item,
    this.queue = const [],
    this.index = 0,
  });

  final ContentItem item;

  /// The list this video was opened from (same filter and order as the
  /// feed), so Previous / Next / autoplay move through it.
  final List<ContentItem> queue;
  final int index;

  @override
  State<ContentDetailScreen> createState() => _ContentDetailScreenState();
}

class _ContentDetailScreenState extends State<ContentDetailScreen> {
  final _prefsService = UserPrefsService();
  final _contentService = ContentService();
  VideoPlayerController? _videoController;
  bool _isSaved = false;
  String? _selectedReaction;

  static const _reactions = {
    'resonated': 'This resonated',
    'helped': 'This helped',
    'needed_today': 'Needed this today',
  };

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item.sourceType == SourceType.self &&
        item.type == ContentType.video &&
        item.mediaUrl != null) {
      _videoController = VideoPlayerController.networkUrl(Uri.parse(item.mediaUrl!))
        ..initialize().then((_) => setState(() {}));
    }
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final uid = _uid;
    if (uid == null) return;
    final saved = await _prefsService.isSaved(uid, widget.item.id);
    if (mounted) setState(() => _isSaved = saved);
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  /// Index of the next/previous item that can be played in place, or null.
  int? _neighbor(int direction) {
    var i = widget.index + direction;
    while (i >= 0 && i < widget.queue.length) {
      if (widget.queue[i].isPlayableYoutube) return i;
      i += direction;
    }
    return null;
  }

  void _goTo(int? target) {
    if (target == null) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ContentDetailScreen(
          item: widget.queue[target],
          queue: widget.queue,
          index: target,
        ),
      ),
    );
  }

  Future<void> _toggleSave() async {
    final uid = _uid;
    if (uid == null) return;
    setState(() => _isSaved = !_isSaved);
    await _prefsService.toggleSaved(uid, widget.item.id, _isSaved);
  }

  Future<void> _react(String key) async {
    final uid = _uid;
    if (uid == null) return;
    setState(() => _selectedReaction = key);
    await _prefsService.setReaction(uid, widget.item.id, key);
  }

  Future<void> _reportContent() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => _ReportDialog(),
    );
    if (reason == null || reason.isEmpty) return;
    final uid = _uid;
    if (uid == null) return;

    await _contentService.reportContent(
      contentId: widget.item.id,
      reporterUid: uid,
      reason: reason,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thanks — this has been flagged for review.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    return Scaffold(
      backgroundColor: RevaTheme.background,
      appBar: AppBar(
        title: Text(item.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            tooltip: 'Report',
            onPressed: _reportContent,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMedia(item),
            const SizedBox(height: 16),
            Text(
              item.title,
              style: const TextStyle(
                color: RevaTheme.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (item.creator != null && item.creator!.isNotEmpty) ...[
              const SizedBox(height: 8),
              InkWell(
                onTap: item.creatorUrl == null
                    ? null
                    : () => launchUrl(
                          Uri.parse(item.creatorUrl!),
                          mode: LaunchMode.externalApplication,
                        ),
                child: Text(
                  'By ${item.creator}${item.creatorUrl == null ? '' : '  ↗'}',
                  style: const TextStyle(color: RevaTheme.accent, fontSize: 14),
                ),
              ),
            ],
            if (item.series != null) ...[
              const SizedBox(height: 6),
              Text(
                'Series: ${item.series}',
                style: const TextStyle(color: RevaTheme.textSecondary, fontSize: 12),
              ),
            ],
            if (topicLabel(item.topic) != null) ...[
              const SizedBox(height: 4),
              Text(
                topicLabel(item.topic)!,
                style: const TextStyle(color: RevaTheme.textSecondary, fontSize: 12),
              ),
            ],
            if (item.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(item.description, style: const TextStyle(color: RevaTheme.textSecondary)),
            ],
            if (item.sourceType != SourceType.self) ...[
              const SizedBox(height: 16),
              const Text(
                'Shared for education. The creator\'s views are their own, and '
                'featuring them is not an endorsement. This is not therapy or '
                'professional advice.',
                style: TextStyle(color: RevaTheme.textSecondary, fontSize: 11, height: 1.5),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                IconButton(
                  onPressed: _toggleSave,
                  icon: Icon(
                    _isSaved ? Icons.bookmark : Icons.bookmark_border,
                    color: RevaTheme.accent,
                  ),
                ),
                const Text('Save for later', style: TextStyle(color: RevaTheme.textSecondary)),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: _reactions.entries.map((entry) {
                final isSelected = _selectedReaction == entry.key;
                return ChoiceChip(
                  label: Text(entry.value),
                  selected: isSelected,
                  onSelected: (_) => _react(entry.key),
                  selectedColor: RevaTheme.accent,
                  backgroundColor: RevaTheme.surface,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : RevaTheme.textSecondary,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMedia(ContentItem item) {
    // YouTube video that can be played in place.
    if (item.isPlayableYoutube) {
      return RevaVideoPlayer(
        key: ValueKey(item.id),
        videoId: item.videoId!,
        watchUrl: item.externalUrl ?? 'https://www.youtube.com/watch?v=${item.videoId}',
        onPrevious: _neighbor(-1) == null ? null : () => _goTo(_neighbor(-1)),
        onNext: _neighbor(1) == null ? null : () => _goTo(_neighbor(1)),
      );
    }

    // Your own uploaded video.
    if (item.type == ContentType.video && _videoController != null) {
      if (!_videoController!.value.isInitialized) {
        return const AspectRatio(
          aspectRatio: 16 / 9,
          child: Center(child: CircularProgressIndicator()),
        );
      }
      return AspectRatio(
        aspectRatio: _videoController!.value.aspectRatio,
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(_videoController!),
            IconButton(
              iconSize: 56,
              color: Colors.white70,
              icon: Icon(
                _videoController!.value.isPlaying ? Icons.pause_circle : Icons.play_circle,
              ),
              onPressed: () => setState(() {
                _videoController!.value.isPlaying
                    ? _videoController!.pause()
                    : _videoController!.play();
              }),
            ),
          ],
        ),
      );
    }

    // Anything else that links out (embedding switched off, articles, links).
    if (item.externalUrl != null) {
      return GestureDetector(
        onTap: () => launchUrl(
          Uri.parse(item.externalUrl!),
          mode: LaunchMode.externalApplication,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              alignment: Alignment.center,
              children: [
                if (item.thumbnailUrl != null)
                  CachedNetworkImage(imageUrl: item.thumbnailUrl!, fit: BoxFit.cover)
                else
                  Container(color: RevaTheme.surface),
                Container(color: Colors.black38),
                const Icon(Icons.open_in_new, size: 48, color: Colors.white70),
                const Positioned(
                  bottom: 12,
                  child: Text(
                    'Opens on YouTube (the owner turned off playing it here)',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _ReportDialog extends StatefulWidget {
  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  String _reason = 'Inaccurate or misleading';

  static const _options = [
    'Inaccurate or misleading',
    'Potentially retraumatizing content',
    'Broken link or media',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: RevaTheme.surface,
      title: const Text('Report this content', style: TextStyle(color: RevaTheme.textPrimary)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: _options
            .map((option) => RadioListTile<String>(
                  value: option,
                  groupValue: _reason,
                  onChanged: (value) => setState(() => _reason = value!),
                  title: Text(option, style: const TextStyle(color: RevaTheme.textPrimary)),
                  activeColor: RevaTheme.accent,
                ))
            .toList(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_reason),
          child: const Text('Submit'),
        ),
      ],
    );
  }
}
