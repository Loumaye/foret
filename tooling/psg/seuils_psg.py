"""Seuils de surface des documents de gestion durable (lot G182), tels que les écrit le CNPF."""

# Lot G182 : seuil du plan simple de gestion obligatoire, d'après la page du CNPF « Les documents de gestion durable des
# forêts privées : PSG » (lue le 01/01/2027), qui cite l'article L.312-1 du code forestier. Légifrance refuse la lecture
# automatique : le texte de l'article n'a pas été relu. La page écrit à un endroit « plus de 20 ha » et à un autre « 20 ha
# ou plus » : exactement 20 ha reste « à vérifier ». Seuls comptent les îlots boisés d'au moins 4 ha de la même commune ou
# des communes limitrophes ; l'application ne connaît que les parcelles du dossier, pas toute la propriété.
PSG_SEUIL = {"ha": 20, "ilot_min_ha": 4, "volontaire_min_ha": 10,
             "source": "CNPF, page « Les documents de gestion durable des forêts privées : PSG » (art. L.312-1 du code "
                       "forestier cité, texte de l'article non relu), lue le 01/01/2027",
             "volontaire_source": "PSG volontaire pour une propriété d'au moins 10 ha, ou concerté entre "
                                   "propriétaires voisins sur un ensemble d'au moins 10 ha (art. L.122-4 cité)",
             "url": "https://www.cnpf.fr/gestion-durable-des-forets/gestion-durable/les-documents-de-gestion-durable-des-forets-privees-psg"}

# Lot G184 : durée d'un PSG, même page du CNPF (rubrique « Que doit contenir un plan simple de gestion ? Pour quelle
# durée ? ») : « La durée d'application du PSG est fixée par le propriétaire. Elle doit être comprise entre 10 et 20 ans. »
# La page ne cite pas d'article du code forestier pour cette durée.
PSG_DUREE = {"min_ans": 10, "max_ans": 20,
             "source": "CNPF, page « Les documents de gestion durable des forêts privées : PSG », lue le 01/01/2027"}
