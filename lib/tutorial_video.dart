import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

const tutorialVideoAsset = 'assets/tutorial/equify_tutorial_fr.mp4';
const tutorialPosterAsset = 'assets/tutorial/equify_tutorial_poster.jpg';

/// The introduction is shown once per account, per device.
String tutorialSeenKey(String userId) => 'equify.video_intro.v2.$userId';

bool hasSeenTutorial(SharedPreferences prefs, String userId) =>
    prefs.getBool(tutorialSeenKey(userId)) ?? false;

/// Does not mount the private household screen until the introduction is closed.
class TutorialGate extends StatefulWidget {
  const TutorialGate({super.key, required this.userId, required this.prefs,
    required this.child, this.tutorialBuilder});

  final String userId;
  final SharedPreferences prefs;
  final Widget child;

  /// Injectable player view so the first-login flow can be tested without codecs.
  final Widget Function(VoidCallback onClose)? tutorialBuilder;

  @override State<TutorialGate> createState() => _TutorialGateState();
}

class _TutorialGateState extends State<TutorialGate> {
  late bool seen = hasSeenTutorial(widget.prefs, widget.userId);

  @override
  void didUpdateWidget(covariant TutorialGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId || oldWidget.prefs != widget.prefs) {
      seen = hasSeenTutorial(widget.prefs, widget.userId);
    }
  }

  Future<void> remember(String userId) async {
    try { await widget.prefs.setBool(tutorialSeenKey(userId), true); }
    catch (_) { /* A storage failure must not prevent signing in. */ }
  }

  void closeTutorial() {
    if (seen || !mounted) return;
    final userId = widget.userId;
    setState(() => seen = true);
    unawaited(remember(userId));
  }

  @override
  Widget build(BuildContext context) {
    if (seen) return widget.child;
    return widget.tutorialBuilder?.call(closeTutorial) ??
        TutorialVideoPage(onClose: closeTutorial);
  }
}

class TutorialVideoPage extends StatefulWidget {
  const TutorialVideoPage({super.key, required this.onClose, this.replay = false});
  final VoidCallback onClose;
  final bool replay;

  @override State<TutorialVideoPage> createState() => _TutorialVideoPageState();
}

class _TutorialVideoPageState extends State<TutorialVideoPage> with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  bool _failed = false;
  bool _closing = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _load();
  }

  Future<void> _load() async {
    final c = VideoPlayerController.asset(tutorialVideoAsset);
    _controller = c;
    try {
      await c.initialize();
      if (!mounted || _closing || _controller != c) return;
      await c.setLooping(false);
      if (!mounted || _closing || _controller != c) return;
      if (_foreground) await c.play();
      if (mounted && !_closing) setState(() => _failed = false);
    } catch (_) {
      if (mounted && !_closing) setState(() => _failed = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground && _controller?.value.isInitialized == true) {
      unawaited(_pauseSafely());
    }
  }

  Future<void> _pauseSafely() async {
    try { await _controller?.pause(); } catch (_) {}
  }

  Future<void> _toggle() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized || _closing) return;
    try {
      if (c.value.isPlaying) {
        await c.pause();
      } else {
        if (c.value.duration > Duration.zero &&
            c.value.position >= c.value.duration) {
          await c.seekTo(Duration.zero);
        }
        await c.play();
      }
    } catch (_) {
      if (mounted && !_closing) setState(() => _failed = true);
    }
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    unawaited(_pauseSafely());
    widget.onClose();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final c = _controller;
    _controller = null;
    if (c != null) unawaited(c.dispose());
    super.dispose();
  }

  String _time(Duration d) {
    final total = math.max(0, d.inSeconds);
    return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
  }

  Widget _transcript(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20), children: [
      const Icon(Icons.info_outline, size: 42),
      const SizedBox(height: 8),
      Text('Le lecteur vidéo est indisponible', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      const Text('Voici le guide de démarrage :'),
      const SizedBox(height: 12),
      const Text('1. Crée un foyer ou rejoins-en un avec un code.'),
      const SizedBox(height: 12),
      const Text('2. Le créateur peut inviter trois personnes ou davantage. Chaque invité crée son propre compte.'),
      const SizedBox(height: 12),
      const Text('3. L’administrateur ajoute les corvées et lance la répartition dans Planning.'),
      const SizedBox(height: 12),
      const Text('4. Valide tes tâches dans Aujourd’hui, gagne des points et ajoute une photo si tu le souhaites.'),
      const SizedBox(height: 12),
      const Text('5. Dans Foyer, retrouve les membres, le classement et les demandes.'),
      const SizedBox(height: 12),
      const Text('6. Les alertes et réglages sont en haut. Les prêts sont dans Foyer.'),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.replay ? 'Guide vidéo' : 'Bienvenue dans Equify'),
        automaticallyImplyLeading: widget.replay,
        actions: [TextButton(onPressed: _close, child: Text(widget.replay ? 'Fermer' : 'Passer'))],
      ),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(children: [
          if (_failed || c == null)
            Expanded(child: _transcript(context))
          else
            Expanded(child: ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: c,
              builder: (context, value, _) {
                if (value.hasError) return _transcript(context);
                final ready = value.isInitialized;
                return Column(children: [
                  Expanded(child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: Center(child: AspectRatio(
                      aspectRatio: ready && value.aspectRatio > 0 ? value.aspectRatio : 9 / 16,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: ColoredBox(color: scheme.surfaceContainerLow,
                          child: Stack(fit: StackFit.expand, children: [
                            if (ready) VideoPlayer(c) else Image.asset(tutorialPosterAsset, fit: BoxFit.contain),
                            if (!ready) const Center(child: CircularProgressIndicator()),
                          ]),
                        ),
                      ),
                    )),
                  )),
                  Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
                    child: Row(children: [
                      IconButton(
                        tooltip: value.isPlaying ? 'Mettre en pause' : 'Lire la vidéo',
                        icon: Icon(value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                        onPressed: ready ? _toggle : null,
                      ),
                      if (ready) Expanded(child: VideoProgressIndicator(
                        c, allowScrubbing: true,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        colors: VideoProgressColors(playedColor: scheme.primary,
                          backgroundColor: scheme.surfaceContainerHighest),
                      )) else const Expanded(child: LinearProgressIndicator()),
                      IconButton(
                        tooltip: value.volume == 0 ? 'Activer le son' : 'Couper le son',
                        icon: Icon(value.volume == 0 ? Icons.volume_off : Icons.volume_up),
                        onPressed: ready ? () async {
                          try { await c.setVolume(value.volume == 0 ? 1.0 : 0.0); } catch (_) {}
                        } : null,
                      ),
                      const SizedBox(width: 4),
                      Text(ready ? '${_time(value.position)} / ${_time(value.duration)}' : '0:00',
                        style: Theme.of(context).textTheme.labelSmall),
                    ]),
                  ),
                ]);
              },
            )),
          Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: SizedBox(width: double.infinity, child: FilledButton(
              onPressed: _close,
              child: Text(widget.replay ? 'Retour à Equify' : 'Commencer'),
            )),
          ),
        ]),
      ))),
    );
  }
}
