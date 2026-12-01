/// Pulls the 11-character video id out of any common YouTube link
/// (watch?v=, youtu.be/, /live/, /shorts/, /embed/). Returns null if none.
String? extractYoutubeId(String? url) {
  if (url == null) return null;
  final patterns = [
    RegExp(r'youtu\.be/([\w-]{11})'),
    RegExp(r'[?&]v=([\w-]{11})'),
    RegExp(r'/(?:live|shorts|embed|v)/([\w-]{11})'),
  ];
  for (final pattern in patterns) {
    final match = pattern.firstMatch(url);
    if (match != null) return match.group(1);
  }
  return null;
}
