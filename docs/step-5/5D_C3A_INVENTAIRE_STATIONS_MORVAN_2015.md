# Étape 5D-C3a B — Inventaire du guide de stations « morvan-2015 » (document de revue, généré)

Inventaire : `sources/corpus/inventory/fr-stations-morvan-2015.inventory.json` (schéma stations-guide-inventory-v1). Document `stations-guide-morvan-2015`, couche texte : text, mode de lecture : **MACHINE_TEXT_CHECKED**.

**Statut : UNREVIEWED, aucune validation humaine.** Deux lectures par l'IA : clé — AI_FIRST_PASS = lecture à l’écran des pp. 20-21 ; AI_SECOND_PASS = confrontation à la couche texte, aucun écart (coquille « explosé au nord » conservée telle qu’imprimée) ; fiches — AI_FIRST_PASS = extraction vectorielle (texte visible, gras, cases de fertilité colorées) ; AI_SECOND_PASS = lecture à l’écran des 13 fiches, aucun écart. Aucune règle, aucun seuil, aucune recommandation pour les Combes ; aucune unité rattachée aux Combes (question DC3-01 ouverte). Ouvrage protégé : extraits courts, usage personnel, export bloqué.

Portée : Zone de validité : massif du Morvan selon le guide ; communes Combes absentes (DC3-01 ouvert).

## Notes de lecture

- Texte invisible (blanc) présent dans les tableaux des unités 2, 3 et 4 (reste de copie de l’unité 1) : exclu, seules les cases visibles sont relevées.
- Fertilité : deux cases colorées = deux classes cochées sur la fiche ; aucune interprétation (fourchette ou alternative) n’est faite.
- Gras : relevé tel qu’imprimé (printed_bold), sans interprétation ; « ** » dans raw marque le gras.

## Non inventorié à ce stade

- Peuplement et végétation, localisation, sols, facteurs favorables et limitants, précautions, intérêt écologique des fiches (schéma § 7 : unit_attribute).
- Nature des critères de la clé (key_criterion_kind) : non attribuée.
- Aire de validité (liste des communes) : relevée au cadrage § 7, non transcrite ici.

## Clé de détermination

- **Proposition 1** (p. fichier 22) : vallon immédiatement le long des ruisseaux, niveau de source sur versant ou replat, zone marécageuse. ; Présence voir abondance d'aulne glutineux ou de bouleaux. ; Sol très humide ou gorgé d'eau. *(note : En cas de doute sur la topographie, se rattacher aux autres propositions (2, 3 et 4).)*
  - Absence ou rareté de molinie, bouleau pubescent, sphaignes et jonc sylvatique.
    - Sol sain ne présentant pas de taches rouilles et grises près de la surface ou noire ou grises. → **unité 1**
    - Sol avec taches rouilles et grises près de la surface ou uniformément noir, tachant les doigts, mais sur une épaisseur inférieure à 40 cm généralement. → **unité 2**
  - Présence voire abondance de molinie, bouleau pubescent, sphaignes ou jonc sylvatique. ; Sol noirâtre dès la surface (tourbe ou anmoor) sur une épaisseur supérieure à 40 cm. → **unité 3**
- **Proposition 2** (p. fichier 22) : Éboulis instables de blocs ou de cailloux sur versant à pente forte des vallées encaissées. ; Peuplements naturels d'érables, de tilleuls et de frêne, souvent dominés par le charme.
  - Présence voire abondance d'espèces de milieu acide → voir propositions 3, 4 *(note : Voir propositions suivantes (3 et 4))*
  - Absence ou rareté d'espèces de milieu acide. → **unité 4**
- **Proposition 3** (p. fichier 22) : Autres situations topographiques. ; Altitude généralement supérieure à 700 m, pouvant descendre jusqu'à 500 m en versant pentu et encaissé, explosé au nord. ; Peuplements naturels de hêtre ou de hêtre et érable sycomore, fréquemment substitués par des peuplements résineux.
  - Présence voire abondance d'au moins l'une des espèces suivantes : millet diffus, jacinthe des bois, fougère femelle, fougère mâle, fougère dilatée, sceau de Salomon. ; Présence possible de l'érable sycomore. → **unité 5**
  - Présence voire abondance de myrtille, canche flexueuse, leucobryum glauque. ; Absence ou rareté de millet diffus, jacinthe des bois, fougère mâle, fougère femelle, fougère dilatée, sceau de Salomon. ; Absence de l'érable sycomore. → **unité 6**
