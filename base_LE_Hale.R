library(readxl)
library(dplyr)
library(openxlsx)


# 1. Sélectionner le fichier de mortalité
mortalite <- read_excel(
  file.choose(),
  sheet = "Données"
)


# 2. Sélectionner le fichier joint HALE
hale <- read_excel(
  file.choose(),
  sheet = "HALE_naissance_et_60_ans"
)


# 3. Extraire uniquement les LE à la naissance
le_naissance <- mortalite %>%
  filter(trimws(as.character(`Classe d'âge`)) == "0") %>%
  transmute(
    `Code ISO3`,
    Annee,
    LE_naissance_F = `Espérance de vie restante femmes`,
    LE_naissance_H = `Espérance de vie restante hommes`,
    Ecart_LE_naissance = `Ecart femmes-hommes`
  )

# 4. Vérifier les clés pays-année
cles <- c("Code ISO3", "Annee")

stopifnot(
  anyDuplicated(le_naissance[cles]) == 0L,
  anyDuplicated(hale[cles]) == 0L,
  nrow(anti_join(hale, le_naissance, by = cles)) == 0L,
  nrow(anti_join(le_naissance, hale, by = cles)) == 0L
)

# 5. Ajouter les LE au tableau HALE
base_LE_HALE <- hale %>%
  left_join(le_naissance, by = cles) %>%
  arrange(`Type de revenu`, Pays, Annee)


# 6. Vérifier le résultat

stopifnot(
  nrow(base_LE_HALE) == nrow(hale),
  nrow(base_LE_HALE) == 1680L,
  !anyNA(base_LE_HALE),
  all(abs(
    base_LE_HALE$Ecart_LE_naissance -
      (base_LE_HALE$LE_naissance_F -
         base_LE_HALE$LE_naissance_H)
  ) < 1e-8)
)

library(tidyr)
# tableau contenant le Life expency
tableau_LE_2000_2023 <- base_LE_HALE %>%
  filter(Annee %in% c(2000, 2023)) %>%
  select(
    Pays,
    `Code ISO3`,
    `Type de revenu`,
    Annee,
    LE_naissance_F,
    LE_naissance_H,
    Ecart_LE_naissance
  ) %>%
  
  pivot_wider(
    names_from = Annee,
    values_from = c(
      LE_naissance_F,
      LE_naissance_H,
      Ecart_LE_naissance
    ),
    names_glue = "{.value}_{Annee}"
  ) %>%

  mutate(
    Variation_ecart =
      Ecart_LE_naissance_2023 - Ecart_LE_naissance_2000
  ) %>%
  
  select(
    Pays,
    `Code ISO3`,
    `Type de revenu`,
    LE_naissance_F_2000,
    LE_naissance_H_2000,
    Ecart_LE_naissance_2000,
    LE_naissance_F_2023,
    LE_naissance_H_2023,
    Ecart_LE_naissance_2023,
    Variation_ecart
  ) %>%

  arrange(`Type de revenu`, Pays)

stopifnot(
  nrow(tableau_LE_2000_2023) == 70L,
  anyDuplicated(tableau_LE_2000_2023["Code ISO3"]) == 0L,
  !anyNA(tableau_LE_2000_2023)
)

View(tableau_LE_2000_2023)

write.xlsx(
  list(LE_2000_2023 = tableau_LE_2000_2023),
  file = "Tableau_LE_2000_2023.xlsx",
  overwrite = FALSE
)
getwd()

# base du tableau de correlations 

base_correlations <- base_LE_HALE %>%
  filter(Annee %in% c(2000, 2023)) %>%
  select(
    Pays,
    `Code ISO3`,
    `Type de revenu`,
    Annee,
    LE_naissance_F,
    LE_naissance_H,
    Ecart_LE_naissance,
    HALE_naissance_F,
    HALE_naissance_H,
    Ecart_HALE_naissance
  ) %>%
  arrange(Annee, `Type de revenu`, Pays)

# Vérifier le nombre de pays pour chaque année
base_correlations %>%
  group_by(Annee) %>%
  summarise(
    Nombre_lignes = n(),
    Nombre_pays = n_distinct(`Code ISO3`),
    .groups = "drop"
  )

View(base_correlations)

base_LE_HALE %>%
  group_by(Annee) %>%
  summarise(
    Nombre_lignes = n(),
    Nombre_pays = n_distinct(`Code ISO3`),
    .groups = "drop"
  ) %>%
  print(n = 24)

#--------------Evolution de l'ecart de vie brute(LE) et en bonne sante(HALE)-----

evolution_ecarts <- base_LE_HALE %>%
  group_by(Annee) %>%
  summarise(
    Nombre_pays = n_distinct(`Code ISO3`),
    Ecart_moyen_LE = mean(Ecart_LE_naissance),
    Ecart_moyen_HALE = mean(Ecart_HALE_naissance),
    .groups = "drop"
  ) %>%
  arrange(Annee)

a=print(evolution_ecarts, n = 24)

library(tidyr)
library(ggplot2)

