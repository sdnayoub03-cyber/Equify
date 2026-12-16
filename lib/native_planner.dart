import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';

typedef _CAttribution = Int32 Function(Pointer<Int32>, Pointer<Int32>, Int32, Int32);
typedef _DartAttribution = int Function(Pointer<Int32>, Pointer<Int32>, int, int);

class NativePlanner {
  static final _DartAttribution _attribuer =
      DynamicLibrary.open('libequify_planner.so')
          .lookupFunction<_CAttribution, _DartAttribution>('equify_attribuer');

  /// Retourne l'indice recommandé, ou -1 si personne n'est disponible.
  /// La fonction C ne modifie que les copies locales des charges.
  static int attribuer(List<int> charges, List<bool> disponibles, int points) {
    if (!Platform.isAndroid && !Platform.isLinux) {
      throw UnsupportedError('Simulation C disponible sur Android (Linux pour les tests).');
    }
    if (charges.isEmpty || charges.length != disponibles.length ||
        charges.length > 2147483647 || points <= 0 || points > 2147483647 ||
        charges.any((value) => value < 0 || value > 2147483647)) {
      throw ArgumentError('Données de répartition invalides');
    }

    final cCharges = calloc<Int32>(charges.length);
    try {
      final cDisponibles = calloc<Int32>(charges.length);
      try {
        for (var i = 0; i < charges.length; i++) {
          cCharges[i] = charges[i];
          cDisponibles[i] = disponibles[i] ? 1 : 0;
        }
        final index = _attribuer(cCharges, cDisponibles, charges.length, points);
        if (index == -2) throw StateError('Données ou addition invalides.');
        if (index < -1 || index >= charges.length) throw StateError('Résultat C invalide.');
        if (index >= 0) charges[index] = cCharges[index];
        return index;
      } finally {
        calloc.free(cDisponibles);
      }
    } finally {
      calloc.free(cCharges);
    }
  }
}