- **Proposition 4** (p. fichier 22) : Autres situations topographiques. ; Altitude inférieure à 700 m. ; Peuplements naturels de chênes, hêtre et charme.
  - Absence ou rareté de canche flexueuse, fougère aigle, molinie, houlque molle, polytric élégant, callune, leucobryum glauque. ; Présence voire abondance d'au moins une des espèces suivantes : millet diffus, canche cespiteuse, autres fougères, pâturin de Chaix, lierre grimpant, lamier jaune.
    - Sol sain ne présentant pas de taches d'hydromorphie ocre-rouilles ou rouilles et grises à moins de 50 cm de profondeur.
      - Présence d'au moins une des espèces suivantes : primevère, lierre terrestre, compagnon rouge, géranium herbe à Robert, parisette. → **unité 7**
      - Absence ou rareté de primevère, lierre terrestre, compagnon rouge, géranium herbe à Robert, parisette. → **unité 8**
    - Sol présentant à moins de 50 cm de profondeur des taches d'hydromorphie ocre-rouilles ou rouille et grises. ; Légère dépression de plateau ou bas de versant à pente faible. → **unité 9**
  - Présence voire abondance d'au moins une des espèces suivantes : canche flexueuse, molinie, houlque molle, polytric élégant, fougère aigle.
    - Sol sain ne présentant pas de taches d'hydromorphie ocre-rouilles ou rouilles-grises à moins de 50 cm de profondeur
      - Sol profond ou faisant plus de 30 cm d'épaisseur.
        - Présence voire abondance d'une des espèces suivantes : lierre grimpant, luzule poilue, autres fougères, oxalide petite oseille, millet diffus ; Absence ou rareté de myrtille, callune, leucobryum glauque, hypne de Schréber. → **unité 10**
        - Absence ou rareté de lierre grippant, millet diffus, luzule poilue, autres fougères, oxalide petite oseille. ; Présence possible de myrtille, callune, leucobryum glauque, hypne de Schréber. → **unité 11**
      - Sol superficiel sur escarpement rocheux. ; Peuplements rabougris. → **unité 12**
    - Sol présentant à moins de 50 cm de profondeur des taches d'hydromorphie ocre-rouilles ou rouille-grises. → **unité 13**

## Fiches d'unité (fertilité : échelle Très bonne / Bonne / Moyenne / Faible / Très faible)

### Unité 1 — Aulnaie-frênaie riche de bords des eaux ou de source

Page fichier 24 (imprimée 22). Codes du catalogue : 4111 h - 4111 m. Fertilité marquée : **Bonne** (AI_FIRST_PASS (case colorée détectée dans le dessin vectoriel) ; seconde lecture à l’écran concordante).

| Objectif | Conseillées | Possibles | À éviter |
| --- | --- | --- | --- |
| Production ligneuse | aulne glutineux, frêne ⁽1⁾ | érable sycomore hors sol engorgé | peupliers, résineux |
| Valeur patrimoniale | **aulne glutineux**, **frêne**, **érable sycomore**, bouleau verruqueux, sorbier des oiseleurs, tremble, autres essences existantes | (vide dans la source) | (vide dans la source) |

⁽1⁾ sous réserve de l'évolution de la maladie due à chalara fraxinea

### Unité 2 — Aulnaie marécageuse

Page fichier 25 (imprimée 23). Codes du catalogue : 4122 - 4222. Fertilité marquée : **Moyenne** (AI_FIRST_PASS (case colorée détectée dans le dessin vectoriel) ; seconde lecture à l’écran concordante).

| Objectif | Conseillées | Possibles | À éviter |
| --- | --- | --- | --- |
| Production ligneuse | (vide dans la source) | aulne glutineux, autres essences existantes | chênes, feuillus précieux, peupliers, résineux |
| Valeur patrimoniale | **aulne glutineux**, bouleau pubescent, bouleau verruqueux, chêne pédonculé, cerisier à grappes | (vide dans la source) | (vide dans la source) |

### Unité 3 — Boulaie acide, marécageuse

Page fichier 26 (imprimée 24). Codes du catalogue : 4232 - 4233. Fertilité marquée : **Très faible** (AI_FIRST_PASS (case colorée détectée dans le dessin vectoriel) ; seconde lecture à l’écran concordante).

| Objectif | Conseillées | Possibles | À éviter |
| --- | --- | --- | --- |
| Production ligneuse | (vide dans la source) | essences existantes | autres feuillus résineux et notamment épicéa de Sitka. |
| Valeur patrimoniale | essences existantes | (vide dans la source) | (vide dans la source) |

### Unité 4 — Tillaie-érablaie-frênaie assez riches et de forte pente

Page fichier 27 (imprimée 25). Codes du catalogue : 2212 - 2213. Fertilité marquée : **Bonne** (AI_FIRST_PASS (case colorée détectée dans le dessin vectoriel) ; seconde lecture à l’écran concordante).

