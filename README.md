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

Dépôt en cours de constitution. Trois scripts R, des classeurs sources et des bases intermédiaires sont disponibles à la racine. Leur présence ne signifie pas que toutes les analyses du rapport sont intégralement reproductibles à ce stade.

Le 31 décembre 2026, l’auteur a confirmé avoir exécuté `base_LE_Hale.R` et `Correlations_LE_HALE.R` sous R sans message d’erreur. Les versions de R et des packages restent à documenter. Une vérification indépendante en Python des calculs de corrélation a été effectuée sur une copie de la base, sans exécution R indépendante ni comparaison directe avec l’objet de résultats de l’auteur. Le script `Indicateurs_socioeconomiques.R` a été relu, sans exécution indépendante attestée.

## Fichiers et utilisation

Télécharger les fichiers nécessaires sur l’ordinateur avant de lancer les scripts. Les fichiers sont actuellement à la racine, pas dans des sous-dossiers. Les scripts et leurs commentaires sont conservés sans modification.

### Préparation

Utiliser R dans une session interactive, par exemple RStudio. Installer si nécessaire les packages :

```r
install.packages(c("readxl", "dplyr", "tidyr", "openxlsx", "ggplot2"))
```

Choisir un répertoire de travail accessible en écriture. Les sorties sont enregistrées dans le répertoire indiqué par `getwd()`. Les scripts utilisent `file.choose()` pour sélectionner les entrées et `View()` pour afficher certains tableaux. Le script de corrélations contient également un appel à l’installation de ggplot2. Les exports PDF font appel à `grDevices::cairo_pdf`.

Pour reconstruire les bases, choisir de préférence un répertoire de travail vide, distinct du dossier contenant les fichiers téléchargés. Plusieurs sorties Excel utilisent `overwrite = FALSE` : leur présence dans le répertoire de travail bloque leur réécriture. Conserver les fichiers fournis et sélectionner les sorties nouvellement créées lorsque le script demande une base intermédiaire.

### Ordre d’exécution

1. `base_LE_Hale.R` : préparer les mesures LE–HALE et créer les objets `tableau_LE_2000_2023` et `base_correlations`.
2. `Indicateurs_socioeconomiques.R` : ajouter les cinq indicateurs et produire `Base_correlations_5_indicateurs.xlsx`. Exécuter ce script dans la même session R que le premier, sans effacer les objets.
3. `Correlations_LE_HALE.R` : lire la base finale et réaliser les corrélations.

Pour consulter uniquement les corrélations, le troisième script peut être lancé seul en sélectionnant la base finale déjà fournie. Cela ne reconstruit pas les étapes de préparation.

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

D’autres tableaux et un graphique diagnostique sont créés ou affichés dans la session R. Le script crée aussi `base_correlations` en mémoire, mais ne réalise pas l’ajout des cinq indicateurs socio-économiques.

### 2. Ajout des indicateurs : Indicateurs_socioeconomiques.R

Prérequis : avoir exécuté le premier script dans la même session. Les objets `tableau_LE_2000_2023` et `base_correlations` doivent exister. Charger `openxlsx` avant de lancer ce script seul par blocs : son premier appel à `write.xlsx()` précède son propre appel à `library(openxlsx)` ; l’exécution préalable du premier script charge déjà ce package.

Six fenêtres de sélection de fichiers se succèdent dans l’ordre suivant :

1. `P_Data_health_GDP.xlsx` : dépenses courantes de santé, feuille `Data`, série `SH.XPD.CHEX.GD.ZS`, colonnes `2000 [YR2000]` et `2023 [YR2023]`.
2. `Base_correlations_avec_depenses_sante.xlsx`, feuille `Base_correlations`, produit par le premier bloc.
3. Source Banque mondiale de population urbaine : feuille `Data`, série `SP.URB.TOTL.IN.ZS`, mêmes colonnes d’années. Le dépôt fournit `P_Data_Urban_population.xlsx` ; la correspondance de son contenu reste à contrôler.
4. Tableau IDH du PNUD : feuille `Table 2. HDI trends`. Le dépôt fournit `HDR25_Statistical_Annex_HDI_Trends_Table.xlsx` ; le code lit les pays en colonne 2, l’IDH 2000 en colonne 5 et l’IDH 2023 en colonne 17. Cette disposition doit être conservée.
5. `Base_correlations_sante_urbanisation_IDH.xlsx`, feuille `Base_correlations`, produit par le deuxième bloc.
6. `P_Data_Extract_From_World_Development_Indicators.xlsx` : PIB par habitant et dépenses publiques de santé, feuille `Data`, séries `NY.GDP.PCAP.PP.KD` et `SH.XPD.GHED.GD.ZS`, mêmes colonnes d’années.

L’attribution de `P_Data_health_GDP.xlsx` aux dépenses courantes de santé et de `P_Data_Extract_From_World_Development_Indicators.xlsx` au PIB et aux dépenses publiques de santé a été confirmée par l’auteur le 31 décembre 2026. Cette confirmation identifie les fichiers à sélectionner ; elle ne remplace pas un contrôle indépendant de leurs cellules.

Les jointures finales utilisent `Code ISO3` et `Annee`. Pour l’IDH, une correspondance préalable des noms de pays est effectuée, notamment pour KOR, USA et COD. Le script contrôle les doublons, les correspondances et les dimensions attendues, et conserve les valeurs manquantes sans imputation.

Sorties Excel successives, avec `overwrite = FALSE` :

