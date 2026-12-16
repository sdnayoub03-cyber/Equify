import 'dart:ffi';
import 'dart:io';

typedef _CEtat = Int32 Function(Int64, Int32);
typedef _DEtat = int Function(int, int);
typedef _CReste = Int32 Function(Int64);
typedef _DReste = int Function(int);

/// C calcule l'affichage, jamais l'autorisation de repos.
class NativeChallenge {
  static const objective = 100;
  static final _lib = DynamicLibrary.open('libequify_challenge.so');
  static final _etat = _lib.lookupFunction<_CEtat, _DEtat>('equify_etat_defi');
  static final _reste = _lib.lookupFunction<_CReste, _DReste>('equify_points_restants');

  static int state(int points, bool resting) {
    if (Platform.isAndroid || Platform.isLinux) {
      try { return _etat(points, resting ? 1 : 0); } catch (_) {}
    }
    return resting ? 2 : points < 0 ? -1 : points >= objective ? 1 : 0;
  }

  static int remaining(int points) {
    if (Platform.isAndroid || Platform.isLinux) {
      try { return _reste(points); } catch (_) {}
    }
    return points < 0 ? -1 : points >= objective ? 0 : objective - points;
  }
}