| Objectif | Conseillées | Possibles | À éviter |
| --- | --- | --- | --- |
| Production ligneuse | chêne sessile, érable plane, érable sycomore, frêne, tilleuls | douglas, mélèze d'Europe, merisier | (vide dans la source) |
| Valeur patrimoniale | charme, **chêne pédondulé**, **érable plane**, érable sycomore, **frêne**, hêtre, **merisier**, **tilleuls** | (vide dans la source) | (vide dans la source) |

### Unité 5 — Hêtraie montagnarde peu acide

Page fichier 28 (imprimée 26). Codes du catalogue : 1220 - 1230. Fertilité marquée : **Moyenne** (AI_FIRST_PASS (case colorée détectée dans le dessin vectoriel) ; seconde lecture à l’écran concordante).

| Objectif | Conseillées | Possibles | À éviter |
| --- | --- | --- | --- |
| Production ligneuse | douglas, hêtre, sapin pectiné | épicéa commun ⁽1⁾, érable sycomore ⁽2⁾, mélèze d'Europe | feuillus précieux |
| Valeur patrimoniale | bouleau verruqueux, chêne sessile, érable plane, érable sycomore, **hêtre**, sorbier des oiseleurs | (vide dans la source) | (vide dans la source) |

⁽1⁾ exposition Nord.

⁽2⁾ très bon comportement dans les stations les plus riches (à millet diffus).

### Unité 6 — Hêtraie montagnarde acide à très acide

Page fichier 29 (imprimée 27). Codes du catalogue : 1140 - 2243 N. Fertilité marquée : **Moyenne + Faible** (AI_FIRST_PASS (case colorée détectée dans le dessin vectoriel) ; seconde lecture à l’écran concordante).

| Objectif | Conseillées | Possibles | À éviter |
| --- | --- | --- | --- |
| Production ligneuse | douglas, hêtre, sapin pectiné | mélèze d’Europe et épicéa commun en exposition Nord. | chênes, feuillus précieux, pin sylvestre |
| Valeur patrimoniale | **hêtre** | (vide dans la source) | (vide dans la source) |

### Unité 7 — Chênaie-charmaie assez riche de fond de vallon et de bas de versant

Page fichier 30 (imprimée 28). Codes du catalogue : 3211-3212-3113. Fertilité marquée : **Très bonne + Bonne** (AI_FIRST_PASS (case colorée détectée dans le dessin vectoriel) ; seconde lecture à l’écran concordante).

| Objectif | Conseillées | Possibles | À éviter |
| --- | --- | --- | --- |
| Production ligneuse | chêne sessile, chêne pédonculé, érable plane, érable sycomore, frêne, merisier | chêne rouge, douglas, hêtre, mélèze d'Europe, tilleuls, orme des montagnes, orme lisse ⁽1⁾, sapin pectiné, robinier ⁽2⁾ | épicéa commun, noyers, peupliers |
| Valeur patrimoniale | **chêne pédonculé**, **chêne sessile**, **érable plane**, **érable sycomore**, **frêne**, **hêtre**, **merisier**, ormes, autres essences existantes | (vide dans la source) | (vide dans la source) |

⁽1⁾ Gestion conservatoire, fonds de vallon uniquement.

⁽2⁾ Prendre contact avec des spécialistes pour cette essence pionnière et « envahissante ».

### Unité 8 — Chênaie mixte-charmaie peu acide sur sol sain ou à hydromorphie profonde

Page fichier 31 (imprimée 29). Codes du catalogue : 2223-3223-3123M-2123M-3233. Fertilité marquée : **Bonne + Moyenne** (AI_FIRST_PASS (case colorée détectée dans le dessin vectoriel) ; seconde lecture à l’écran concordante).

| Objectif | Conseillées | Possibles | À éviter |
| --- | --- | --- | --- |
| Production ligneuse | chêne rouge, chêne sessile, douglas ⁽1⁾, hêtre ⁽1⁾, sapin pectiné ⁽1⁾ | alisier torminal, aulne glutineux ⁽2⁾, châtaignier ⁽1⁾, épicéa commun ⁽1⁾, érable champêtre, érable plane ⁽3⁾, érable sycomore ⁽3⁾, mélèze d’Europe, merisier ⁽1⁾, sapin nordmann, robinier ⁽4⁾ | frêne ⁽5⁾, noyer ⁽5⁾ |
| Valeur patrimoniale | aulne glutineux, bouleau verruqueux, **chêne pédonculé**, **chêne sessile**, **érable plane**, **érable sycomore**, **frêne**, **hêtre**, **merisier**, autres essences existantes | (vide dans la source) | (vide dans la source) |

⁽1⁾ Sauf situation de plateau

⁽2⁾ Dépression sur plateaux

⁽3⁾ En exposition fraîche

⁽4⁾ Prendre contact avec des personnes compétentes pour cette essence pionnière et « envahissante ».

