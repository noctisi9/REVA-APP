import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/content_item.dart';
import '../services/user_prefs_service.dart';
import '../theme/reva_theme.dart';
import '../widgets/section_title.dart';
import '../widgets/video_card.dart';

class SavedScreen extends StatelessWidget {
  SavedScreen({super.key});

  final _prefsService = UserPrefsService();

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Center(child: Text('Please sign in.'));
    }

    return StreamBuilder<Set<String>>(
      stream: _prefsService.streamSavedIds(uid),
      builder: (context, snapshot) {
        final ids = snapshot.data ?? {};
        if (ids.isEmpty) {
          return ListView(
            children: const [
              SectionTitle('Saved'),
              Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Nothing saved yet — tap the bookmark icon on any content to keep it here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: RevaTheme.textSecondary),
                ),
              ),
            ],
          );
        }

        return FutureBuilder<List<ContentItem>>(
          future: _fetchItems(ids.toList()),
          builder: (context, itemSnapshot) {
            if (!itemSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final items = itemSnapshot.data!;
            return ListView.builder(
              itemCount: items.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) return const SectionTitle('Saved');
                final item = items[index - 1];
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                  child: VideoCard(item: item),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<List<ContentItem>> _fetchItems(List<String> ids) async {
    if (ids.isEmpty) return [];
    final snap = await FirebaseFirestore.instance
        .collection('content_items')
        .where(FieldPath.documentId, whereIn: ids.take(10).toList())
        .get();
    return snap.docs.map(ContentItem.fromFirestore).toList();
  }
}
