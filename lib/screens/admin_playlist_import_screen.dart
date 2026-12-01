import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import '../models/topics.dart';
import '../theme/reva_theme.dart';

/// Paste one or many YouTube playlist links. A Firebase function that only
/// your admin account can call reads every video in them (the YouTube API
/// key lives on the server, never in the app), and you see a preview of what
/// would be added before anything is saved.
class AdminPlaylistImportScreen extends StatefulWidget {
  const AdminPlaylistImportScreen({super.key});

  @override
  State<AdminPlaylistImportScreen> createState() => _AdminPlaylistImportScreenState();
}

class _AdminPlaylistImportScreenState extends State<AdminPlaylistImportScreen> {
  final _controller = TextEditingController();
  String _page = 'auto';
  String _topic = 'auto';
  bool _isWorking = false;
  bool _confirmedHuman = false;
  String? _error;
  List<Map<String, dynamic>> _playlists = [];
  int _newTotal = 0;
  bool _previewed = false;

  List<String> get _links => _controller.text
      .split(RegExp(r'\s+'))
      .where((w) => w.contains('list='))
      .toSet()
      .toList();

  Future<Map<String, dynamic>> _call({required bool dryRun}) async {
    final callable = FirebaseFunctions.instance.httpsCallable(
      'importPlaylists',
      options: HttpsCallableOptions(timeout: const Duration(minutes: 9)),
    );
    final result = await callable.call(<String, dynamic>{
      'playlistUrls': _links,
      'page': _page,
      'topic': _topic,
      'dryRun': dryRun,
    });
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<void> _preview() async {
    if (_links.isEmpty) {
      setState(() => _error = 'Paste at least one playlist link.');
      return;
    }
    setState(() {
      _isWorking = true;
      _error = null;
      _playlists = [];
      _previewed = false;
    });
    try {
      final data = await _call(dryRun: true);
      final list = (data['playlists'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() {
        _playlists = list;
        _newTotal = list.fold<int>(0, (sum, p) => sum + ((p['newCount'] as num?)?.toInt() ?? 0));
        _previewed = true;
      });
    } on FirebaseFunctionsException catch (e) {
      setState(() => _error = e.message ?? e.code);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _publish() async {
    if (!_confirmedHuman) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please confirm these were made by real people.')),
      );
      return;
    }
    setState(() {
      _isWorking = true;
      _error = null;
    });
    try {
      final data = await _call(dryRun: false);
      final added = (data['added'] as num?)?.toInt() ?? 0;
      if (mounted) {
        setState(() {
          _playlists = [];
          _previewed = false;
          _controller.clear();
          _confirmedHuman = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Published $added video${added == 1 ? '' : 's'}.')),
        );
      }
    } on FirebaseFunctionsException catch (e) {
      setState(() => _error = e.message ?? e.code);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RevaTheme.background,
      appBar: AppBar(title: const Text('Import playlists')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Paste one or many playlist links (full links, any spacing). '
            'Every public video in them is added, grouped under the playlist title.',
            style: TextStyle(color: RevaTheme.textSecondary, fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLines: 8,
            style: const TextStyle(fontSize: 12),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'https://www.youtube.com/playlist?list=PL...',
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _page,
            decoration: const InputDecoration(labelText: 'Section'),
            items: const [
              DropdownMenuItem(value: 'auto', child: Text('Auto (by each video\'s title)')),
              DropdownMenuItem(value: 'discovery', child: Text('Discovery')),
              DropdownMenuItem(value: 'healing', child: Text('Healing')),
            ],
            onChanged: (v) => setState(() => _page = v!),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _topic,
            decoration: const InputDecoration(labelText: 'Topic'),
            items: [
              const DropdownMenuItem(value: 'auto', child: Text('Auto (by each video\'s title)')),
              ...kTopics.map((t) => DropdownMenuItem(value: t.key, child: Text(t.label))),
            ],
            onChanged: (v) => setState(() => _topic = v!),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _isWorking ? null : _preview,
            child: Text(_isWorking ? 'Working…' : 'Preview (nothing is saved yet)'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.orangeAccent)),
          ],
          const SizedBox(height: 16),
          ..._playlists.map(_buildPlaylist),
          if (_previewed) ...[
            CheckboxListTile(
              value: _confirmedHuman,
              onChanged: (v) => setState(() => _confirmedHuman = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'These were made by real people (not AI-generated). I checked the creators above.',
                style: TextStyle(color: RevaTheme.textSecondary, fontSize: 13),
              ),
            ),
            FilledButton(
              onPressed: (_isWorking || _newTotal == 0) ? null : _publish,
              style: FilledButton.styleFrom(backgroundColor: RevaTheme.accent),
              child: Text('Publish $_newTotal new video${_newTotal == 1 ? '' : 's'}'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPlaylist(Map<String, dynamic> p) {
    final error = p['error'] as String?;
    final title = (p['title'] as String?) ?? (p['link'] as String? ?? '');
    final creator = (p['creator'] as String?) ?? '';
    final newCount = (p['newCount'] as num?)?.toInt() ?? 0;
    final existing = (p['existingCount'] as num?)?.toInt() ?? 0;
    final unavailable = (p['unavailable'] as num?)?.toInt() ?? 0;
    final topics = Map<String, dynamic>.from((p['topics'] as Map?) ?? const {});

    final lines = <String>[
      if (creator.isNotEmpty) creator,
      if (error == null) '$newCount new · $existing already added · $unavailable unavailable',
      if (error == null && topics.isNotEmpty)
        topics.entries.map((e) => '${topicLabel(e.key) ?? e.key} ×${e.value}').join(', '),
      if (error != null) error,
    ];

    return Card(
      color: RevaTheme.surface,
      child: ListTile(
        leading: Icon(
          error == null ? Icons.check_circle : Icons.error_outline,
          color: error == null ? Colors.greenAccent : Colors.orangeAccent,
        ),
        title: Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: RevaTheme.textPrimary, fontSize: 14),
        ),
        subtitle: Text(
          lines.join('\n'),
          style: const TextStyle(color: RevaTheme.textSecondary, fontSize: 12, height: 1.4),
        ),
      ),
    );
  }
}
