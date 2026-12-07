# 03_map_states.R
# Project 3 - national dams study
# State maps: dams standing, dams removed, and % removed.
# Needs results/dams_by_state.csv from 02_counts.R
# Sources for the caption: USACE NID; American Rivers Dam Removal Database v14,
# https://doi.org/10.6084/m9.figshare.5234068  (CC BY 4.0, keep the citation on every map)

library(tidyverse)
library(sf)
library(tigris)     # state boundaries, needs internet the first time
options(tigris_use_cache = TRUE)

results_dir <- "results"
maps_dir    <- "maps"

by_state <- read_csv(file.path(results_dir, "dams_by_state.csv"), show_col_types = FALSE)

# ---- state shapes ----
# cb = TRUE is the smaller generalized file, fine for a national map
# shift_geometry() moves AK and HI so they sit under the lower 48
states <- states(cb = TRUE, year = 2022) %>%
  filter(!STUSPS %in% c("VI", "GU", "AS", "MP")) %>%      # drop the territories except PR
  shift_geometry()

# join counts onto shapes (state_abb in my table = STUSPS in tigris)
map_df <- states %>%
  left_join(by_state, by = c("STUSPS" = "state_abb")) %>%
  mutate(pct_removed = if_else(STUSPS == "DC", NA_real_, pct_removed))   # DC has no NID dams, 100% is fake

# quick check that everything joined (should be just DC / PR-type stragglers)
map_df %>% st_drop_geometry() %>% filter(is.na(dams_standing)) %>% select(STUSPS, NAME)

cap <- "Sources: US Army Corps of Engineers, National Inventory of Dams; American Rivers Dam Removal Database v14, doi.org/10.6084/m9.figshare.5234068"

# one function so the three maps look the same
make_map <- function(var, title, legend_title, option = "viridis", trans = "identity") {
  ggplot(map_df) +
    geom_sf(aes(fill = .data[[var]]), color = "white", linewidth = 0.2) +
    scale_fill_viridis_c(option = option, trans = trans, na.value = "grey85", name = legend_title) +
    labs(title = title, caption = cap) +
    theme_void() +
    theme(legend.position = "bottom",
          legend.key.width = unit(1.5, "cm"),
          plot.caption = element_text(size = 7, hjust = 0.5),
          plot.title = element_text(face = "bold", hjust = 0.5))
}

# ---- 1. dams standing ----
p_standing <- make_map("dams_standing", "Dams standing by state (NID)", "Dams", option = "mako", trans = "sqrt")

# ---- 2. dams removed ----
# removals are heavily skewed (PA, WI, CA...) so sqrt scale keeps the small states visible
p_removed <- make_map("dams_removed", "Dams removed by state (American Rivers)", "Removed", option = "rocket", trans = "sqrt")

# ---- 3. % removed ----
p_pct <- make_map("pct_removed", "Dams removed as a share of all dams ever recorded", "% removed", option = "viridis")

p_standing; p_removed; p_pct

ggsave(file.path(maps_dir, "map_dams_standing.png"), p_standing, width = 9, height = 6, dpi = 200)
ggsave(file.path(maps_dir, "map_dams_removed.png"),  p_removed,  width = 9, height = 6, dpi = 200)
ggsave(file.path(maps_dir, "map_pct_removed.png"),   p_pct,      width = 9, height = 6, dpi = 200)

# notes to self:
# - gray states = no data (DC on the % map)
# - % removed is removed / (standing + removed), so a few dams double counted (see 02_counts.R)
# - used ggplot instead of tmap here just so it runs on any tmap version, can swap to tmap for the final if Dr Yin wants it
