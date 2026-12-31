import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

/// Reusable video player widget powered by `media_kit` with consistent
/// rounded Material controls in both inline and fullscreen modes.
class MediaKitPlayer extends StatefulWidget {
  const MediaKitPlayer({
    super.key,
    required this.urlOrPath,
    this.thumbnailUrl,
    this.httpHeaders,
    this.onNext,
    this.onPrevious,
    this.autoPlay = false,
    this.seekStep = const Duration(seconds: 10),
    this.aspectRatio = 16 / 9,
    this.height,
    this.controlsHoverDuration = const Duration(seconds: 3),
    this.showStopButton = true,
    this.enableFullscreenGestures = true,
    this.playerConfiguration = const PlayerConfiguration(
      logLevel: MPVLogLevel.error,
    ),
    this.videoControllerConfiguration = const VideoControllerConfiguration(
      enableHardwareAcceleration: false,
      hwdec: 'no',
    ),
    this.posterBuilder,
    this.loadingBuilder,
    this.footer,
    this.onError,
  });

  /// Remote HTTP(S) URL or local file path to play.
  final String urlOrPath;

  /// Optional poster image URL shown while the video loads.
  final String? thumbnailUrl;

  /// Optional HTTP headers sent when [urlOrPath] starts with `http`.
  final Map<String, String>? httpHeaders;

  /// Optional callback invoked when the user taps Next.
  final VoidCallback? onNext;

  /// Optional callback invoked when the user taps Previous.
  final VoidCallback? onPrevious;

  /// Whether playback starts automatically once opened.
  final bool autoPlay;

  /// Step duration used for rewind/forward buttons and double-tap seek.
  final Duration seekStep;

  /// Aspect ratio used when [height] is null.
  final double aspectRatio;

  /// Fixed height for the inline player viewport. When null, [aspectRatio] is used.
  final double? height;

  /// Delay before controls auto-hide when idle.
  final Duration controlsHoverDuration;

  /// Whether to include the stop button in the bottom control bar.
  final bool showStopButton;

  /// Whether volume, brightness, and swipe-seek gestures are enabled in fullscreen.
  final bool enableFullscreenGestures;

  /// Configuration passed to the underlying [Player].
  final PlayerConfiguration playerConfiguration;

  /// Configuration passed to the underlying [VideoController].
  final VideoControllerConfiguration videoControllerConfiguration;

  /// Custom builder for the poster overlay shown before the video is ready.
  final WidgetBuilder? posterBuilder;

  /// Custom loading indicator shown over the default poster while loading.
  final WidgetBuilder? loadingBuilder;

  /// Optional widget rendered below the video viewport.
  final Widget? footer;

  /// Optional callback invoked when opening or controlling media fails.
  final void Function(String message)? onError;

  @override
  State<MediaKitPlayer> createState() => _MediaKitPlayerState();
}

class _MediaKitPlayerState extends State<MediaKitPlayer> {
  late final Player _player;
  late final VideoController _videoController;
  late final ValueNotifier<VoidCallback?> _onPreviousNotifier;
  late final ValueNotifier<VoidCallback?> _onNextNotifier;

  StreamSubscription<Duration>? _durationSubscription;
  bool _isLoaded = false;
  bool _isVideoReady = false;

  @override
  void initState() {
    super.initState();
    _onPreviousNotifier = ValueNotifier(widget.onPrevious);
    _onNextNotifier = ValueNotifier(widget.onNext);
    _player = Player(configuration: widget.playerConfiguration);
    _videoController = VideoController(
      _player,
      configuration: widget.videoControllerConfiguration,
    );
    _durationSubscription = _player.stream.duration.listen((duration) {
      if (mounted && duration > Duration.zero && !_isVideoReady) {
        setState(() => _isVideoReady = true);
      }
    });
    _openMedia();
  }

  @override
  void didUpdateWidget(MediaKitPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _onPreviousNotifier.value = widget.onPrevious;
    _onNextNotifier.value = widget.onNext;
    if (oldWidget.urlOrPath != widget.urlOrPath) {
      _openMedia();
    }
  }

