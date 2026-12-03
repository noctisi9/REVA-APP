import 'package:flutter/material.dart';
import '../models/content_item.dart';
import '../services/content_service.dart';
import '../widgets/content_feed.dart';

class HealingScreen extends StatelessWidget {
  const HealingScreen({super.key, required this.contentService});

  final ContentService contentService;

  @override
  Widget build(BuildContext context) {
    return ContentFeed(
      category: ContentCategory.healing,
      contentService: contentService,
      badge: 'Phase II',
      title: 'Healing',
      accent: '& Recovery',
      intro: 'Move from understanding into active healing. These episodes guide '
          'you through practical tools, somatic practices, and inner work '
          'techniques — built for the complexity of C-PTSD.',
    );
  }
}
