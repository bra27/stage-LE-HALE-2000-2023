library(readxl)
library(dplyr)
library(tidyr)

# Importer le fichier original de la Banque mondiale
depenses_brutes <- read_excel(
  file.choose(),
  sheet = "Data",
  na = c("", "..")
)

# Reprendre les 70 pays de notre tableau LE
pays_reference <- tableau_LE_2000_2023 %>%
  select(Pays, `Code ISO3`)

# Sélectionner l'indicateur et les deux années
depenses_selection <- depenses_brutes %>%
  filter(`Series Code` == "SH.XPD.CHEX.GD.ZS") %>%
  transmute(
    `Code ISO3` = `Country Code`,
    `2000` = as.numeric(`2000 [YR2000]`),
    `2023` = as.numeric(`2023 [YR2023]`)
  )

# Conserver nos pays, puis mettre une année par ligne
depenses_sante <- pays_reference %>%
  left_join(depenses_selection, by = "Code ISO3") %>%
  pivot_longer(
    cols = c(`2000`, `2023`),
    names_to = "Annee",
    values_to = "Depenses_sante_pct_PIB"
  ) %>%
  mutate(Annee = as.integer(Annee)) %>%
  arrange(Annee, Pays)

# Contrôler la disponibilité des données
depenses_sante %>%
  group_by(Annee) %>%
  summarise(
    Nombre_pays = n_distinct(`Code ISO3`),
    Valeurs_disponibles = sum(!is.na(Depenses_sante_pct_PIB)),
    Valeurs_manquantes = sum(is.na(Depenses_sante_pct_PIB)),
    .groups = "drop"
  )
View(depenses_sante)

#jointure avec le tableau de la base de correlations 

cles <- c("Code ISO3", "Annee")

# Vérifier qu'il n'y a qu'une ligne par pays et par année
stopifnot(
  anyDuplicated(base_correlations[cles]) == 0L,
  anyDuplicated(depenses_sante[cles]) == 0L
)

# Vérifier que les mêmes pays-années sont présents
stopifnot(
  nrow(anti_join(
    base_correlations, depenses_sante, by = cles
  )) == 0L,
  nrow(anti_join(
    depenses_sante, base_correlations, by = cles
  )) == 0L
)

# Ajouter uniquement la nouvelle variable
base_correlations_sante <- base_correlations %>%
  left_join(
    depenses_sante %>%
      select(
        `Code ISO3`,
        Annee,
        Depenses_sante_pct_PIB
      ),
    by = cles
  )

# Vérifier que la jointure n'a pas ajouté de lignes
stopifnot(
  nrow(base_correlations_sante) == nrow(base_correlations),
  nrow(base_correlations_sante) == 140L
)

# Contrôler les données disponibles pour chaque année
controle_sante <- base_correlations_sante %>%
  group_by(Annee) %>%
  summarise(
    Nombre_pays = n_distinct(`Code ISO3`),
    Depenses_disponibles =
      sum(!is.na(Depenses_sante_pct_PIB)),
    Depenses_manquantes =
      sum(is.na(Depenses_sante_pct_PIB)),
    .groups = "drop"
  )

print(controle_sante)

# Afficher les pays-années sans valeur de dépenses
base_correlations_sante %>%
  filter(is.na(Depenses_sante_pct_PIB)) %>%
  select(Pays, `Code ISO3`, Annee)

View(base_correlations_sante)


# Enregistrer une nouvelle version
write.xlsx(
  list(
    Base_correlations = base_correlations_sante,
    Controle = controle_sante
  ),
  file = "Base_correlations_avec_depenses_sante.xlsx",
  overwrite = FALSE
)

# ajout des indices de l’urbanisation et l’IDH à la base contenant déjà les dépenses de santé.

library(openxlsx)

# 1. Sélectionner la base contenant déjà les dépenses de santé
base_sante <- read_excel(
  file.choose(),
  sheet = "Base_correlations"
)

# 2. Sélectionner le fichier Banque mondiale d'urbanisation
urban_brut <- read_excel(
  file.choose(),
  sheet = "Data",
  na = c("", "..")
)

# 3. Sélectionner le tableau original HDI du PNUD
hdi_brut <- read_excel(
  file.choose(),
  sheet = "Table 2. HDI trends",
  col_names = FALSE,
  col_types = "text",
  na = c("", "..", "…")
)

cles <- c("Code ISO3", "Annee")
pays_reference <- base_sante %>%
  distinct(Pays, `Code ISO3`)

stopifnot(
  nrow(pays_reference) == 70L,
  anyDuplicated(pays_reference["Pays"]) == 0L,
  anyDuplicated(pays_reference["Code ISO3"]) == 0L,
  nrow(base_sante) == 140L,
  anyDuplicated(base_sante[cles]) == 0L
)

