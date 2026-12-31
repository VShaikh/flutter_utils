import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_utils/utils/widget_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

/// Reusable inline video preview widget with a placeholder layer and a
/// compact play/pause toggle overlay, powered by `media_kit`.
class VideoPreviewWidget extends StatefulWidget {
  const VideoPreviewWidget({
    super.key,
    required this.videoUrl,
    required this.width,
    required this.height,
    this.thumbnailUrl,
    this.httpHeaders,
    this.placeholderBuilder,
    this.loadingBuilder,
    this.volume = 0,
    this.loop = true,
    this.enableHardwareAcceleration,
    this.onStart,
    this.onError,
    this.toggleAlignment = Alignment.bottomLeft,
    this.togglePadding = const EdgeInsets.all(8),
    this.toggleIconSize = 18,
    this.backgroundColor = Colors.black,
  });

  /// Remote URL or local file path for the preview clip.
  final String videoUrl;

  /// Fixed width of the preview container.
  final double width;

  /// Fixed height of the preview container.
  final double height;

  /// Optional thumbnail URL used by the default placeholder.
  final String? thumbnailUrl;

  /// Optional HTTP headers sent when [videoUrl] or [thumbnailUrl] is HTTP(S).
  final Map<String, String>? httpHeaders;

  /// Custom placeholder shown when the preview is not playing.
  final WidgetBuilder? placeholderBuilder;

  /// Custom loading indicator shown while the preview is buffering/starting.
  final WidgetBuilder? loadingBuilder;

  /// Preview playback volume (`0`–`100`). Defaults to muted (`0`).
  final double volume;

  /// Whether to loop preview playback continuously.
  final bool loop;

  /// Overrides hardware acceleration. Defaults to `isAndroid()`.
  final bool? enableHardwareAcceleration;

  /// Optional callback invoked when preview playback starts.
  final VoidCallback? onStart;

  /// Optional callback invoked when loading or playing the preview fails.
  final void Function(String message)? onError;

  /// Placement of the play/pause toggle button overlay.
  final Alignment toggleAlignment;

  /// Padding around the play/pause toggle button overlay.
  final EdgeInsetsGeometry togglePadding;

  /// Icon size of the play/pause toggle button.
  final double toggleIconSize;

  /// Fill color behind the video surface and default placeholder.
  final Color backgroundColor;

  @override
  State<VideoPreviewWidget> createState() => _VideoPreviewWidgetState();
}

class _VideoPreviewWidgetState extends State<VideoPreviewWidget> {
  late final Player _player;
  late final VideoController _videoController;

  bool _isActive = false;
  bool _isPlaying = false;
  StreamSubscription<bool>? _playSubscription;
  StreamSubscription<String>? _errorSubscription;

  @override
  void initState() {
    super.initState();
    _player = Player(
      configuration: const PlayerConfiguration(
        title: 'Video Preview Player',
        logLevel: MPVLogLevel.error,
      ),
    );
    _videoController = VideoController(
      _player,
      configuration: VideoControllerConfiguration(
        enableHardwareAcceleration:
            widget.enableHardwareAcceleration ?? isAndroid(),
      ),
    );
    _player.setVolume(widget.volume);
    _playSubscription = _player.stream.playing.listen((playing) {
      if (mounted) {
        setState(() => _isPlaying = playing);
      }
    });
    _errorSubscription = _player.stream.error.listen((error) {
      if (mounted) {
        setState(() {
          _isActive = false;
          _isPlaying = false;
        });
      }
      widget.onError?.call(error);
    });
  }

  @override
  void didUpdateWidget(VideoPreviewWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.volume != widget.volume) {
      _player.setVolume(widget.volume);
    }
    if (oldWidget.videoUrl != widget.videoUrl && _isActive) {
      _isActive = false;
      _isPlaying = false;
      _player.pause();
    }
  }

  @override
  void dispose() {
    _playSubscription?.cancel();
    _errorSubscription?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePreview() async {
    if (_isActive) {
      setState(() => _isActive = false);
      await _player.pause();
      return;
    }

    widget.onStart?.call();
    setState(() => _isActive = true);
    try {
      final isNetwork = widget.videoUrl.startsWith('http');
      final media = isNetwork && widget.httpHeaders != null
          ? Media(widget.videoUrl, httpHeaders: widget.httpHeaders!)
          : Media(widget.videoUrl);
      await _player.open(media);
      await _player.setPlaylistMode(
        widget.loop ? PlaylistMode.loop : PlaylistMode.none,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isActive = false;
          _isPlaying = false;
        });
      }
      widget.onError?.call('Failed to load video preview: $e');
    }
  }

  Widget _buildPlaceholder(BuildContext context) {
    if (widget.placeholderBuilder != null) {
      return widget.placeholderBuilder!(context);
    }

    final thumbUrl = widget.thumbnailUrl;
    if (thumbUrl != null && thumbUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: thumbUrl,
        httpHeaders: widget.httpHeaders,
        fit: BoxFit.cover,
        errorWidget: (_, __, ___) => ColoredBox(color: widget.backgroundColor),
      );
    }
    return ColoredBox(color: widget.backgroundColor);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!_isPlaying) _buildPlaceholder(context),
          if (_isActive)
            Video(
              controller: _videoController,
              fill: widget.backgroundColor,
              controls: NoVideoControls,
            ),
          Align(
            alignment: widget.toggleAlignment,
            child: Padding(
              padding: widget.togglePadding,
              child: GestureDetector(
                onTap: _togglePreview,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(128),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isActive ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: widget.toggleIconSize,
                  ),
                ),
              ),
            ),
          ),
          if (_isActive && !_isPlaying)
            widget.loadingBuilder?.call(context) ??
                const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
