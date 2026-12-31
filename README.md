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

Dépôt en cours de constitution. Les deux scripts R et quatre classeurs Excel sont disponibles à la racine. Leur présence ne signifie pas que toutes les analyses du rapport sont intégralement reproductibles à ce stade.

Le 31 décembre 2026, l’auteur a confirmé avoir exécuté les deux scripts sous R sans message d’erreur. Les versions de R et des packages restent à documenter. Une vérification indépendante en Python des calculs de corrélation a été effectuée sur une copie de la base, sans exécution R indépendante ni comparaison directe avec l’objet de résultats de l’auteur.

## Fichiers et utilisation

Télécharger les fichiers nécessaires sur l’ordinateur avant de lancer les scripts. Les fichiers sont actuellement à la racine, pas dans des sous-dossiers. Les scripts et leurs commentaires sont conservés sans modification.

### Préparation

Utiliser R dans une session interactive, par exemple RStudio. Installer si nécessaire les packages :

```r
install.packages(c("readxl", "dplyr", "tidyr", "openxlsx", "ggplot2"))
```

Choisir un répertoire de travail accessible en écriture. Les sorties sont enregistrées dans le répertoire indiqué par `getwd()`. Les scripts utilisent `file.choose()` pour sélectionner les entrées et `View()` pour afficher certains tableaux. Le script de corrélations contient également un appel à l’installation de ggplot2. Les exports PDF font appel à `grDevices::cairo_pdf`.

### 1. Construction de la base : base_LE_Hale.R

Exécuter le script et sélectionner dans cet ordre :

1. `mortalite_par_age_sexe_WPP2024.xlsx`, feuille `Données`.
2. `HALE_naissance_et_60_ans_70_pays.xlsx`, feuille `HALE_naissance_et_60_ans`.

Le deuxième fichier ne doit pas être confondu avec `HALE_60_ans_70_pays_OMS.xlsx`, également présent dans le dépôt. Le script demande la feuille combinant naissance et 60 ans.

Le code vérifie les clés pays–année, la jointure, les 1 680 lignes attendues, l’absence de valeurs manquantes dans la base jointe et la cohérence de l’écart LE femmes–hommes.

Sorties enregistrées :

- `Tableau_LE_2000_2023.xlsx` ;
- `Evolution_ecarts_moyens_LE_HALE_2000_2023_compact.pdf` ;
- `Evolution_ecarts_LE_HALE_par_revenu.pdf`.

D’autres tableaux et un graphique diagnostique sont créés ou affichés dans la session R. L’export Excel utilise `overwrite = FALSE` : si le fichier de sortie existe déjà, le renommer ou choisir un autre répertoire avant de relancer.

Le script crée aussi `base_correlations` en mémoire, mais ne réalise pas l’ajout des cinq indicateurs socio-économiques.

### 2. Corrélations : Correlations_LE_HALE.R

Exécuter le script et sélectionner `Base_correlations_5_indicateurs.xlsx`, feuille `Base_correlations`. Le script peut être lancé indépendamment du premier grâce à cette base déjà préparée.

Le code attend 140 observations, soit 70 pays par année en 2000 et 2023. Il calcule les corrélations de Spearman bilatérales (`exact = FALSE`) entre trois écarts et cinq indicateurs, puis ajuste les 30 valeurs de p ensemble par Benjamini–Hochberg. Les commentaires mentionnant encore 20 tests ne décrivent pas le nombre réellement calculé : le code en vérifie 30.

Les paires non finies sont exclues pour chaque test, sans imputation. Dans la copie contrôlée, neuf cellules d’indicateurs sont manquantes ; les effectifs par corrélation varient de 67 à 70 pays. `N_pays` conserve l’effectif utilisé.

Sorties enregistrées :

- `Tableau_correlations_LE_HALE.pdf` ;
- `Carte_correlations_LE_HALE.png`.

Les résultats détaillés restent dans `resultats` (effectifs, coefficients, valeurs de p brutes et ajustées), ainsi que dans `tableau_rho_2000` et `tableau_rho_2023`. Ils ne sont pas exportés automatiquement en tableau de données. Le PDF est une représentation graphique, pas un export complet de ces résultats.

## Éléments restant à documenter

- Versions de R, des packages et environnement de test.
- Sources et étapes d’ajout des cinq indicateurs à la base LE–HALE.
- Éléments nécessaires à la reproduction des ACP sous Gretl et couverture des autres figures du rapport.
- Provenance précise, versions et conditions de redistribution de chaque série.

L’organisation en dossiers `scripts/`, `donnees/`, `tableaux/`, `figures/` et `acp/` reste une possibilité ultérieure ; ces chemins ne sont pas requis pour les fichiers actuels.

## Sources et précautions

La sélection des pays a été effectuée avec l’encadrant à partir de DataBank de la Banque mondiale ; elle n’est pas aléatoire. La provenance exacte des séries, leurs versions, la comparabilité LE–HALE, la source de l’IDH et l’année de référence des groupes de revenu restent à consolider. Les analyses ne démontrent pas de causalité.

La présence des classeurs dans ce dépôt ne constitue pas une attestation de leurs droits de redistribution. Les conditions de diffusion restent à vérifier et documenter. Aucun fichier confidentiel, identifiant de connexion ou donnée personnelle inutile ne doit être publié.
