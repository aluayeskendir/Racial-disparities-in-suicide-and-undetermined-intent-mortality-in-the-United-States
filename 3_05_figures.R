# =============================================================================
# FIGURES 1-4  
# =============================================================================

library(tidyverse)
library(ggplot2)
library(forcats)
library(cowplot)

# numbers are read from Stata output (3_03, 3_02, 3_04) - not typed here
out_dir <- "PATH/TO/PROJECT/03_output"

# ---- shared look -----------------------------------------------------------
FONT <- "sans"          # Arial/Helvetica equivalent
INK  <- "black"

theme_fig <- function(base = 10) {
  theme_minimal(base_size = base, base_family = FONT) +
    theme(
      text               = element_text(family = FONT, colour = INK),
      plot.title         = element_text(size = base, face = "bold", colour = INK,
                                        hjust = 0, margin = margin(b = 8)),
      plot.caption       = element_text(size = base - 2, colour = INK, hjust = 0,
                                        margin = margin(t = 8)),
      axis.title         = element_text(size = base, colour = INK),
      axis.title.x       = element_text(margin = margin(t = 8)),
      axis.title.y       = element_text(margin = margin(r = 8)),
      axis.text          = element_text(size = base - 1, colour = INK),
      legend.title       = element_text(size = base - 1, face = "bold", colour = INK),
      legend.text        = element_text(size = base - 1.5, colour = INK),
      legend.position    = "bottom",
      legend.box.margin  = margin(t = 6),
      strip.text         = element_text(size = base - 1, face = "bold", colour = INK),
      panel.grid.major.y = element_line(colour = "grey88", linewidth = 0.3),
      panel.grid.major.x = element_line(colour = "grey88", linewidth = 0.3),
      panel.grid.minor   = element_blank(),
      panel.background   = element_rect(fill = "white", colour = NA),
      plot.background    = element_rect(fill = "white", colour = NA),
      legend.background  = element_rect(fill = "white", colour = NA),
      plot.margin        = margin(10, 12, 8, 10)
    )
}

RACE_LEVELS <- c("American Indian/Alaska Native", "Asian",
                 "Black/African American", "Multiracial", "White")

race_colors <- c(
  "American Indian/Alaska Native" = "#D55E00",  
  "Asian"                         = "#0072B2", 
  "Black/African American"        = "#009E73",  
  "Multiracial"                   = "#CC79A7",  
  "White"                         = "#E69F00"   
)

save_tif <- function(file, plot, w, h) {
  path <- file.path(out_dir, file)
  ggsave(path, plot = plot, width = w, height = h, units = "in",
         dpi = 300, device = "tiff", compression = "lzw", bg = "white")
  cat("saved:", path, "-", w, "x", h, "in, 300 dpi, LZW\n")
}

# the x axes below have fixed limits, and ggplot drops anything outside them
# without making it obvious. check before plotting.
check_range <- function(d, lo, hi, cols, what) {
  v <- unlist(d[cols], use.names = FALSE)
  v <- v[!is.na(v)]
  if (any(v < lo | v > hi)) {
    warning(what, ": values outside the axis limits (", lo, ", ", hi,
            ") - observed ", signif(min(v), 3), " to ", signif(max(v), 3),
            ". Widen the scale or those points will not be drawn.",
            call. = FALSE)
  }
}

# =============================================================================
# FIGURE 1  Age-standardised rates over time by race        7.5 x 4.5 in
# =============================================================================

# fig1_data.csv from 3_03 (race x year, suicide + undetermined)
rates_long <- read_csv(file.path(out_dir, "fig1_data.csv")) |>
  transmute(year,
            race  = factor(RACE_LEVELS[race_num], levels = RACE_LEVELS),
            rate  = age_adj_rate,
            lower = age_adj_lower,
            upper = age_adj_upper)

check_range(rates_long, 0, 38, c("rate", "lower", "upper"), "Fig 1")

fig1 <- ggplot(rates_long, aes(year, rate, colour = race, fill = race)) +
  geom_ribbon(aes(ymin = lower, ymax = upper), alpha = 0.18, colour = NA) +
  geom_line(linewidth = 1.0) +
  geom_point(size = 1.7, shape = 21, stroke = 0.7) +
  scale_colour_manual(values = race_colors, name = NULL) +
  scale_fill_manual(values  = race_colors, name = NULL) +
  scale_x_continuous(breaks = 2011:2021, minor_breaks = NULL, expand = c(0.01, 0)) +
  scale_y_continuous(limits = c(0, 38), breaks = seq(0, 35, 5), expand = c(0, 0)) +
  labs(x = "Year", y = "Age-standardized rate per 100,000 population") +
  theme_fig(10) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 8, colour = INK),
        legend.direction = "horizontal") +
  guides(colour = guide_legend(nrow = 2), fill = guide_legend(nrow = 2))

