/**
 * 5D-D2c, lot B : politique de la garde contre la sélection automatique de tarif (décision Q-T5).
 *
 * Toute exception est NOMINATIVE (fichier, module, forme d'accès, symboles) et justifiée ; aucune exception par motif de
 * chemin (pas de « tous les tests »). Une exception sans usage correspondant est refusée (liste toujours exacte).
 * Ajouter une exception exige une décision explicite de François (voir docs/step-5/5D_D2C_LOT_B_GARDE_DENDRO.md).
 *
 * Hors périmètre : le devenir du catalogue 0010 (`ref.volume_tariff_version`) — question R-11, non arbitrée.
 */
import type { GuardPolicy } from './dendro-guard.ts';

export const DENDRO_GUARD_POLICY: GuardPolicy = {
  packageSpecifiers: { '@foret/dendro': 'dendro', '@foret/volume-tariff': 'volume-tariff' },
  packageDirectories: { 'packages/dendro': 'dendro', 'packages/volume-tariff': 'volume-tariff' },
  forbiddenSymbols: {
    // computeVolume appelle selectTariff ; computeInventoryUnit appelle computeVolume (dès que `volume` est fourni).
    dendro: ['computeVolume', 'computeInventoryUnit'],
    // selectTariff choisit seul un tarif ACTIVE parmi ceux fournis.
    'volume-tariff': ['selectTariff'],
  },
  exceptions: [
    // ---------------------------------------------------------- moteur historique lui-même (comportement inchangé)
    {
      file: 'packages/volume-tariff/src/tariff.ts', module: 'volume-tariff', access: 'DEFINITION', symbols: ['selectTariff'], category: 'MOTEUR_HISTORIQUE',
      justification: 'Définition historique de selectTariff (non modifiée ; conservée pour les résultats historiques, Q-T5).',
    },
    {
      file: 'packages/volume-tariff/src/index.ts', module: 'volume-tariff', access: 'STAR_REEXPORT', symbols: [], category: 'MOTEUR_HISTORIQUE',
      justification: 'API publique historique de @foret/volume-tariff (export * de ./types.ts et ./tariff.ts), non modifiée.',
    },
    {
      file: 'packages/dendro/src/volume.ts', module: 'volume-tariff', access: 'NAMED_IMPORT', symbols: ['selectTariff'], category: 'MOTEUR_HISTORIQUE',
      justification: 'computeVolume historique : seul appelant de selectTariff (déprécié pour les nouveaux calculs, Q-T5).',
    },
    {
      file: 'packages/dendro/src/volume.ts', module: 'dendro', access: 'DEFINITION', symbols: ['computeVolume'], category: 'MOTEUR_HISTORIQUE',
      justification: 'Définition historique de computeVolume (non modifiée).',
    },
    {
      file: 'packages/dendro/src/compute.ts', module: 'dendro', access: 'NAMED_IMPORT', symbols: ['computeVolume'], category: 'MOTEUR_HISTORIQUE',
      justification: 'computeInventoryUnit historique appelle computeVolume (comportement mathématique inchangé).',
    },
    {
      file: 'packages/dendro/src/compute.ts', module: 'dendro', access: 'DEFINITION', symbols: ['computeInventoryUnit'], category: 'MOTEUR_HISTORIQUE',
      justification: 'Définition historique de computeInventoryUnit (non modifiée).',
    },
    {
      file: 'packages/dendro/src/index.ts', module: 'dendro', access: 'NAMED_REEXPORT', symbols: ['computeVolume', 'computeInventoryUnit'], category: 'MOTEUR_HISTORIQUE',
      justification: 'API publique historique de @foret/dendro, non modifiée ; tout NOUVEL import de ces symboles reste refusé par la garde.',
    },
    {
      file: 'packages/dendro/src/index.ts', module: 'dendro', access: 'STAR_REEXPORT', symbols: [], category: 'MOTEUR_HISTORIQUE',
      justification: 'export * from ./types.ts (types seulement) dans l’API historique de @foret/dendro.',
    },
    // ---------------------------------------------------------- tests historiques (exceptions nominatives, fichier par fichier)
    {
      file: 'packages/volume-tariff/test/tariff.test.ts', module: 'volume-tariff', access: 'NAMED_IMPORT', symbols: ['selectTariff'], category: 'TEST_HISTORIQUE',
      justification: 'Tests T* du moteur historique de tarifs : vérifient selectTariff lui-même (non-régression).',
    },
    {
      file: 'packages/dendro/test/helpers.ts', module: 'dendro', access: 'NAMED_IMPORT', symbols: ['computeInventoryUnit'], category: 'TEST_HISTORIQUE',
      justification: 'Aide des tests D-* de @foret/dendro (dont le chemin volume historique) : non-régression du moteur historique.',
    },
    {
      file: 'packages/dendro/test/methods.test.ts', module: 'dendro', access: 'NAMED_IMPORT', symbols: ['computeInventoryUnit'], category: 'TEST_HISTORIQUE',
      justification: 'Tests des méthodes d’inventaire de @foret/dendro (non-régression).',
    },
    {
      file: 'packages/dendro/test/validation.test.ts', module: 'dendro', access: 'NAMED_IMPORT', symbols: ['computeInventoryUnit'], category: 'TEST_HISTORIQUE',
      justification: 'Tests de validation des entrées de @foret/dendro (non-régression).',
    },
    {
      file: 'packages/caliper-inventory/test/caliper.test.ts', module: 'dendro', access: 'NAMED_IMPORT', symbols: ['computeInventoryUnit'], constraint: 'CALL_WITHOUT_VOLUME_ARGUMENT', category: 'TEST_HISTORIQUE',
      justification: 'CAL-42 : vérifie que N/ha et G/ha du moteur compas sont identiques à ceux de dendro ; appel SANS argument volume (aucune sélection de tarif possible).',
    },
  ],
  dependencyExceptions: [
    { dependent: '@foret/caliper-inventory', dependency: '@foret/dendro', justification: 'basalAreaM2 seulement (la couche symboles refuse computeVolume et computeInventoryUnit dans src/).' },
    { dependent: '@foret/dendro', dependency: '@foret/volume-tariff', justification: 'moteur historique (computeVolume).' },
    { dependent: '@foret/testing', dependency: '@foret/volume-tariff', justification: 'fixture syntheticTariff : import de type seulement.' },
  ],
};
