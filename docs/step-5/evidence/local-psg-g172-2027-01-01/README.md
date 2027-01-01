# Lot G172 : trois derniers petits défauts d'écran de la visite du 31/12/2026, essai LOCAL, PAS Docker

Les restes de la visite (lots G162 à G167) ont été revérifiés un par un dans le code ; presque tout était déjà corrigé. Trois petits défauts étaient encore là :

- g5-30, Ventes et Dépenses : un montant (ou un volume de vente) écrit qui n'est pas un nombre était affiché « montant non écrit » sans rien dire. La carte dit maintenant, sous les cases, « montant illisible : écrivez un nombre… » ; rien n'est compté dans un total tant qu'il ne se lit pas (règle inchangée).
- g5-19, Carte de gestion : la légende montrait le nom de fichier technique des contours (« Contours : unites_L93.geojson »). Ligne retirée.
- g3-29, Tarifs de cubage : l'origine choisie était coupée dans sa liste. La liste montre un nom court (« ouvrage acquis (usage interne) », « mes mesures », « source publique ») et la phrase entière est écrite dessous. Les origines enregistrées et leur libellé complet (tarifs.ORIGINS) ne changent pas.

Contrôles : 5 tests sautés comme avant ; 461 tests locaux OK, un processus par fichier (35 fichiers), dont 3 nouveaux (test_g172.py). Script de la page relu par node --check sans erreur. Écrans non retirés en image pour ce lot (changements de texte et d'une ligne de légende). Le nom du compte Windows est masqué.

## Reste (choix du propriétaire, non touchés)

- Date du jour posée toute seule par « Fait » (g5-28) ; deux boutons « Enregistrer » sur les écrans de rédaction (g2-48) ; ancienne carte des souhaits de l'écran « À vous » (g2-33).
- Le module flore n'est pas terminé.