save_tif("Fig1.tif", fig1, 7.5, 4.5)

# =============================================================================
# FIGURE 2  Neighborhood socioeconomic conditions by race   7.5 x 8.4 in
# Grouped (NOT stacked) bars, with the value printed above each bar.
# =============================================================================

races_wrap <- c("American Indian/\nAlaska Native", "Asian",
                "Black/African\nAmerican", "Multiracial", "White")

# fig2_data.csv from 3_02 (% of each race in each quintile)
d2 <- read_csv(file.path(out_dir, "fig2_data.csv")) |>
  mutate(race   = factor(races_wrap[race_num], levels = races_wrap),
         domain = factor(domain, levels = c("Low education","Unemployment","Poverty")),
         fifth  = factor(paste0("F", fifth), levels = paste0("F", 1:5)))

blues <- c("#DEEBF7", "#9ECAE1", "#4292C6", "#2171B5", "#08306B")

check_range(d2, 0, 74, "pct", "Fig 2")

fig2 <- ggplot(d2, aes(fifth, pct, fill = fifth)) +
  geom_col(width = 0.72, colour = "black", linewidth = 0.25) +
  geom_text(aes(label = sprintf("%.1f", pct)), vjust = -0.45,
            size = 2.3, colour = INK, family = FONT) +
  facet_grid(race ~ domain, switch = "y") +
  scale_fill_manual(values = blues, name = NULL,
                    labels = c("Quintile 1 (least deprived)", "Quintile 2", "Quintile 3",
                               "Quintile 4", "Quintile 5 (most deprived)")) +
  scale_y_continuous(limits = c(0, 74), breaks = c(0, 25, 50),
                     expand = expansion(mult = c(0, 0.02))) +
  labs(x = NULL, y = "Percentage of each racial group's population") +
  theme_fig(10) +
  theme(axis.text.x        = element_blank(),
        panel.grid.major.x = element_blank(),
        panel.spacing      = unit(0.6, "lines"),
        strip.text.y.left  = element_text(angle = 0, size = 8, face = "bold",
                                          colour = INK),
        strip.placement    = "outside") +
  guides(fill = guide_legend(nrow = 1))

save_tif("Fig2.tif", fig2, 7.5, 8.4)

# =============================================================================
# FIGURE 3  Racial disparities across five models           6.0 x 7.0 in
# =============================================================================

MODEL_LEVELS <- c("Model 1: Demographics only",
                  "Model 2: + Low education",
                  "Model 3: + Unemployment",
                  "Model 4: + Poverty",
                  "Model 5: + All SES measures")

# fig3_data.csv from 3_04 (race IRRs, Models 1-5)
racial_data <- read_csv(file.path(out_dir, "fig3_data.csv")) |>
  mutate(model = factor(MODEL_LEVELS[model], levels = MODEL_LEVELS),
         race  = RACE_LEVELS[race_num])

model_colors <- setNames(c("#0072B2","#CC79A7","#009E73","#E69F00","#D55E00"),
                         MODEL_LEVELS)

check_range(racial_data, 0.28, 1.5, c("irr", "lower_ci", "upper_ci"), "Fig 3")

fig3 <- ggplot(racial_data, aes(irr, fct_rev(race), colour = model)) +
  # bands pinned to the panel edges with -Inf/Inf so they resize with the figure
  annotate("rect", xmin = -Inf, xmax = 1, ymin = -Inf, ymax = Inf,
           fill = "#EAF2F8", alpha = 0.55) +
  annotate("rect", xmin = 1, xmax = Inf, ymin = -Inf, ymax = Inf,
           fill = "#FDF2E9", alpha = 0.55) +
  geom_vline(xintercept = 1, linetype = "dashed", colour = INK, linewidth = 0.4) +
  geom_errorbarh(aes(xmin = lower_ci, xmax = upper_ci),
                 position = position_dodge(width = 0.6),
                 height = 0, linewidth = 0.6) +
  geom_point(position = position_dodge(width = 0.6), size = 2.1, shape = 16) +
  scale_x_log10(breaks = c(0.3,0.4,0.5,0.75,1.0,1.25,1.5),
                labels = c("0.3","0.4","0.5","0.75","1.0","1.25","1.5"),
                limits = c(0.28, 1.5), expand = c(0, 0)) +
  scale_y_discrete(expand = expansion(add = 0.6)) +
  scale_colour_manual(values = model_colors, name = NULL) +
  labs(x = "Incidence rate ratio (log scale)", y = NULL) +
  theme_fig(10) +
  theme(panel.grid.major.y   = element_blank(),
        legend.justification = "left") +
  # ncol = 2, byrow = FALSE fills column-wise: Models 1-3 left, 4-5 right
  guides(colour = guide_legend(ncol = 2, byrow = FALSE))

