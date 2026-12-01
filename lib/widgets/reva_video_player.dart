import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../theme/reva_theme.dart';

/// Plays a YouTube video inside REVA through YouTube's official player, with
/// our own controls: previous / back 10s / play-pause / forward 10s / next,
/// speed, fullscreen, rotate, and autoplay-next. There is always a
/// "Watch on YouTube" button in case a video can't be played in place.
class RevaVideoPlayer extends StatefulWidget {
  const RevaVideoPlayer({
    super.key,
    required this.videoId,
    required this.watchUrl,
    this.onNext,
    this.onPrevious,
  });

  final String videoId;
  final String watchUrl;

  /// Null disables the button (nothing to go to).
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;

  @override
  State<RevaVideoPlayer> createState() => _RevaVideoPlayerState();
}

class _RevaVideoPlayerState extends State<RevaVideoPlayer> {
  late final YoutubePlayerController _controller;
  bool _autoNext = true;
  bool _endedHandled = false;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController(
      initialVideoId: widget.videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        enableCaption: false,
        controlsVisibleAtStart: true,
      ),
    )..addListener(_onChange);
  }

  void _onChange() {
    if (!mounted) return;
    final ended = _controller.value.playerState == PlayerState.ended;
    if (ended && !_endedHandled) {
      _endedHandled = true;
      if (_autoNext && widget.onNext != null) widget.onNext!();
    } else if (!ended) {
      _endedHandled = false;
    }
    setState(() {});
  }

  @override
  void deactivate() {
    _controller.pause();
    super.deactivate();
  }

  @override
  void dispose() {
    _controller.removeListener(_onChange);
    _controller.dispose();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  void _seekBy(int seconds) {
    final duration = _controller.metaData.duration;
    var target = _controller.value.position + Duration(seconds: seconds);
    if (target < Duration.zero) target = Duration.zero;
    if (duration > Duration.zero && target > duration) target = duration;
    _controller.seekTo(target);
  }

  @override
  Widget build(BuildContext context) {
    const colors = ProgressBarColors(
      playedColor: RevaTheme.accent,
      handleColor: RevaTheme.accent,
    );

    return YoutubePlayerBuilder(
      onEnterFullScreen: () {
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      },
      onExitFullScreen: () {
        SystemChrome.setPreferredOrientations(DeviceOrientation.values);
      },
      player: YoutubePlayer(
        controller: _controller,
        showVideoProgressIndicator: true,
        progressIndicatorColor: RevaTheme.accent,
        progressColors: colors,
        bottomActions: [
          CurrentPosition(),
          const SizedBox(width: 8),
          ProgressBar(isExpanded: true, colors: colors),
          const SizedBox(width: 8),
          RemainingDuration(),
          PlaybackSpeedButton(),
          FullScreenButton(),
        ],
      ),
      builder: (context, player) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: _controller.value.isPlaying
                    ? [BoxShadow(color: RevaTheme.accent.withOpacity(0.35), blurRadius: 24)]
                    : const [],
              ),
              child: ClipRRect(borderRadius: BorderRadius.circular(14), child: player),
            ),
            if (_controller.value.hasError)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'This video can\'t be played here. Use "Watch on YouTube" below.',
                  style: TextStyle(color: Colors.orangeAccent, fontSize: 12),
                ),
              ),
            const SizedBox(height: 8),
            _buildControls(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                FilterChip(
                  label: const Text('Autoplay next'),
                  selected: _autoNext,
                  onSelected: (v) => setState(() => _autoNext = v),
                  selectedColor: RevaTheme.accent,
                  checkmarkColor: Colors.white,
                  backgroundColor: RevaTheme.surface,
                  labelStyle: TextStyle(
                    color: _autoNext ? Colors.white : RevaTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse(widget.watchUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Watch on YouTube'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildControls() {
    final playing = _controller.value.isPlaying;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          onPressed: widget.onPrevious,
          icon: const Icon(Icons.skip_previous_rounded),
          iconSize: 32,
          tooltip: 'Previous',
        ),
        IconButton(
          onPressed: () => _seekBy(-10),
          icon: const Icon(Icons.replay_10_rounded),
          iconSize: 32,
          tooltip: 'Back 10 seconds',
        ),
        GestureDetector(
          onTap: () => playing ? _controller.pause() : _controller.play(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: RevaTheme.accent,
              boxShadow: [
                BoxShadow(
                  color: RevaTheme.accent.withOpacity(playing ? 0.55 : 0.25),
                  blurRadius: playing ? 22 : 10,
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                key: ValueKey(playing),
                color: Colors.white,
                size: 34,
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: () => _seekBy(10),
          icon: const Icon(Icons.forward_10_rounded),
          iconSize: 32,
          tooltip: 'Forward 10 seconds',
        ),
        IconButton(
          onPressed: widget.onNext,
          icon: const Icon(Icons.skip_next_rounded),
          iconSize: 32,
          tooltip: 'Next',
        ),
        IconButton(
          onPressed: _controller.toggleFullScreenMode,
          icon: const Icon(Icons.screen_rotation_rounded),
          iconSize: 26,
          tooltip: 'Fullscreen / rotate',
        ),
      ],
    );
  }
}
