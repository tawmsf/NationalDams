# 05_state_spotlights.R
# Project 3 - national dams study
# State spotlights: where the removals are and when they happened.
# Needs work/nid_clean.csv, work/ar_clean.csv, results/dams_by_state.csv
# cite American Rivers + DOI https://doi.org/10.6084/m9.figshare.5234068

library(tidyverse)
library(sf)
library(tigris)
options(tigris_use_cache = TRUE)

work_dir <- "work"; maps_dir <- "maps"; results_dir <- "results"

nid <- read_csv(file.path(work_dir, "nid_clean.csv"), show_col_types = FALSE) %>%
  filter(is_associated_structure == "No", !is.na(latitude), !is.na(longitude))
ar  <- read_csv(file.path(work_dir, "ar_clean.csv"), show_col_types = FALSE) %>%
  filter(!is.na(latitude), !is.na(longitude))
by_state <- read_csv(file.path(results_dir, "dams_by_state.csv"), show_col_types = FALSE)

# picks: top by removals / share removed. swap these out if the story needs different ones
# (check by_state first, I picked from the 02 results)
by_state %>% arrange(desc(dams_removed)) %>% slice_head(n = 10)
spotlight <- c("PA", "WI", "CA", "OR")

states_sf <- states(cb = TRUE, year = 2022)
cap <- "Sources: USACE National Inventory of Dams; American Rivers Dam Removal Database v14, doi.org/10.6084/m9.figshare.5234068"

spot_map <- function(st) {
  outline <- states_sf %>% filter(STUSPS == st)
  n_st <- nid %>% filter(state_abb == st)
  a_st <- ar  %>% filter(state_main == st)
  info <- by_state %>% filter(state_abb == st)

  ggplot() +
    geom_sf(data = outline, fill = "grey95", color = "grey30") +
    geom_point(data = n_st, aes(longitude, latitude), color = "steelblue", size = 0.4, alpha = 0.4) +
    geom_point(data = a_st, aes(longitude, latitude, color = year_removed_num), size = 1.6) +
    scale_color_viridis_c(option = "inferno", direction = -1, name = "Year removed", na.value = "grey40") +
    coord_sf(xlim = st_bbox(outline)[c("xmin","xmax")], ylim = st_bbox(outline)[c("ymin","ymax")]) +
    labs(title = paste0(st, ": ", info$dams_removed, " removed, ", format(info$dams_standing, big.mark = ","), " standing"),
         subtitle = paste0(round(info$pct_removed, 1), "% of dams ever recorded have been removed"),
         caption = cap) +
    theme_void() +
    theme(plot.title = element_text(face = "bold"), plot.caption = element_text(size = 6))
}

spot_time <- function(st) {
  ar %>% filter(state_main == st, !is.na(year_removed_num)) %>%
    count(year_removed_num) %>%
    ggplot(aes(year_removed_num, n)) +
    geom_col(fill = "#c0392b") +
    labs(title = paste0(st, ": dam removals per year"), x = NULL, y = "Removals", caption = cap) +
    theme_minimal() +
    theme(plot.caption = element_text(size = 6))
}

for (st in spotlight) {
  m <- spot_map(st); t <- spot_time(st)
  print(m); print(t)
  ggsave(file.path(maps_dir, paste0("spot_", st, "_map.png")),  m, width = 7, height = 6, dpi = 200)
  ggsave(file.path(maps_dir, paste0("spot_", st, "_years.png")), t, width = 7, height = 4, dpi = 200)
}

# notes to self:
# - blue = standing dams (all, even undated ones), colored dots = removals by year
# - the earlier close-ups in the sheet (Elwha, Condit, Savage Rapids, Klamath) are single big dams,
#   could do those as a separate zoomed-in panel but the removal dates need checking first
