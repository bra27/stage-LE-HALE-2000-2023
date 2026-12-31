# Écarts femmes–hommes de LE et de HALE, 2000–2023

Dépôt complémentaire au rapport de stage de Badiè FOMBA, L3 MIASHS, Université Grenoble Alpes, au laboratoire AGEIS.

## Objet

Analyse descriptive et exploratoire de l’espérance de vie à la naissance (LE) et de l’espérance de vie en bonne santé (HALE) dans une sélection de 70 pays entre 2000 et 2023. Les écarts sont calculés femmes moins hommes. Les moyennes donnent le même poids à chaque pays.

## Analyses

- Distributions par sexe en 2000 et en 2023.
- Évolution annuelle des écarts, globalement et par groupe de revenu.
- Corrélations de Spearman : cinq indicateurs, trois écarts, deux années ; correction de Benjamini–Hochberg sur les 30 tests.
- Deux ACP séparées des cinq indicateurs socio-économiques, sur variables centrées et réduites : 64 pays en 2000 et 67 en 2023. Les écarts femmes–hommes ne participent pas à la construction des axes.

## État du dépôt

Dépôt en cours de constitution. Ce README ne signifie pas que les scripts, données ou résultats détaillés sont déjà disponibles.

Deux scripts existants ont été retrouvés et doivent être vérifiés avant ajout : `base_LE_Hale.R` et `Correlations_LE_HALE.R`. Les instructions d’exécution, les dépendances et les fichiers d’entrée seront documentés lors de leur publication. Aucune exécution complète de reproduction n’est attestée à ce stade.

## Organisation prévue

- `scripts/` : préparation et analyses sous R.
- `donnees/` : données dont la diffusion est autorisée, ou instructions d’obtention.
- `tableaux/` : résultats détaillés.
- `figures/` : graphiques de l’étude.
- `acp/` : éléments de l’analyse sous Gretl.

Ces dossiers seront créés lors de l’ajout de leurs fichiers.

## Sources et précautions

La sélection des pays a été effectuée avec l’encadrant à partir de DataBank de la Banque mondiale ; elle n’est pas aléatoire. La provenance exacte des séries, leurs versions, la comparabilité LE–HALE, la source de l’IDH et l’année de référence des groupes de revenu restent à consolider. Les analyses ne démontrent pas de causalité.

Les données ne seront ajoutées qu’après vérification de leurs conditions de diffusion. Aucun fichier confidentiel, identifiant de connexion ou donnée personnelle inutile ne doit être publié.
