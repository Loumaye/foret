# 5D-D2c — Recherches documentaires du 2026-12-08

Demande de François (2026-12-08) : chercher sur internet (sites, PDF, ouvrages) tout ce qui éclaire les questions techniques
en cours. Ce document **résume** ce qui a été trouvé et ce que cela change (ou non) pour l'application. Il ne tranche aucune
question ouverte, ne fournit aucun tarif, coefficient ni seuil, et ne reproduit aucun contenu protégé (normes AFNOR payantes :
seuls leur objet et leur statut sont cités). Les sources grand public sont signalées comme telles.

## 1. Qualité des bois (fiche de martelage, lot M1)

Constats :
- **NF EN 1316-1** (feuillus, chêne et hêtre, bois ronds abattus) : classement qualitatif en classes **A, B, C, D**, du premier
  choix au bois sciable hors critères A à C ; édition 2012 qui remplace celle de 1997 (catalogue AFNOR, iTeh).
- **NF EN 1927-1 / -2 / -3** (résineux : épicéas et sapins ; pins ; mélèzes et Douglas) : quatre classes **A à D** quand la
  destination n'est pas connue ; annexes de déviations nationales (iTeh, standards.ie).
- Ces normes classent les bois **abattus** ; plusieurs sources (guides forestiers, ULiège / Silva, CTFC) rappellent que
  l'estimation **sur pied** relève de la pratique (premiers mètres de la bille, rectitude, nœuds) et que les normes visant les
  défauts en bout de billon ne s'appliquent pas telles quelles sur pied.
- **Aucune source** ne définit une classe « BC » : c'est une notation d'usage (intermédiaire), propre au gestionnaire.

Conséquence pour l'application : **confirme le choix de François** (échelle déclarée par chaque gestionnaire, jamais
interprétée). Suite possible, à proposer et non à faire sans accord : offrir des **modèles d'échelle** facultatifs (« A, B, C, D
selon NF EN 1316-1 » ; « A à D selon NF EN 1927 ») avec la référence de la norme, sans en recopier les critères (texte payant).

## 2. Stères et m³ (lot G2b)

Constats :
- Le stère est un **volume apparent** de bois empilé (bois plein + vides) ; le rapport bois plein / stère dépend de la
  **longueur des bûches**, de l'essence et du rangement (Lignum, CTFC, ONF Énergie Bois cité par la presse).
- Les chiffres publiés **divergent** selon les sources et mélangent souvent « m³ apparent » et « m³ de bois plein » (articles
  grand public citant le convertisseur de l'ONF Énergie Bois ; calculateurs en ligne sans source).
- Aucun document officiel FCBA ou ONF donnant une table de coefficients n'a été trouvé en accès libre.

Conséquence : **confirme D2C-D10** et le lot G2b : aucun coefficient par défaut ; le gestionnaire déclare le sien avec son
sens, sa source et son **contexte** (longueur des bûches, essence, rangement), restitués avec le résultat.

## 3. Nature du volume (R-08, reste OUVERTE)

Constats :
- **IGN** : volume de référence de l'inventaire forestier = **bois fort tige** (tige jusqu'à la découpe 7 cm, sans cime ni
  branches) ; passage au bois fort total, au volume aérien total puis à la biomasse par les équations de l'IGN (mémentos IGN,
  FAQ « ressources bois carbone »).
- **NF B53-017** (1984) : « cubage estimatif des bois sur pied » (estimation, préparation des ventes) ; **NF B53-020** : cubage
  des bois ronds abattus (transactions). Textes payants ; méthode non consultée.
- Le « volume commercial » d'une grume dépend des défauts et de la découpe marchande (guides ULiège / Gembloux) : ce n'est pas
  une grandeur que l'application peut calculer sans décision.

Conséquence : les natures de volume du moteur (`BOIS_FORT_TIGE`, `BOIS_FORT_TOTAL`, `TOTAL_AERIAL`, `MERCHANTABLE_STEM`…)
couvrent ces définitions ; **R-08 n'est pas tranchée par ces lectures** (choix de François). Si François dispose de la norme
NF B53-017, elle pourrait éclairer le volume de la fiche de martelage (lot M2).

## 4. Construire un barème depuis ses mesures (lot H2)

Constats :
- Cubage par billons : la formule (Huber, Smalian, tronc de cône) et la longueur des billons changent le volume mesuré (Annales
  des sciences forestières, 1982 ; CIRAD).
- Les tarifs publiés reposent sur des centaines d'arbres (chêne indigène ≈ 300 ; cèdre de l'Atlas 521 et 672) ; un guide grand
  public parle de 30 à 100 arbres pour un tarif local ; **aucune source** ne fixe un nombre d'arbres par classe.

Conséquence : **aucun changement** : le module affiche l'effectif de chaque classe sans minimum (décision de François). Suite
possible : déclarer, avec le barème, la formule de cubage des billons utilisée (Huber, Smalian…) et la longueur des billons,
pour la traçabilité (proposition).

## 5. Fichiers pour Excel en français (lots G2, G2b, M1, H2)

