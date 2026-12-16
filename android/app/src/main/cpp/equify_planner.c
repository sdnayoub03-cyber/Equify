#include <stdint.h>
#include <limits.h>

/* Attribue UNE corvee au membre disponible le moins charge.
 * charges[] : points deja attribues a chaque membre.
 * disponibles[] : 1 si disponible, 0 sinon.
 * n : nombre de membres, points : poids de la nouvelle corvee.
 * Retour : indice du membre (0...n-1), -1 si aucun, -2 si erreur.
 * En cas de succes, le tableau charges est mis a jour.
 */
int32_t equify_attribuer(int32_t charges[], const int32_t disponibles[],
                        int32_t n, int32_t points) {
    if (charges == 0 || disponibles == 0 || n <= 0 || points <= 0)
        return -2;

    int32_t meilleur = -1;

    for (int32_t i = 0; i < n; i++) {
        if (charges[i] < 0 || (disponibles[i] != 0 && disponibles[i] != 1))
            return -2;
        if (disponibles[i] == 1 &&
            (meilleur == -1 || charges[i] < charges[meilleur])) {
            meilleur = i;
        }
    }

    if (meilleur == -1)
        return -1;
    if (charges[meilleur] > INT32_MAX - points)
        return -2;

    charges[meilleur] += points;
    return meilleur;
}

/* Programme de demonstration sur PC.
 * gcc -std=c11 -DEQUIFY_DEMO equify_planner.c -o repartition
 */
#ifdef EQUIFY_DEMO
#include <stdio.h>
int main(void) {
    int32_t charges[] = {30, 20, 10, 40};
    int32_t disponibles[] = {1, 1, 1, 1};
    int32_t corvees[] = {30, 20, 10}; /* Les plus difficiles d'abord. */
    const char *noms[] = {"Papa", "Maman", "Enfant 1", "Enfant 2"};

    for (int i = 0; i < 3; i++) {
        int32_t membre = equify_attribuer(charges, disponibles, 4, corvees[i]);
        if (membre >= 0) {
            printf("Corvee %d (%d points) : %s\n", i + 1, corvees[i], noms[membre]);
        } else {
            printf("Corvee %d : aucune attribution (%d)\n", i + 1, membre);
        }
    }

    puts("\nCharges finales :");
    for (int i = 0; i < 4; i++)
        printf("%s : %d points\n", noms[i], charges[i]);
    return 0;
}
#endif
