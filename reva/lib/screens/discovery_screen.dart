import 'package:flutter/material.dart';
import '../models/content_item.dart';
import '../services/content_service.dart';
import '../widgets/content_feed.dart';

class DiscoveryScreen extends StatelessWidget {
  const DiscoveryScreen({super.key, required this.contentService});

  final ContentService contentService;

  @override
  Widget build(BuildContext context) {
    return ContentFeed(
      category: ContentCategory.discovery,
      contentService: contentService,
      badge: 'Phase I',
      title: 'Discovery',
      accent: '& Awareness',
      intro: 'Begin by understanding what complex trauma is, how it shaped you, '
          'and why your nervous system responds the way it does. '
          'Knowledge is the first act of healing.',
    );
  }
}
