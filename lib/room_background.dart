import 'package:flutter/material.dart';

const roomDayAsset = 'assets/backgrounds/room_day.jpg';
const roomNightAsset = 'assets/backgrounds/room_night.jpg';

/// Tied directly to the inherited theme, so changing the existing dark-mode
/// preference updates the illustration without creating a second preference.
String roomAssetFor(Brightness brightness) =>
    brightness == Brightness.dark ? roomNightAsset : roomDayAsset;

/// Fixed local wallpaper, behind the scrollable content. A readability layer
/// keeps controls and labels legible independently of the original artwork.
class RoomBackdrop extends StatelessWidget {
  const RoomBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final asset = roomAssetFor(theme.brightness);
    final surface = theme.scaffoldBackgroundColor;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: ExcludeSemantics(child: IgnorePointer(
            child: Image.asset(
              asset,
              key: ValueKey('wallpaper-$asset'),
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, __, ___) => ColoredBox(color: surface),
            ),
          )),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ColoredBox(color: surface.withValues(alpha: dark ? .72 : .90)),
          ),
        ),
        child,
      ],
    );
  }
}

/// The full-color room illustration remains visible in the feature area.
/// The phone proportions are respected without stretching either source.
class RoomHero extends StatelessWidget {
  const RoomHero({
    super.key,
    this.height = 180,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
  });

  final double height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final asset = roomAssetFor(theme.brightness);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: ClipRRect(
          borderRadius: borderRadius,
          child: SizedBox(
            width: double.infinity,
            height: height,
            child: Image.asset(
              asset,
              key: ValueKey('hero-$asset'),
              fit: BoxFit.cover,
              alignment: theme.brightness == Brightness.dark
                  ? Alignment.center : const Alignment(0, .20),
              filterQuality: FilterQuality.high,
              errorBuilder: (_, __, ___) =>
                  ColoredBox(color: theme.colorScheme.surfaceContainer),
            ),
          ),
        ),
      ),
    );
  }
}
