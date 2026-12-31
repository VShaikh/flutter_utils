import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Blurs [child] when the app becomes inactive or paused.
class AppLifecycleOverlay extends StatefulWidget {
  const AppLifecycleOverlay({
    super.key,
    required this.child,
    this.enabled = true,
    this.initiallyBlurred = false,
    this.blurSigma = 20,
    this.overlayColor,
    this.onInactive,
  });

  final Widget child;
  final bool enabled;
  final bool initiallyBlurred;
  final double blurSigma;
  final Color? overlayColor;
  final VoidCallback? onInactive;

  @override
  State<AppLifecycleOverlay> createState() => _AppLifecycleOverlayState();
}

class _AppLifecycleOverlayState extends State<AppLifecycleOverlay> with WidgetsBindingObserver {
  late bool _shouldBlur = widget.initiallyBlurred;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isInactive = state == AppLifecycleState.inactive || state == AppLifecycleState.paused;
    if (isInactive) {
      widget.onInactive?.call();
    }
    if (mounted) {
      setState(() => _shouldBlur = isInactive);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || !_shouldBlur) {
      return widget.child;
    }

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: widget.blurSigma,
              sigmaY: widget.blurSigma,
            ),
            child: ColoredBox(
              color: widget.overlayColor ?? Colors.grey.shade200.withValues(alpha: 0.75),
            ),
          ),
        ),
      ],
    );
  }
}
