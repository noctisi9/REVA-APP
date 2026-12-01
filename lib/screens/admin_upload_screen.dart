import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/content_item.dart';
import '../models/topics.dart';
import '../models/youtube_id.dart';
import '../services/content_service.dart';
import '../services/media_upload_service.dart';
import '../services/youtube_oembed_service.dart';
import '../theme/reva_theme.dart';
import 'admin_bulk_import_screen.dart';
import 'admin_playlist_import_screen.dart';

/// Paste a YouTube link, tap Fetch, pick a category and topic, publish.
/// Title, creator and thumbnail come straight from YouTube, so nothing is
/// typed by hand. Your own uploads work too (attach a file instead).
class AdminUploadScreen extends StatefulWidget {
  const AdminUploadScreen({super.key});

  @override
  State<AdminUploadScreen> createState() => _AdminUploadScreenState();
}

class _AdminUploadScreenState extends State<AdminUploadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _linkController = TextEditingController();
  final _titleController = TextEditingController();
  final _creatorController = TextEditingController();
  final _descriptionController = TextEditingController();

  final _contentService = ContentService();
  final _uploadService = MediaUploadService();
  final _oembed = YoutubeOembedService();

  ContentCategory _category = ContentCategory.discovery;
  String? _topic;
  YoutubeVideoInfo? _fetched;
  File? _pickedFile;
  bool _isFetching = false;
  bool _isSubmitting = false;
  bool _confirmedHuman = false;

  Future<void> _fetch() async {
    final link = _linkController.text.trim();
    if (link.isEmpty) return;
    setState(() => _isFetching = true);
    try {
      final info = await _oembed.fetch(link);
      setState(() {
        _fetched = info;
        _titleController.text = info.title;
        _creatorController.text = info.authorName;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _isFetching = false);
    }
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.media);
    if (result != null && result.files.single.path != null) {
      setState(() => _pickedFile = File(result.files.single.path!));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_confirmedHuman) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please confirm this was made by a real person.')),
      );
      return;
    }

    final link = _linkController.text.trim();
    if (link.isEmpty && _pickedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a YouTube link or attach a file.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final videoId = extractYoutubeId(link);
      if (link.isNotEmpty &&
          (videoId != null
              ? await _contentService.existsByYoutubeId(videoId)
              : await _contentService.existsByExternalUrl(link))) {
        throw Exception('That video is already published.');
      }

      String? mediaUrl;
      if (_pickedFile != null) {
        final fileName = '${DateTime.now().millisecondsSinceEpoch}_${_titleController.text.trim()}';
        mediaUrl = await _uploadService.uploadContentFile(_pickedFile!, fileName);
      }

      final isYoutube = link.isNotEmpty && _fetched != null;
      final item = ContentItem(
        id: '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        type: (isYoutube || mediaUrl != null) ? ContentType.video : ContentType.externalLink,
        sourceType: isYoutube
            ? SourceType.youtube
            : (mediaUrl != null ? SourceType.self : SourceType.external),
        category: _category,
        topic: _topic,
        creator: _creatorController.text.trim(),
        creatorUrl: _fetched?.authorUrl,
        thumbnailUrl: _fetched?.thumbnailUrl,
        createdAt: DateTime.now(),
        mediaUrl: mediaUrl,
        externalUrl: link.isEmpty ? null : link,
        youtubeId: isYoutube ? videoId : null,
      );

      await _contentService.addContent(item);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Published — it\'s live in the feed now.')),
        );
        _linkController.clear();
        _titleController.clear();
        _creatorController.clear();
        _descriptionController.clear();
        setState(() {
          _fetched = null;
          _pickedFile = null;
          _topic = null;
          _confirmedHuman = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _linkController.dispose();
    _titleController.dispose();
    _creatorController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RevaTheme.background,
      appBar: AppBar(
        title: const Text('Add content'),
        actions: [
          IconButton(
            tooltip: 'Import a playlist',
            icon: const Icon(Icons.video_library_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminPlaylistImportScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Bulk import links',
            icon: const Icon(Icons.playlist_add),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminBulkImportScreen()),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _linkController,
              decoration: InputDecoration(
                labelText: 'YouTube link',
                suffixIcon: _isFetching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : TextButton(onPressed: _fetch, child: const Text('Fetch')),
              ),
              keyboardType: TextInputType.url,
              onFieldSubmitted: (_) => _fetch(),
            ),
            if (_fetched != null && _fetched!.thumbnailUrl.isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(_fetched!.thumbnailUrl, fit: BoxFit.cover),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Title is required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _creatorController,
              decoration: const InputDecoration(labelText: 'Creator (who made it)'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Creator is required' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ContentCategory>(
              value: _category,
              decoration: const InputDecoration(labelText: 'Section'),
              items: ContentCategory.values
                  .map((c) => DropdownMenuItem(
                        value: c,
                        child: Text(c == ContentCategory.discovery ? 'Discovery' : 'Healing'),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _topic,
              decoration: const InputDecoration(labelText: 'Topic'),
              items: kTopics
                  .map((t) => DropdownMenuItem(value: t.key, child: Text(t.label)))
                  .toList(),
              onChanged: (v) => setState(() => _topic = v),
              validator: (v) => v == null ? 'Pick a topic so people can find this' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Your own note (optional)',
                helperText: 'Leave empty unless you are writing it yourself.',
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _pickFile,
              icon: const Icon(Icons.upload_file),
              label: Text(_pickedFile == null ? 'Or attach your own video/image' : 'File selected ✓'),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              value: _confirmedHuman,
              onChanged: (v) => setState(() => _confirmedHuman = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'This was made by a real person (not AI-generated).',
                style: TextStyle(color: RevaTheme.textSecondary, fontSize: 13),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              style: FilledButton.styleFrom(backgroundColor: RevaTheme.accent),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Publish'),
            ),
          ],
        ),
      ),
    );
  }
}
