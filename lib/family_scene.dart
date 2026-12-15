import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

const familyVideoAsset = 'assets/family/family_3d.mp4';
const familyPosterAsset = 'assets/family/family_3d_poster.jpg';

/// A locally packaged, silent, actual 3D character animation. No network or
/// control surface. Use its poster when reduced motion or playback is unavailable.
class FamilyScene extends StatefulWidget {
  const FamilyScene({
    super.key,
    this.height = 180,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
  });

  final double height;
  final BorderRadius borderRadius;

  @override
  State<FamilyScene> createState() => _FamilySceneState();
}

class _FamilySceneState extends State<FamilyScene>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _failed = false;
  bool _allowed = false;
  bool _foreground = true;
  bool _syncing = false;
  bool _resync = false;

  bool get _shouldPlay => _allowed && _foreground && !_failed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _allowed = TickerMode.of(context) &&
        !(MediaQuery.maybeOf(context)?.disableAnimations ?? false);
    unawaited(_syncPlayback());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    setState(() => _foreground = state == AppLifecycleState.resumed);
    unawaited(_syncPlayback());
  }

  /// Serialize asynchronous native calls, including a route or accessibility
  /// preference changing while the video is still being initialized.
  Future<void> _syncPlayback() async {
    if (_syncing) {
      _resync = true;
      return;
    }
    _syncing = true;
    try {
      do {
        _resync = false;
        if (!mounted) return;
        if (_shouldPlay && _controller == null) {
          final controller = VideoPlayerController.asset(
            familyVideoAsset,
            videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
          );
          _controller = controller;
          await controller.initialize();
          if (!mounted || _controller != controller) return;
          await controller.setLooping(true);
          if (!mounted || _controller != controller) return;
          await controller.setVolume(0);
          if (!mounted || _controller != controller) return;
          setState(() => _ready = true);
        }
        final controller = _controller;
        if (controller != null && _ready && !_failed) {
          if (_shouldPlay) {
            await controller.play();
          } else {
            await controller.pause();
          }
        }
      } while (_resync && mounted);
    } catch (_) {
      // A missing or unsupported codec must never prevent access to Equify.
      if (mounted) setState(() => _failed = true);
      final controller = _controller;
      _controller = null;
      if (controller != null) await _disposeSafely(controller);
    } finally {
      _syncing = false;
    }
  }

  Future<void> _disposeSafely(VideoPlayerController controller) async {
    try { await controller.dispose(); } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final controller = _controller;
    _controller = null;
    if (controller != null) unawaited(_disposeSafely(controller));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final showVideo = _ready && _shouldPlay && controller != null &&
        controller.value.isInitialized && controller.value.size.width > 0 &&
        controller.value.size.height > 0;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: ClipRRect(
            borderRadius: widget.borderRadius,
            child: SizedBox(
              height: widget.height,
              width: double.infinity,
              child: ColoredBox(
                color: const Color(0xff155f65),
                child: Stack(fit: StackFit.expand, children: [
                  Image.asset(familyPosterAsset, fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                    filterQuality: FilterQuality.medium),
                  if (showVideo && controller != null)
                    FittedBox(
                      fit: BoxFit.cover,
                      alignment: Alignment.bottomCenter,
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        width: controller.value.size.width,
                        height: controller.value.size.height,
                        child: VideoPlayer(controller),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
