import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// The address the player page says it comes from. YouTube refuses to play
/// when the page has no address, or claims to be youtube.com itself.
const String _pageOrigin = 'https://com.example.reva';

/// A YouTube video playing inside the app, with YouTube's own controls
/// (play/pause, scrubbing, captions, speed, fullscreen).
///
/// It starts by itself, and pauses/resumes when the screen or tab it sits on
/// is covered or shown again.
class YoutubeEmbed extends StatefulWidget {
  const YoutubeEmbed({super.key, required this.videoId, this.mute = false});

  final String videoId;
  final bool mute;

  @override
  State<YoutubeEmbed> createState() => _YoutubeEmbedState();
}

class _YoutubeEmbedState extends State<YoutubeEmbed> {
  WebViewController? _controller;
  bool _active = false;
  bool _fullscreenOpen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // TickerMode is off for a tab that is not showing and for a screen that
    // has another screen on top of it.
    final active = TickerMode.of(context);
    final controller = _controller;
    if (controller == null) {
      _controller = _createController(autoPlay: active);
    } else if (active != _active) {
      controller.runJavaScript(
        active
            ? 'if (window.player && player.playVideo) player.playVideo();'
            : 'if (window.player && player.pauseVideo) player.pauseVideo();',
      );
    }
    _active = active;
  }

  WebViewController _createController({required bool autoPlay}) {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          // Keep the player on its own page: no wandering off to youtube.com.
          onNavigationRequest: (request) {
            if (!request.isMainFrame) return NavigationDecision.navigate;
            final url = request.url;
            if (url.startsWith(_pageOrigin) || url.startsWith('about:') || url.startsWith('data:')) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
        ),
      );

    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      platform.setMediaPlaybackRequiresUserGesture(false);
      platform.setCustomWidgetCallbacks(
        onShowCustomWidget: _showFullscreen,
        onHideCustomWidget: _hideFullscreen,
      );
    }

    controller.loadHtmlString(_html(autoPlay: autoPlay), baseUrl: _pageOrigin);
    return controller;
  }

  void _showFullscreen(Widget widget, void Function() onHidden) {
    if (!mounted) return;
    _fullscreenOpen = true;
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PopScope(
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) {
              _restoreScreen();
              onHidden();
            }
          },
          child: Scaffold(backgroundColor: Colors.black, body: widget),
        ),
      ),
    );
  }

  void _hideFullscreen() {
    if (!mounted || !_fullscreenOpen) return;
    Navigator.of(context).maybePop();
  }

  void _restoreScreen() {
    _fullscreenOpen = false;
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
  }

  String _html({required bool autoPlay}) {
    return _template
        .replaceAll('__VIDEO__', widget.videoId)
        .replaceAll('__AUTOPLAY__', autoPlay ? '1' : '0')
        .replaceAll('__MUTE__', widget.mute ? '1' : '0')
        .replaceAll('__ORIGIN__', _pageOrigin);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: controller == null
          ? const ColoredBox(color: Colors.black)
          : WebViewWidget(controller: controller),
    );
  }
}

const String _template = r'''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="referrer" content="strict-origin-when-cross-origin">
<style>
  html, body { margin: 0; height: 100%; background: #000; overflow: hidden; }
  #p { position: absolute; top: 0; left: 0; width: 100%; height: 100%; }
</style>
</head>
<body>
<div id="p"></div>
<script src="https://www.youtube.com/iframe_api"></script>
<script>
  var player;
  function onYouTubeIframeAPIReady() {
    player = new YT.Player('p', {
      host: 'https://www.youtube-nocookie.com',
      videoId: '__VIDEO__',
      playerVars: {
        autoplay: __AUTOPLAY__,
        mute: __MUTE__,
        playsinline: 1,
        controls: 1,
        fs: 1,
        rel: 0,
        enablejsapi: 1,
        origin: '__ORIGIN__',
        widget_referrer: '__ORIGIN__'
      }
    });
  }
</script>
</body>
</html>
''';