# 4. Préparer l'urbanisation pour 2000 et 2023
urbanisation <- urban_brut %>%
  filter(`Series Code` == "SP.URB.TOTL.IN.ZS") %>%
  transmute(
    `Code ISO3` = `Country Code`,
    `2000` = as.numeric(`2000 [YR2000]`),
    `2023` = as.numeric(`2023 [YR2023]`)
  ) %>%
  semi_join(pays_reference, by = "Code ISO3") %>%
  pivot_longer(
    cols = c(`2000`, `2023`),
    names_to = "Annee",
    values_to = "Population_urbaine_pct"
  ) %>%
  mutate(Annee = as.integer(Annee))

# 5. Préparer les correspondances de noms pour le PNUD
correspondance_hdi <- pays_reference %>%
  mutate(
    Pays_PNUD = case_when(
      `Code ISO3` == "KOR" ~ "Korea (Republic of)",
      `Code ISO3` == "USA" ~ "United States",
      `Code ISO3` == "COD" ~
        "Congo (Democratic Republic of the)",
      TRUE ~ Pays
    )
  )

# Dans ce fichier : pays en colonne 2,
# IDH 2000 en colonne 5 et IDH 2023 en colonne 17

hdi_selection <- hdi_brut %>%
  filter(
    !is.na(suppressWarnings(as.numeric(.data[["...1"]])))
  ) %>%
  transmute(
    Pays_PNUD = trimws(.data[["...2"]]),
    `2000` = suppressWarnings(
      as.numeric(.data[["...5"]])
    ),
    `2023` = suppressWarnings(
      as.numeric(.data[["...17"]])
    )
  )

# Vérifier que les 70 noms sont trouvés dans le tableau PNUD
pays_hdi_non_trouves <- correspondance_hdi %>%
  anti_join(hdi_selection, by = "Pays_PNUD")

print(pays_hdi_non_trouves)

stopifnot(
  nrow(pays_hdi_non_trouves) == 0L,
  anyDuplicated(hdi_selection["Pays_PNUD"]) == 0L
)

hdi <- correspondance_hdi %>%
  left_join(hdi_selection, by = "Pays_PNUD") %>%
  select(`Code ISO3`, `2000`, `2023`) %>%
  pivot_longer(
    cols = c(`2000`, `2023`),
    names_to = "Annee",
    values_to = "IDH"
  ) %>%
  mutate(Annee = as.integer(Annee))

# 6. Vérifier les clés avant les jointures
stopifnot(
  anyDuplicated(urbanisation[cles]) == 0L,
  anyDuplicated(hdi[cles]) == 0L,
  nrow(anti_join(
    base_sante, urbanisation, by = cles
  )) == 0L,
  nrow(anti_join(
    base_sante, hdi, by = cles
  )) == 0L
)

# 7. Ajouter les deux indicateurs
base_correlations_socio <- base_sante %>%
  left_join(urbanisation, by = cles) %>%
  left_join(hdi, by = cles) %>%
  arrange(Annee, `Type de revenu`, Pays)

stopifnot(
  nrow(base_correlations_socio) == 140L,
  ncol(base_correlations_socio) == 13L,
  anyDuplicated(base_correlations_socio[cles]) == 0L,
  !anyNA(base_correlations_socio$Population_urbaine_pct),
  all(between(
    base_correlations_socio$Population_urbaine_pct, 0, 100
  )),
  all(between(
    base_correlations_socio$IDH, 0, 1
  ), na.rm = TRUE)
)

# 8. Résumer les valeurs manquantes par année
controle_socio <- base_correlations_socio %>%
  group_by(Annee) %>%
  summarise(
    Nombre_pays = n_distinct(`Code ISO3`),
    Depenses_manquantes =
      sum(is.na(Depenses_sante_pct_PIB)),
    Urbanisation_manquante =
      sum(is.na(Population_urbaine_pct)),
    IDH_manquant = sum(is.na(IDH)),
    .groups = "drop"
  )

valeurs_manquantes <- base_correlations_socio %>%
  select(
    Pays, `Code ISO3`, Annee,
    Depenses_sante_pct_PIB, Population_urbaine_pct, IDH
  ) %>%
  pivot_longer(
    cols = c(
      Depenses_sante_pct_PIB,
      Population_urbaine_pct,
      IDH
    ),
    names_to = "Indicateur",
    values_to = "Valeur"
  ) %>%
  filter(is.na(Valeur))

print(controle_socio)
print(valeurs_manquantes)
dim(base_correlations_socio)


