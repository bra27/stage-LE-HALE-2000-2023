library(readxl)
library(dplyr)
library(tidyr)
library(openxlsx)

# 1. Importer la base contenant les cinq indicateurs
base <- read_excel(
  file.choose(),
  sheet = "Base_correlations"
)
# Construire LE - HALE par sexe et son écart femmes-hommes
base <- base %>%
  mutate(
    LE_moins_HALE_F = LE_naissance_F - HALE_naissance_F,
    LE_moins_HALE_H = LE_naissance_H - HALE_naissance_H,
    
    Ecart_LE_moins_HALE =
      LE_moins_HALE_F - LE_moins_HALE_H
  )

stopifnot(
  !anyNA(base$Ecart_LE_moins_HALE),
  all(abs(
    base$Ecart_LE_moins_HALE -
      (base$Ecart_LE_naissance -
         base$Ecart_HALE_naissance)
  ) < 1e-8)
)

# 2. Définir les variables à analyser
ecarts <- c(
  "Ecart_LE_naissance",
  "Ecart_HALE_naissance",
  "Ecart_LE_moins_HALE"
)

indicateurs <- c(
  "Depenses_sante_pct_PIB",
  "Population_urbaine_pct",
  "IDH",
  "PIB_hab_PPA_constant2021",
  "Depenses_publiques_sante_pct_PIB"
)

variables <- c(ecarts, indicateurs)

# 3. Vérifier la structure avant les calculs
stopifnot(
  all(c("Code ISO3", "Annee", variables) %in% names(base)),
  all(vapply(base[variables], is.numeric, logical(1))),
  nrow(base) == 140L,
  setequal(unique(base$Annee), c(2000, 2023)),
  anyDuplicated(base[c("Code ISO3", "Annee")]) == 0L,
  all(
    base %>%
      count(Annee) %>%
      pull(n) == 70L
  )
)

# 4. Préparer les 20 combinaisons à tester
plan_tests <- expand_grid(
  Annee = c(2000L, 2023L),
  Ecart = ecarts,
  Indicateur = indicateurs
)

# 5. Définir le calcul d'une corrélation
calculer_correlation <- function(annee, ecart, indicateur) {
  
  donnees <- base %>%
    filter(Annee == annee)
  
  x <- donnees[[ecart]]
  y <- donnees[[indicateur]]
  
  paires_valides <- is.finite(x) & is.finite(y)
  
  x <- x[paires_valides]
  y <- y[paires_valides]
  
  n <- length(x)
  
  if (
    n < 3L ||
    length(unique(x)) < 2L ||
    length(unique(y)) < 2L
  ) {
    return(tibble(
      Annee = annee,
      Ecart = ecart,
      Indicateur = indicateur,
      N_pays = n,
      Rho = NA_real_,
      P_brute = NA_real_
    ))
  }
  
  test <- cor.test(
    x,
    y,
    method = "spearman",
    exact = FALSE,
    alternative = "two.sided"
  )
  tibble(
    Annee = annee,
    Ecart = ecart,
    Indicateur = indicateur,
    N_pays = n,
    Rho = unname(test$estimate),
    P_brute = test$p.value
  )
}

# 6. Exécuter les tests
resultats <- bind_rows(
  lapply(seq_len(nrow(plan_tests)), function(i) {
    calculer_correlation(
      annee = plan_tests$Annee[i],
      ecart = plan_tests$Ecart[i],
      indicateur = plan_tests$Indicateur[i]
    )
  })
)

stopifnot(
  nrow(resultats) == 30L,
  !anyNA(resultats$P_brute)
)


# 7. Corriger les p-values sur l'ensemble des 20 tests
resultats <- resultats %>%
  mutate(
    P_ajustee_BH = p.adjust(P_brute, method = "BH"),
    Significatif_BH = P_ajustee_BH < 0.05
  ) %>%
  arrange(Annee, Ecart, Indicateur)

# 8. Ajouter des libellés lisibles

resultats <- resultats %>%
  mutate(
    Ecart = recode(
      Ecart,
      "Ecart_LE_naissance" = "Ecart LE F-H",
      "Ecart_HALE_naissance" = "Ecart HALE F-H",
      "Ecart_LE_moins_HALE" = "Ecart LE-HALE F-H"
    ),
    Indicateur = recode(
      Indicateur,
      "Depenses_sante_pct_PIB" =
        "Depenses courantes de sante (% PIB)",
      "Population_urbaine_pct" =
        "Population urbaine (%)",
      "IDH" = "IDH",
      "PIB_hab_PPA_constant2021" =
        "PIB par habitant PPA (constant 2021)",
      "Depenses_publiques_sante_pct_PIB" =
        "Depenses publiques de sante (% PIB)"
    )
  )