# Mettre les deux écarts moyens au format long
evolution_longue <- evolution_ecarts %>%
  pivot_longer(
    cols = c(Ecart_moyen_LE, Ecart_moyen_HALE),
    names_to = "Indicateur",
    values_to = "Ecart_moyen"
  ) %>%
  mutate(
    Indicateur = factor(
      Indicateur,
      levels = c("Ecart_moyen_LE", "Ecart_moyen_HALE"),
      labels = c("LE", "HALE")
    )
  )

# Tracer les deux courbes
figure_evolution_ecarts <- ggplot(
  evolution_longue,
  aes(
    x = Annee,
    y = Ecart_moyen,
    colour = Indicateur,
    group = Indicateur
  )
) +
  geom_hline(
    yintercept = 0,
    linetype = "dashed",
    colour = "grey60"
  ) +
  geom_line(linewidth = 1) +
  geom_point(size = 1.8) +
  scale_colour_manual(
    values = c(
      "LE" = "#3878A8",
      "HALE" = "#B65E62"
    )
  ) +
  scale_x_continuous(
    breaks = c(2000, 2005, 2010, 2015, 2020, 2023)
  ) +
  labs(
    title = "Évolution des écarts moyens femmes–hommes",
    subtitle = "LE et HALE à la naissance — 70 pays, 2000–2023",
    x = "Année",
    y = "Écart moyen femmes − hommes (années)",
    colour = "Indicateur",
    caption = paste(
      "Moyennes non pondérées par la population.",
      "\nChaque point représente la moyenne des écarts de 70 pays."
    )
  ) +
  theme_minimal(base_size = 12) +
  theme(
    panel.grid.minor = element_blank(),
    legend.position = "bottom",
    plot.title = element_text(face = "bold"),
    plot.caption = element_text(hjust = 0)
  )

print(figure_evolution_ecarts)

#-----EXporter en PDF--------------

ggsave(
  filename = "Evolution_ecarts_moyens_LE_HALE_2000_2023_compact.pdf",
  plot = figure_evolution_ecarts,
  device = grDevices::cairo_pdf,
  width = 9,
  height = 7,
  units = "in",
  bg = "white"
)


#--------------------------vérifier la répartition des pays selon le type de revenu

# Compter les pays de chaque groupe pour chaque année
controle_groupes <- base_LE_HALE %>%
  group_by(Annee, `Type de revenu`) %>%
  summarise(
    Nombre_pays = n_distinct(`Code ISO3`),
    .groups = "drop"
  ) %>%
  arrange(Annee, `Type de revenu`)

b=print(controle_groupes, n = 96)

# Vérifier si certains pays changent de groupe dans la base
changements_groupes <- base_LE_HALE %>%
  distinct(`Code ISO3`, `Type de revenu`) %>%
  count(`Code ISO3`, name = "Nombre_groupes") %>%
  filter(Nombre_groupes > 1)

print(changements_groupes)

#--Vérifier l'absence de valeurs manquantes
stopifnot(
  !anyNA(base_LE_HALE$`Type de revenu`),
  all(is.finite(base_LE_HALE$Ecart_LE_naissance)),
  all(is.finite(base_LE_HALE$Ecart_HALE_naissance))
)

#-----Calculer les écarts moyens par année et groupe
evolution_par_revenu <- base_LE_HALE %>%
  group_by(Annee, `Type de revenu`) %>%
  summarise(
    Nombre_pays = n_distinct(`Code ISO3`),
    Ecart_moyen_LE = mean(Ecart_LE_naissance),
    Ecart_moyen_HALE = mean(Ecart_HALE_naissance),
    .groups = "drop"
  ) %>%
  arrange(`Type de revenu`, Annee)

#-----Vérifier les 4 groupes sur 24 années
stopifnot(nrow(evolution_par_revenu) == 96L)

# Afficher les résultats
View(evolution_par_revenu)

#----test sur 2000 et 2023

synthese_revenus <- evolution_par_revenu %>%
  filter(Annee %in% c(2000, 2023)) %>%
  select(
    Annee,
    `Type de revenu`,
    Nombre_pays,
    Ecart_moyen_LE,
    Ecart_moyen_HALE
  ) %>%
  arrange(`Type de revenu`, Annee)

View(synthese_revenus)

#-----Tracer les courbes par groupe de revenu

library(tidyr)
library(ggplot2)

# Préparer les données
donnees_figure_revenus <- evolution_par_revenu %>%
  pivot_longer(
    cols = c(Ecart_moyen_LE, Ecart_moyen_HALE),
    names_to = "Indicateur",
    values_to = "Ecart_moyen"
  ) %>%
  mutate(
    Indicateur = factor(
      Indicateur,
      levels = c("Ecart_moyen_LE", "Ecart_moyen_HALE"),
      labels = c("LE", "HALE")
    ),
    
    Groupe_revenu = factor(
      `Type de revenu`,
      levels = c(
        "Low Income",
        "Medium Low Income",
        "Medium High Income",
        "High Income"
      ),
      labels = c(
        "Faible",
        "Intermédiaire inférieur",
        "Intermédiaire supérieur",
        "Élevé"
      )
    )
  )