⁽5⁾ Acidité

### Unité 9 — Chênaie mixte peu acide sur sol temporairement engorgé

Page fichier 32 (imprimée 30). Codes du catalogue : 2123 H - 3123 H - 3224. Fertilité marquée : **Bonne + Moyenne** (AI_FIRST_PASS (case colorée détectée dans le dessin vectoriel) ; seconde lecture à l’écran concordante).

| Objectif | Conseillées | Possibles | À éviter |
| --- | --- | --- | --- |
| Production ligneuse | chêne sessile | bouleau verruqueux | feuillus précieux, hêtre, résineux |
| Valeur patrimoniale | bouleau verruqueux, charme, **chêne pédonculé**, **chêne sessile**, tremble | (vide dans la source) | (vide dans la source) |

### Unité 10 — Chênaie-hêtraie-charmaie acide sur sol sain

Page fichier 33 (imprimée 31). Codes du catalogue : 3132 - 3231 - 2133 - 2233 - 2232. Fertilité marquée : **Moyenne** (AI_FIRST_PASS (case colorée détectée dans le dessin vectoriel) ; seconde lecture à l’écran concordante).

| Objectif | Conseillées | Possibles | À éviter |
| --- | --- | --- | --- |
| Production ligneuse | douglas, chêne sessile, sapin pectiné | alisier torminal, Chêne rouge, érable sycomore ⁽1⁾, mélèze d'Europe, hêtre, sapin Nordmann, robinier ⁽2⁾ | chêne pédonculé, Epicéa commun ⁽3⁾, Frêne ⁽4⁾, Merisier ⁽3⁾ |
| Valeur patrimoniale | alisier torminal, bouleau verruqueux, charme, chêne pédonculé, **chêne sessile**, érable plane, **érable sycomore**, **hêtre**, tremble | (vide dans la source) | (vide dans la source) |

⁽1⁾ En bas de versant sur sol bien alimenté en eau

⁽2⁾ Prendre contact avec des spécialistes pour cette essence pionnière et « envahissante

⁽3⁾ En peuplement pur

⁽4⁾ Fertilité insuffisante

### Unité 11 — Hêtraie-chênaie très acide

Page fichier 34 (imprimée 32). Codes du catalogue : 2143 - 2242 - 2243. Fertilité marquée : **Moyenne + Faible** (AI_FIRST_PASS (case colorée détectée dans le dessin vectoriel) ; seconde lecture à l’écran concordante).

| Objectif | Conseillées | Possibles | À éviter |
| --- | --- | --- | --- |
| Production ligneuse | hêtre, sapin pectiné, pin sylvestre, pin laricio de Corse | Chêne rouge ⁽1⁾, mélèze d’Europe, douglas ⁽1⁾, sapin de Nordmann ⁽1⁾, châtaignier | chênes, feuillus précieux |
| Valeur patrimoniale | bouleau verruqueux, chêne sessile, **hêtre**, sorbier des oiseleurs | (vide dans la source) | (vide dans la source) |

⁽1⁾ Sauf si sol très acide (présence de Leucobryum et Callune).

### Unité 12 — Chênaie sessiliflore, acide à très acide sur sol superficiel

Page fichier 35 (imprimée 33). Codes du catalogue : 2231/S - 2231/N - 2241. Fertilité marquée : **Très faible** (AI_FIRST_PASS (case colorée détectée dans le dessin vectoriel) ; seconde lecture à l’écran concordante).

| Objectif | Conseillées | Possibles | À éviter |
| --- | --- | --- | --- |
| Production ligneuse | essences existantes | pin laricio de Corse, pin sylvestre | feuillus précieux, hêtre, autres résineux |
| Valeur patrimoniale | alisier blanc, bouleau verruqueux, charme, chêne sessile, hêtre, autres essences existantes | (vide dans la source) | (vide dans la source) |

### Unité 13 — Chênaie mixte acide sur sol temporairement engorgé

Page fichier 36 (imprimée 34). Codes du catalogue : 2144 - 3134 - 2134. Fertilité marquée : **Moyenne + Faible** (AI_FIRST_PASS (case colorée détectée dans le dessin vectoriel) ; seconde lecture à l’écran concordante).

| Objectif | Conseillées | Possibles | À éviter |
| --- | --- | --- | --- |
| Production ligneuse | chêne pédonculé ⁽1⁾ | bouleau verruqueux, chêne pédonculé, chêne sessile, autres essences existantes | feuillus précieux, peupliers, résineux |
| Valeur patrimoniale | aulne glutineux, bouleau verruqueux, charme, chêne pédonculé, chêne sessile, tremble, autres essences existantes | (vide dans la source) | (vide dans la source) |

⁽1⁾ En fond de vallon.

