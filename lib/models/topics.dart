/// Topics let users find the content that relates to them. Each content
/// item carries one topic key; the feed shows a filter chip for every topic
/// that currently has content.
class Topic {
  const Topic(this.key, this.label);

  final String key;
  final String label;
}

const List<Topic> kTopics = [
  Topic('understanding', 'Understanding C-PTSD'),
  Topic('triggers', 'Triggers & Flashbacks'),
  Topic('body', 'Body & Nervous System'),
  Topic('inner_child', 'Inner Child & Parts'),
  Topic('relationships', 'Relationships & Attachment'),
  Topic('family', 'Family & Estrangement'),
  Topic('narcissistic_abuse', 'Narcissistic Abuse'),
  Topic('addiction', 'Addiction & Coping'),
  Topic('rebuilding', 'Rebuilding Identity'),
];

bool isValidTopicKey(String key) => kTopics.any((t) => t.key == key);

String? topicLabel(String? key) {
  if (key == null) return null;
  for (final topic in kTopics) {
    if (topic.key == key) return topic.label;
  }
  return null;
}
