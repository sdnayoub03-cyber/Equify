#include <stdint.h>
#include <stdio.h>

#define OBJECTIF 100
#define DUREE_CYCLE 14

/* 0 = en course; 1 = repos debloque; 2 = repos actif; -1 = donnees invalides.
 * Le serveur fournit les points et confirme l'activation du repos.
 */
int32_t equify_etat_defi(int64_t points, int32_t repos_actif) {
    if (points < 0 || (repos_actif != 0 && repos_actif != 1)) return -1;
    if (repos_actif == 1) return 2;
    if (points >= OBJECTIF) return 1;
    return 0;
}

int32_t equify_points_restants(int64_t points) {
    if (points < 0) return -1;
    if (points >= OBJECTIF) return 0;
    return OBJECTIF - (int32_t)points;
}

/* Jour civil 0 = 5 janvier 2026, lundi.
 * Le modulo est normalise aussi pour les dates anterieures a ce lundi.
 */
int32_t equify_jour_cycle(int32_t jour) {
    return ((jour % DUREE_CYCLE) + DUREE_CYCLE) % DUREE_CYCLE;
}

#ifdef EQUIFY_DEMO
int main(void) {
    int points[4] = {100, 80, 65, 30};
    int repos[4] = {0, 0, 0, 0};
    int cycle_precedent = 0;
    int jour = 8;
    const int objectif = OBJECTIF;
    printf("Jour %d du cycle (objectif : %d)\n", equify_jour_cycle(jour)+1, objectif);
    for (int i = 0; i < 4; i++) {
        printf("Membre %d : %d pts, %d pts restants, etat %d\n",
          i+1, points[i], equify_points_restants(points[i]), equify_etat_defi(points[i],repos[i]));
    }
    if (equify_etat_defi(points[0],repos[0]) == 1) {
        repos[0] = 1; /* Simulation locale d'un choix volontaire. */
        puts("Membre 1 : repos active.");
    }
    jour = 14;
    int nouveau_cycle = jour / DUREE_CYCLE;
    if (nouveau_cycle != cycle_precedent) {
        for (int i = 0; i < 4; i++) {
            points[i] = 0;
            repos[i] = 0;
        }
        cycle_precedent = nouveau_cycle;
    }
    printf("Nouveau cycle %d : %d, %d, %d, %d points.\n",
           cycle_precedent,points[0],points[1],points[2],points[3]);
    return 0;
}
#endif