save_tif("Fig3.tif", fig3, 6.0, 7.0)

# =============================================================================
# FIGURE 4  Race x socioeconomic interaction forest plots   7.5 x 4.5 in
# =============================================================================

# fig4_data.csv from 3_04 (Q2-Q5 vs Q1 within race), Q1 = 1 added here
data4 <- read_csv(file.path(out_dir, "fig4_data.csv"))
data4 <- data4 |>
  bind_rows(expand_grid(ses_var = unique(data4$ses_var), race_num = 1:5, fifth = 1,
                        irr = 1, ci_lower = 1, ci_upper = 1)) |>
  mutate(race = RACE_LEVELS[race_num]) |>
  select(race, ses_var, fifth, irr, ci_lower, ci_upper)

data4$race    <- factor(data4$race, levels = RACE_LEVELS)
data4$ses_var <- factor(data4$ses_var,
                        levels = c("Low education","Unemployment","Poverty"))
data4 <- data4 |>
  arrange(ses_var, race, fifth) |>
  group_by(ses_var) |>
  mutate(y_pos = (6 - as.numeric(race)) * 6 + (6 - fifth)) |>
  ungroup()

create_forest_plot <- function(data_subset, title) {
  data_subset <- data_subset |>
    mutate(race_label_full = recode(as.character(race),
             "American Indian/Alaska Native" = "American Indian/\nAlaska Native",
             "Black/African American"        = "Black/African\nAmerican"))
  y_labels_data <- data_subset |>
    arrange(desc(y_pos)) |>
    mutate(display_label = if_else(fifth == 1, race_label_full,
                                   paste0("  Quintile ", fifth)))
  y_breaks <- y_labels_data$y_pos
  y_labels <- y_labels_data$display_label

  p <- ggplot(data_subset, aes(irr, y_pos, colour = race)) +
    geom_vline(xintercept = 1, linetype = "dashed", colour = INK, linewidth = 0.5) +
    geom_errorbarh(aes(xmin = ci_lower, xmax = ci_upper),
                   height = 0.3, linewidth = 0.6) +
    geom_point(size = 2.2, shape = 18) +
    scale_colour_manual(values = race_colors, guide = "none") +
    scale_x_continuous(limits = c(0.5, 2.8),
                       breaks = c(0.5,0.75,1.0,1.25,1.5,2.0,2.5),
                       labels = c("0.5","0.75","1.0","1.25","1.5","2.0","2.5"),
                       expand = c(0.01, 0)) +
    scale_y_continuous(breaks = y_breaks, labels = y_labels, expand = c(0.02, 0)) +
    labs(title = title, x = "Incidence rate ratio (95% CI)", y = NULL) +
    theme_fig(9) +
    theme(axis.text.y        = element_text(size = 7.5, hjust = 1, lineheight = 0.9,
                                            colour = INK,
                                            face = ifelse(grepl("Quintile", y_labels),
                                                          "plain", "bold")),
          panel.grid.major.y = element_blank(),
          legend.position    = "none",
          plot.margin        = margin(8, 8, 8, 4))

  seps <- data_subset |> group_by(race) |> summarize(max_y = max(y_pos), .groups = "drop") |>
    filter(race != "White") |> pull(max_y)
  for (s in seps) p <- p + geom_hline(yintercept = s + 0.5,
                                      colour = "grey75", linewidth = 0.3)
  p
}

check_range(data4, 0.5, 2.8, c("irr", "ci_lower", "ci_upper"), "Fig 4")

p_edu   <- create_forest_plot(filter(data4, ses_var == "Low education"), "A) Low education")
p_unemp <- create_forest_plot(filter(data4, ses_var == "Unemployment"),  "B) Unemployment")
p_pov   <- create_forest_plot(filter(data4, ses_var == "Poverty"),       "C) Poverty")

fig4 <- plot_grid(p_edu, p_unemp, p_pov, nrow = 1, align = "h")

save_tif("Fig4.tif", fig4, 7.5, 4.5)

cat("\nAll four figures written as TIFF, 300 dpi, LZW.\n")