- `Base_correlations_avec_depenses_sante.xlsx` ;
- `Base_correlations_sante_urbanisation_IDH.xlsx` ;
- `Base_correlations_5_indicateurs.xlsx`.

Ces fichiers contiennent la feuille `Base_correlations` et des feuilles de contrôle. Les bases intermédiaires fournies peuvent servir à examiner les étapes ; pour tester une reconstruction, sélectionner celles nouvellement produites. La base finale attendue comporte 140 lignes et 15 colonnes.

### 3. Corrélations : Correlations_LE_HALE.R

Exécuter le script et sélectionner `Base_correlations_5_indicateurs.xlsx`, feuille `Base_correlations`. Pour une reconstruction complète, utiliser le fichier produit à l’étape 2.

Le code attend 140 observations, soit 70 pays par année en 2000 et 2023. Il calcule les corrélations de Spearman bilatérales (`exact = FALSE`) entre trois écarts et cinq indicateurs, puis ajuste les 30 valeurs de p ensemble par Benjamini–Hochberg. Les commentaires mentionnant encore 20 tests ne décrivent pas le nombre réellement calculé : le code en vérifie 30.

Les paires non finies sont exclues pour chaque test, sans imputation. Dans la copie contrôlée, neuf cellules d’indicateurs sont manquantes ; les effectifs par corrélation varient de 67 à 70 pays. `N_pays` conserve l’effectif utilisé.

Sorties enregistrées :

- `Tableau_correlations_LE_HALE.pdf` ;
- `Carte_correlations_LE_HALE.png`.

Les résultats détaillés restent dans `resultats` (effectifs, coefficients, valeurs de p brutes et ajustées), ainsi que dans `tableau_rho_2000` et `tableau_rho_2023`. Ils ne sont pas exportés automatiquement en tableau de données. Le PDF est une représentation graphique, pas un export complet de ces résultats.

## Éléments restant à documenter

- Versions de R, des packages et environnement de test.
- Vérification indépendante du contenu des classeurs sources et comparaison de la base reconstruite avec celle fournie.
- Éléments nécessaires à la reproduction des ACP sous Gretl et couverture des autres figures du rapport.
- Provenance précise, versions et conditions de redistribution de chaque série.

L’organisation en dossiers `scripts/`, `donnees/`, `tableaux/`, `figures/` et `acp/` reste une possibilité ultérieure ; ces chemins ne sont pas requis pour les fichiers actuels.

## Sources et précautions

La sélection des pays a été effectuée avec l’encadrant à partir de DataBank de la Banque mondiale ; elle n’est pas aléatoire. La provenance exacte des séries, leurs versions, la comparabilité LE–HALE, la source de l’IDH et l’année de référence des groupes de revenu restent à consolider. Les analyses ne démontrent pas de causalité.

La présence des classeurs dans ce dépôt ne constitue pas une attestation de leurs droits de redistribution. Les conditions de diffusion restent à vérifier et documenter. Aucun fichier confidentiel, identifiant de connexion ou donnée personnelle inutile ne doit être publié.

## ACP sous Gretl : fichiers et limites

Les ACP décrites dans le rapport portent séparément sur 2000 et 2023 et utilisent les cinq indicateurs socio-économiques centrés et réduits. Les écarts femmes–hommes sont exclus de la construction des axes. La consultation des bases et des scores enregistrés doit être distinguée de la reproduction intégrale des calculs.

### Bases disponibles

- `ACP_2000_avec_scores.gdt` : base de 64 observations de 2000, avec les scores `PC1` et `PC2`.
- `Base_ACP_2000_2023_avec_scores.gdt` : base de 140 observations pays–année, comprenant notamment `PC1_2000`, `PC2_2000`, `PC1_2023` et `PC2_2023`. Ce fichier regroupe les deux années ; ce n’est pas une base limitée à 2023.

Ces fichiers `.gdt` conservent les données et des scores d’ACP. Ils ne constituent pas, à eux seuls, un script de commandes ni une procédure complète de recalcul. Les effectifs décrits dans le rapport sont de 64 pays en 2000 et 67 en 2023 ; les 140 lignes de la base combinée ne sont pas 140 observations utilisées dans une ACP unique.

### Consultation

Télécharger les fichiers `.gdt`, puis les ouvrir dans Gretl comme fichiers de données. Consulter l’année et les variables de scores correspondantes. Les valeurs de scores absentes ne doivent pas être remplacées par zéro : elles ne représentent pas une position à l’origine du plan. Cette consultation ne recalcule pas les ACP.

### Point de vigilance sur l’échantillon de 2000

Dans la base combinée, la Syrie (`SYR`) dispose des cinq indicateurs en 2000, mais ses scores `PC1_2000` et `PC2_2000` sont absents. Elle ne figure pas dans la base de 64 observations consacrée à 2000. La raison de cette exclusion n’a pas été retrouvée par l’auteur. Il ne faut donc pas présenter la sélection des 64 pays comme résultant uniquement de la suppression des observations avec valeurs manquantes. Aucun changement de données ou de résultats n’a été effectué pour résoudre ce point.

### Reproduction restant à compléter

La version de Gretl, les commandes ou la procédure par menus, les filtres d’échantillon et les réglages exacts doivent encore être documentés. Les fichiers ont été examinés comme données, sans réexécution des ACP sous Gretl. La reproductibilité intégrale de cette partie n’est pas attestée à ce stade.