  @override
  void dispose() {
    _durationSubscription?.cancel();
    _onPreviousNotifier.dispose();
    _onNextNotifier.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _openMedia() async {
    setState(() {
      _isLoaded = false;
      _isVideoReady = false;
    });

    try {
      final isNetwork = widget.urlOrPath.startsWith('http');
      final media = isNetwork && widget.httpHeaders != null
          ? Media(widget.urlOrPath, httpHeaders: widget.httpHeaders!)
          : Media(widget.urlOrPath);
      await _player.open(media, play: widget.autoPlay);
    } catch (e) {
      widget.onError?.call('Failed to open media: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoaded = true);
      }
    }
  }

  Future<void> _seekBy(Duration offset) async {
    final duration = _player.state.duration;
    var target = _player.state.position + offset;
    if (target < Duration.zero) {
      target = Duration.zero;
    } else if (duration > Duration.zero && target > duration) {
      target = duration;
    }
    await _player.seek(target);
  }

  Future<void> _stopVideo() async {
    await _player.pause();
    await _player.seek(Duration.zero);
  }

  MaterialVideoControlsThemeData _buildControlsTheme({required bool fullscreen}) {
    final primaryIconSize = fullscreen ? 36.0 : 32.0;
    final playPauseIconSize = fullscreen ? 56.0 : 48.0;
    final bottomBarIconSize = fullscreen ? 28.0 : 24.0;
    final stepSeconds = widget.seekStep.inSeconds;

    return MaterialVideoControlsThemeData(
      displaySeekBar: true,
      automaticallyImplySkipPreviousButton: false,
      automaticallyImplySkipNextButton: false,
      volumeGesture: fullscreen && widget.enableFullscreenGestures,
      brightnessGesture: fullscreen && widget.enableFullscreenGestures,
      seekGesture: fullscreen && widget.enableFullscreenGestures,
      seekOnDoubleTap: true,
      seekOnDoubleTapEnabledWhileControlsVisible: true,
      seekOnDoubleTapBackwardDuration: widget.seekStep,
      seekOnDoubleTapForwardDuration: widget.seekStep,
      visibleOnMount: true,
      backdropColor: const Color(0x66000000),
      controlsHoverDuration: widget.controlsHoverDuration,
      controlsTransitionDuration: const Duration(milliseconds: 250),
      buttonBarButtonColor: Colors.white,
      buttonBarButtonSize: bottomBarIconSize,
      primaryButtonBar: [
        _CallbackIconButton(
          notifier: _onPreviousNotifier,
          icon: Icons.skip_previous_rounded,
          iconSize: primaryIconSize,
          tooltip: 'Previous',
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Rewind $stepSeconds seconds',
          onPressed: () => _seekBy(-widget.seekStep),
          icon: const Icon(Icons.replay_10_rounded),
          iconSize: primaryIconSize,
          color: Colors.white,
        ),
        const SizedBox(width: 4),
        _PlayPauseButton(
          player: _player,
          iconSize: playPauseIconSize,
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Fast forward $stepSeconds seconds',
          onPressed: () => _seekBy(widget.seekStep),
          icon: const Icon(Icons.forward_10_rounded),
          iconSize: primaryIconSize,
          color: Colors.white,
        ),
        const SizedBox(width: 4),
        _CallbackIconButton(
          notifier: _onNextNotifier,
          icon: Icons.skip_next_rounded,
          iconSize: primaryIconSize,
          tooltip: 'Next',
        ),
      ],
      bottomButtonBar: [
        const MaterialPositionIndicator(),
        const Spacer(),
        if (widget.showStopButton)
          IconButton(
            tooltip: 'Stop',
            onPressed: _stopVideo,
            icon: const Icon(Icons.stop_rounded),
            iconSize: bottomBarIconSize,
            color: Colors.white,
          ),
        MaterialFullscreenButton(
          iconSize: bottomBarIconSize,
          icon: Icon(
            fullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
          ),
        ),
      ],
      bottomButtonBarMargin: fullscreen
          ? const EdgeInsets.only(left: 16.0, right: 8.0, bottom: 42.0)
          : const EdgeInsets.only(left: 16.0, right: 8.0),
      seekBarMargin: fullscreen
          ? const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 42.0)
          : EdgeInsets.zero,
    );
  }

  Widget _buildPoster(BuildContext context) {
    if (widget.posterBuilder != null) {
      return widget.posterBuilder!(context);
    }

    final loading = widget.loadingBuilder?.call(context) ??
        const Center(child: CircularProgressIndicator());
    final thumbUrl = widget.thumbnailUrl;

    return Stack(
      fit: StackFit.expand,
      alignment: Alignment.center,
      children: [
        if (thumbUrl != null && thumbUrl.isNotEmpty)
          CachedNetworkImage(
            imageUrl: thumbUrl,
            httpHeaders: widget.httpHeaders,
            fit: BoxFit.cover,
            errorWidget: (_, __, ___) => const ColoredBox(color: Colors.black),
          )
        else
          const ColoredBox(color: Colors.black),
        loading,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final playerStack = Stack(
      fit: StackFit.expand,
      children: [
        MaterialVideoControlsTheme(
          normal: _buildControlsTheme(fullscreen: false),
          fullscreen: _buildControlsTheme(fullscreen: true),
          child: Video(
            controller: _videoController,
            controls: MaterialVideoControls,
          ),
        ),
        if (!_isLoaded || !_isVideoReady) _buildPoster(context),
      ],
    );

    final viewport = widget.height != null
        ? SizedBox(
            height: widget.height,
            width: double.infinity,
            child: playerStack,
          )
        : AspectRatio(
            aspectRatio: widget.aspectRatio,
            child: playerStack,
          );

    if (widget.footer == null) {
      return viewport;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        viewport,
        widget.footer!,
      ],
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({
    required this.player,
    required this.iconSize,
  });

  final Player player;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: player.stream.playing,
      initialData: player.state.playing,
      builder: (context, snapshot) {
        final isPlaying = snapshot.data ?? false;
        return IconButton(
          tooltip: isPlaying ? 'Pause' : 'Play',
          onPressed: player.playOrPause,
          icon: Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          ),
          iconSize: iconSize,
          color: Colors.white,
        );
      },
    );
  }
}

class _CallbackIconButton extends StatelessWidget {
  const _CallbackIconButton({
    required this.notifier,
    required this.icon,
    required this.iconSize,
    required this.tooltip,
  });

  final ValueNotifier<VoidCallback?> notifier;
  final IconData icon;
  final double iconSize;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VoidCallback?>(
      valueListenable: notifier,
      builder: (context, onPressed, _) {
        return IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon),
          iconSize: iconSize,
          color: Colors.white,
          disabledColor: Colors.white38,
        );
      },
    );
  }
}