# Vérifier que tous les groupes ont été reconnus
stopifnot(!anyNA(donnees_figure_revenus$Groupe_revenu))

# Créer la figure
figure_evolution_revenus <- ggplot(
  donnees_figure_revenus,
  aes(
    x = Annee,
    y = Ecart_moyen,
    colour = Groupe_revenu,
    group = Groupe_revenu
  )
) +
  geom_hline(
    yintercept = 0,
    linetype = "dashed",
    colour = "grey60"
  ) +
  geom_line(linewidth = 0.9) +
  geom_point(size = 1.3) +
  facet_wrap(~ Indicateur, nrow = 1) +
  scale_colour_manual(
    values = c(
      "Faible" = "#0072B2",
      "Intermédiaire inférieur" = "#009E73",
      "Intermédiaire supérieur" = "#D55E00",
      "Élevé" = "#CC79A7"
    )
  ) +
  scale_x_continuous(
    breaks = c(2000, 2010, 2020, 2023)
  ) +
  labs(
    title = "Évolution des écarts femmes–hommes par groupe de revenu",
    subtitle = "LE et HALE à la naissance — 70 pays, 2000–2023",
    x = "Année",
    y = "Écart moyen femmes − hommes (années)",
    colour = "Revenu des pays",
    caption = paste(
      "Moyennes non pondérées par la population.",
      "\nClassification des pays maintenue fixe dans la base.",
      "\nEffectifs : faible et intermédiaire inférieur, 17 pays chacun ;",
      "intermédiaire supérieur et élevé, 18 pays chacun."
    )
  ) +
  guides(
    colour = guide_legend(nrow = 2, byrow = TRUE)
  ) +
  theme_minimal(base_size = 11) +
  theme(
    panel.grid.minor = element_blank(),
    legend.position = "bottom",
    strip.text = element_text(face = "bold"),
    plot.title = element_text(face = "bold"),
    plot.caption = element_text(hjust = 0)
  )

print(figure_evolution_revenus)

#------Exporter le graphique :

ggsave(
  filename = "Evolution_ecarts_LE_HALE_par_revenu.pdf",
  plot = figure_evolution_revenus,
  device = grDevices::cairo_pdf,
  width = 12,
  height = 7,
  units = "in",
  bg = "white"
)

#--------10/12/2026---------------------
library(dplyr)
library(tidyr)
library(ggplot2)

# Une ligne par pays et par sexe, en 2000
hale_2000 <- base_LE_HALE %>%
  filter(Annee == 2000) %>%
  select(
    Pays,
    `Code ISO3`,
    `Type de revenu`,
    HALE_naissance_F,
    HALE_naissance_H
  ) %>%
  pivot_longer(
    cols = c(HALE_naissance_F, HALE_naissance_H),
    names_to = "Sexe",
    values_to = "HALE"
  ) %>%
  mutate(
    Sexe = recode(
      Sexe,
      HALE_naissance_F = "Femmes",
      HALE_naissance_H = "Hommes"
    )
  )

# Vérifier les effectifs et les valeurs manquantes
hale_2000 %>%
  group_by(Sexe) %>%
  summarise(
    Nombre_pays = n_distinct(`Code ISO3`),
    Valeurs_manquantes = sum(is.na(HALE)),
    .groups = "drop"
  ) %>%
  print()

# Repérer les plus grands intervalles entre deux pays successifs
intervalles_hale_2000 <- hale_2000 %>%
  filter(!is.na(HALE)) %>%
  group_by(Sexe) %>%
  arrange(HALE, .by_group = TRUE) %>%
  mutate(
    Pays_precedent = lag(Pays),
    HALE_precedente = lag(HALE),
    Intervalle_sans_observation = HALE - HALE_precedente
  ) %>%
  filter(!is.na(Intervalle_sans_observation)) %>%
  slice_max(
    order_by = Intervalle_sans_observation,
    n = 5,
    with_ties = FALSE
  ) %>%
  select(
    Sexe,
    Pays_precedent,
    HALE_precedente,
    Pays,
    HALE,
    Intervalle_sans_observation
  ) %>%
  ungroup()

View(intervalles_hale_2000)

#----Deuxième vérification : voir où se placent les groupes de revenu

figure_diagnostic_hale <- ggplot(
  hale_2000,
  aes(
    x = HALE,
    y = `Type de revenu`,
    colour = `Type de revenu`
  )
) +
  geom_point(
    position = position_jitter(
      width = 0,
      height = 0.12,
      seed = 123
    ),
    size = 2,
    alpha = 0.8
  ) +
  facet_wrap(~ Sexe, ncol = 1) +
  scale_x_continuous(
    breaks = seq(35, 80, by = 5)
  ) +
  labs(
    title = "Répartition des pays selon leur HALE en 2000",
    subtitle = "Chaque point représente un pays",
    x = "HALE à la naissance (années)",
    y = "Groupe de revenu"
  ) +
  theme_minimal(base_size = 11) +
  theme(
    legend.position = "none",
    panel.grid.minor = element_blank()
  )

print(figure_diagnostic_hale)