Constats (aide Microsoft, guides) : séparateur de liste « ; » sous Windows en français ; BOM nécessaire pour que les accents
soient lus en UTF-8 ; l'import par « Données > À partir du texte/CSV » permet de choisir encodage et séparateur.

Conséquence : **confirme le format retenu** (BOM, « ; », virgule décimale). Aucune ligne « sep=; » ajoutée (elle n'est pas
documentée par les sources officielles trouvées). Le lisez-moi pourrait rappeler l'import par « Données > À partir du
texte/CSV » si un poste n'est pas réglé en français (proposition).

## 6. Fiabilité des campagnes Docker (incident du premier run-5b, 2026-12-08)

Constat (documentation Corepack et Node.js) : corepack télécharge pnpm à chaque exécution si l'image ne le contient pas ;
`corepack pack` (à la construction de l'image, avec réseau) puis installation depuis le cache (`corepack install -g
--cache-only`) et `COREPACK_ENABLE_NETWORK=0` suppriment cette dépendance au réseau. Les noms de commandes varient selon la
version de corepack (`hydrate` dans les anciennes).

Conséquence : **suite technique proposée** : préparer pnpm dans l'image du conteneur pour que les campagnes ne dépendent plus
du réseau (évite l'échec `EAI_AGAIN`). Cela modifie l'image Docker (reconstruction par François) : à faire seulement avec son
accord.

## Sources

- AFNOR, NF EN 1316-1 : https://www.boutique.afnor.org/en-gb/standard/nf-en-13161/hardwood-round-timber-qualititative-classification-part-1-oak-and-beech/fa036620/3940
- iTeh, EN 1316-1:2012 : https://standards.iteh.ai/catalog/standards/cen/68c3aa82-6fbb-4033-b5e4-59d82245e1bb/en-1316-1-2012
- iTeh, EN 1927-1/-2/-3:2008 : https://standards.iteh.ai/catalog/standards/cen/ea42d0c0-2db3-466d-bdaf-93893179fc17/en-1927-1-2008 ; https://standards.iteh.ai/catalog/standards/cen/de72bfa2-8aae-48c7-a86c-caab232e3856/en-1927-2-2008 ; https://standards.iteh.ai/catalog/standards/cen/1ff33cbb-8995-46ac-96ce-33df4ea4484d/en-1927-3-2008
- ULiège, classement des bois (Silva) : https://orbi.uliege.be/bitstream/2268/95733/1/classement%20bois-Silva%204%20BD-5.pdf
- CTFC, estimer la qualité des bois sur pied : https://eforown.ctfc.cat/pdf/34_Estimer_la_qualite_des_bois_sur_pied_ou_abattus_et_la_valeur_d_une_coupe.pdf
- CTFC, propriétés, mesures et facteurs : https://eforown.ctfc.cat/pdf/44F_proprietes,%20mesures%20et%20facteurs%20%20FR-3.pdf
- Lignum, bois brut : https://www.lignum.ch/files/images/Downloads_francais/Prestations/Rohholz_FR_HHG_VL_200623fn.pdf
- Presse grand public citant le convertisseur de l'ONF Énergie Bois : https://www.neozone.org/astuces/lonf-propose-un-convertisseur-tres-utile-pour-calculer-le-volume-dun-stere-de-bois/
- IGN, mémento 2024 : https://www.ign.fr/publications-de-l-ign/institut/kiosque/publications/docs_thematiques/memento-2024.pdf
- IGN, FAQ ressources bois carbone : https://www.ign.fr/publications-de-l-ign/institut/Conferences-ligne/210120_ressources_foret/faq_juign_ressources_bois_carbone.pdf
- AFNOR, NF B53-017 : https://www.boutique.afnor.org/en-gb/standard/nf-b53017/wood-estimate-of-the-conversion-volume-of-standing-trees/fa030322/3914
- AFNOR, NF B53-020 : https://www.boutique.afnor.org/en-gb/standard/nf-b53020/wood-determination-of-cubic-volume-of-round-timbers-and-the-like/fa155058/60950
- ULiège / Gembloux, cubage : https://orbi.uliege.be/bitstream/2268/150994/1/fw124_20-27[Gcube].pdf
- Annales des sciences forestières 1982 (formules de cubage) : https://www.afs-journal.org/articles/forest/pdf/1982/03/AFS_0003-4312_1982_39_3_ART0003.pdf
- Annales des sciences forestières 1989 (tarif du chêne) : https://www.afs-journal.org/articles/forest/pdf/1989/03/AFS_0003-4312_1989_46_3_ART0006.pdf
- INRAE, cèdre de l'Atlas : https://hal.inrae.fr/hal-02711510/document
- CIRAD, formule de Huber : https://agritrop.cirad.fr/605936/1/605936.pdf
- Microsoft, importer ou exporter des fichiers texte : https://support.microsoft.com/fr-fr/Excel/get-started/import-or-export-text-txt-or-csv-files
- Corepack (documentation) : https://github.com/nodejs/corepack#environment-variables ; Node.js : https://nodejs.org/download/release/v20.19.2/docs/api/corepack.html