# 9. Créer deux tableaux de synthèse pour les coefficients
tableau_rho_2000 <- resultats %>%
  filter(Annee == 2000) %>%
  select(Indicateur, Ecart, Rho) %>%
  pivot_wider(
    names_from = Ecart,
    values_from = Rho
  )

tableau_rho_2023 <- resultats %>%
  filter(Annee == 2023) %>%
  select(Indicateur, Ecart, Rho) %>%
  pivot_wider(
    names_from = Ecart,
    values_from = Rho
  )

# 10. Afficher les résultats sans modifier leur précision
print(resultats, n = 30)


# PARTIE 2 : graphique
# Ici, tu ajoutes le nouveau bloc :
# library(ggplot2), donnees_figure, graphique et ggsave().

install.packages("ggplot2")
library(ggplot2)

ordre_indicateurs <- c(
  "IDH",
  "PIB par habitant PPA (constant 2021)",
  "Depenses courantes de sante (% PIB)",
  "Depenses publiques de sante (% PIB)",
  "Population urbaine (%)"
)

donnees_figure <- resultats %>%
  mutate(
    Indicateur = factor(
      Indicateur,
      levels = rev(ordre_indicateurs)
    ),
    Ecart = factor(
      Ecart,
      levels = c(
        "Ecart LE F-H",
        "Ecart HALE F-H",
        "Ecart LE-HALE F-H"
        ),
      labels = c("LE", "HALE","LE − HALE")
    ),
    Annee = factor(Annee, levels = c(2000, 2023)),
    Etiquette = paste0(
      sprintf("%.2f", Rho),
      ifelse(Significatif_BH, "*", "")
    )
  )

figure_correlations <- ggplot(
  donnees_figure,
  aes(x = Ecart, y = Indicateur, fill = Rho)
) +
  geom_tile(
    colour = "white",
    linewidth = 0.8
  ) +
  geom_text(
    aes(
      label = Etiquette,
      colour = abs(Rho) > 0.65
    ),
    size = 4
  ) +
  scale_colour_manual(
    values = c("FALSE" = "black", "TRUE" = "white"),
    guide = "none"
  ) +
  scale_fill_gradient2(
    low = "#2166AC",
    mid = "white",
    high = "#B2182B",
    midpoint = 0,
    limits = c(-1, 1),
    breaks = c(-1, -0.5, 0, 0.5, 1),
    name = "Rho de Spearman"
  ) +
  scale_y_discrete(
    labels = c(
      "IDH" = "IDH",
      "PIB par habitant PPA (constant 2021)" =
        "PIB par habitant (PPA)",
      "Depenses courantes de sante (% PIB)" =
        "Dépenses courantes de santé (% PIB)",
      "Depenses publiques de sante (% PIB)" =
        "Dépenses publiques de santé (% PIB)",
      "Population urbaine (%)" =
        "Urbanisation"
    )
  ) +
  facet_wrap(~ Annee, nrow = 1) +
  labs(
    x = "Écart femmes − hommes à la naissance",
    y = NULL,
    caption = paste(
      "* p ajustée BH < 0,05.",
      "Correction sur l’ensemble des 30 tests.",
      "LE − HALE : séries ONU/OMS, comparabilité à vérifier."
    )
  ) +
  theme_minimal(base_size = 12) +
  theme(
    panel.grid = element_blank(),
    strip.text = element_text(face = "bold"),
    axis.text = element_text(colour = "black"),
    panel.spacing.x = grid::unit(1, "cm"),
    legend.position = "bottom",
    legend.key.width = grid::unit(1.5, "cm"),
    plot.caption = element_text(hjust = 0)
  )

print(figure_correlations)

# Exporter le tableau de corrélation en PDF
ggsave(
  filename = "Tableau_correlations_LE_HALE.pdf",
  plot = figure_correlations,
  device = grDevices::cairo_pdf,
  width = 11,
  height = 5,
  units = "in",
  bg = "white"
)
ggsave(
  filename = "Carte_correlations_LE_HALE.png",
  plot = figure_correlations,
  width = 11,
  height = 5,
  dpi = 300,
  bg = "white"
)