View(base_correlations_socio)

# 9. Exporter dans un nouveau fichier
write.xlsx(
  list(
    Base_correlations = base_correlations_socio,
    Controle = controle_socio,
    Valeurs_manquantes = valeurs_manquantes,
    Correspondance_HDI = correspondance_hdi
  ),
  file = "Base_correlations_sante_urbanisation_IDH.xlsx",
  overwrite = FALSE
)

# On ajoute les 2 dernieres indices socioeonomiques

# 1. Sélectionner la base déjà vérifiée
base_socio <- read_excel(
  file.choose(),
  sheet = "Base_correlations"
)

# 2. Sélectionner le fichier contenant PIB et dépenses publiques
indicateurs_bruts <- read_excel(
  file.choose(),
  sheet = "Data",
  na = c("", "..")
)

cles <- c("Code ISO3", "Annee")

codes_attendus <- c(
  "NY.GDP.PCAP.PP.KD",
  "SH.XPD.GHED.GD.ZS"
)

stopifnot(
  nrow(base_socio) == 140L,
  anyDuplicated(base_socio[cles]) == 0L,
  all(codes_attendus %in% indicateurs_bruts$`Series Code`)
)

# 3. Sélectionner les indicateurs et les années
indicateurs_long <- indicateurs_bruts %>%
  filter(`Series Code` %in% codes_attendus) %>%
  transmute(
    `Code ISO3` = `Country Code`,
    Code_indicateur = `Series Code`,
    `2000` = as.numeric(`2000 [YR2000]`),
    `2023` = as.numeric(`2023 [YR2023]`)
  ) %>%
  semi_join(
    base_socio %>% distinct(`Code ISO3`),
    by = "Code ISO3"
  ) %>%
  pivot_longer(
    cols = c(`2000`, `2023`),
    names_to = "Annee",
    values_to = "Valeur"
  ) %>%
  mutate(
    Annee = as.integer(Annee),
    Indicateur = recode(
      Code_indicateur,
      "NY.GDP.PCAP.PP.KD" = "PIB_hab_PPA_constant2021",
      "SH.XPD.GHED.GD.ZS" = "Depenses_publiques_sante_pct_PIB"
    )
  )

# 4. Contrôler chaque pays-année-indicateur
stopifnot(
  nrow(indicateurs_long) == 280L,
  anyDuplicated(
    indicateurs_long[c("Code ISO3", "Annee", "Indicateur")]
  ) == 0L
)

# 5. Créer une colonne par indicateur
indicateurs_large <- indicateurs_long %>%
  select(`Code ISO3`, Annee, Indicateur, Valeur) %>%
  pivot_wider(
    names_from = Indicateur,
    values_from = Valeur
  )

stopifnot(
  anyDuplicated(indicateurs_large[cles]) == 0L,
  nrow(anti_join(
    base_socio, indicateurs_large, by = cles
  )) == 0L
)

# 6. Ajouter les deux colonnes à la base
base_correlations_complete <- base_socio %>%
  left_join(indicateurs_large, by = cles) %>%
  arrange(Annee, `Type de revenu`, Pays)

stopifnot(
  nrow(base_correlations_complete) == 140L,
  ncol(base_correlations_complete) == 15L,
  anyDuplicated(base_correlations_complete[cles]) == 0L
)

# 7. Contrôler la disponibilité des cinq variables
variables_socio <- c(
  "Depenses_sante_pct_PIB",
  "Population_urbaine_pct",
  "IDH",
  "PIB_hab_PPA_constant2021",
  "Depenses_publiques_sante_pct_PIB"
)

controle_final <- base_correlations_complete %>%
  group_by(Annee) %>%
  summarise(
    Nombre_pays = n_distinct(`Code ISO3`),
    across(
      all_of(variables_socio),
      ~ sum(is.na(.x)),
      .names = "NA_{.col}"
    ),
    .groups = "drop"
  )

valeurs_manquantes <- base_correlations_complete %>%
  select(Pays, `Code ISO3`, Annee, all_of(variables_socio)) %>%
  pivot_longer(
    cols = all_of(variables_socio),
    names_to = "Indicateur",
    values_to = "Valeur"
  ) %>%
  filter(is.na(Valeur))

print(controle_final)
print(valeurs_manquantes)
dim(base_correlations_complete)

View(base_correlations_complete)

# 8. Enregistrer une nouvelle version
write.xlsx(
  list(
    Base_correlations = base_correlations_complete,
    Controle = controle_final,
    Valeurs_manquantes = valeurs_manquantes
  ),
  file = "Base_correlations_5_indicateurs.xlsx",
  overwrite = FALSE
)
