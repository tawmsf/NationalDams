# 02_counts.R
# Project 3 - national dams study
# Counts: dams standing (NID) vs dams removed (American Rivers), by state and by decade.
# Needs work/ar_clean.csv and work/nid_clean.csv from 01_load_clean.R
# cite American Rivers + DOI https://doi.org/10.6084/m9.figshare.5234068 anywhere these numbers show up

library(tidyverse)

work_dir    <- "work"
results_dir <- "results"
maps_dir    <- "maps"

ar  <- read_csv(file.path(work_dir, "ar_clean.csv"),  show_col_types = FALSE)
nid <- read_csv(file.path(work_dir, "nid_clean.csv"), show_col_types = FALSE)   # takes a bit

# NID has some "associated structures" (dikes, spillways, etc) that share a dam's NID ID.
# only count the main dams so one dam isn't counted twice
nid_dams <- nid %>% filter(is_associated_structure == "No")
nrow(nid_dams)   # 91,666 when I checked

# ---- by state ----
dams_state <- nid_dams %>% count(state_abb, name = "dams_standing")

rem_state <- ar %>%
  count(state_main, name = "dams_removed") %>%
  rename(state_abb = state_main)

by_state <- full_join(dams_state, rem_state, by = "state_abb") %>%
  mutate(
    across(c(dams_standing, dams_removed), ~ replace_na(.x, 0)),
    total_ever  = dams_standing + dams_removed,
    pct_removed = 100 * dams_removed / total_ever
  ) %>%
  arrange(desc(pct_removed))

by_state %>% print(n = 15)

# heads up on a few things:
# - DC shows 100% removed because the NID file has no DC dams at all, ignore or drop it
# - ~149 removed dams also have an NID record, so total_ever double counts those a little
# - removals only count what American Rivers has been told about, so low numbers in
#   states like TX (about 14 removals vs 7,400 dams) might just be less reporting

write_csv(by_state, file.path(results_dir, "dams_by_state.csv"))

# ---- by decade ----
built_decade <- nid_dams %>%
  count(decade_built, name = "dams_built") %>%
  rename(decade = decade_built)

removed_decade <- ar %>%
  count(decade_removed, name = "dams_removed") %>%
  rename(decade = decade_removed)

by_decade <- full_join(built_decade, removed_decade, by = "decade") %>%
  filter(!is.na(decade)) %>%          # drops the unknown-year rows
  arrange(decade) %>%
  mutate(across(c(dams_built, dams_removed), ~ replace_na(.x, 0)))

by_decade %>% print(n = 30)

# how many NID dams have no usable completion year (about 19,000 of 91,666 last time)
nid_dams %>% summarise(unknown_year = sum(is.na(year_completed_num)), n = n())

# note: "built" = dams still standing that were completed that decade (so it misses dams
# built then removed), "removed" = dams taken out that decade. they're different events,
# not a running total

write_csv(by_decade, file.path(results_dir, "dams_by_decade.csv"))

# ---- removals per year ----
rem_year <- ar %>%
  filter(!is.na(year_removed_num)) %>%
  count(year_removed_num, name = "removals")

write_csv(rem_year, file.path(results_dir, "removals_by_year.csv"))

# ---- quick chart: built vs removed by decade ----
# different scales (tens of thousands vs hundreds) so each gets its own panel
p_decade <- by_decade %>%
  pivot_longer(c(dams_built, dams_removed), names_to = "measure", values_to = "dams") %>%
  mutate(measure = recode(measure,
                          dams_built   = "Standing dams, by decade completed (NID)",
                          dams_removed = "Dams removed, by decade (American Rivers)")) %>%
  ggplot(aes(x = decade, y = dams)) +
  geom_col() +
  facet_wrap(~ measure, ncol = 1, scales = "free_y") +
  labs(x = "Decade", y = "Number of dams",
       caption = "Sources: US Army Corps of Engineers NID (Nov 2026); American Rivers Dam Removal Database v14, doi.org/10.6084/m9.figshare.5234068") +
  theme_minimal()

p_decade
ggsave(file.path(maps_dir, "dams_built_vs_removed_by_decade.png"), p_decade,
       width = 8, height = 6, dpi = 200)
