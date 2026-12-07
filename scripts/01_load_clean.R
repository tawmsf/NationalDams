# 01_load_clean.R
# Project 3 - national dams study
# Read the NID (standing dams) and American Rivers (removed dams) files from raw/,
# clean them up, and save cleaned copies to work/ for the later scripts.

library(tidyverse)   # readr, dplyr, stringr, ggplot2
library(janitor)     # clean_names()
library(sf)

# working directory should be the project folder (open the .Rproj)
raw_dir  <- "raw"
work_dir <- "work"

# ---- American Rivers removals ----
# version 14, posted 2026-10-06. cite American Rivers + the DOI in the write-up and maps
# DOI: https://doi.org/10.6084/m9.figshare.5234068

# read everything as text first, the year columns have stuff like "1930s" in them
ar_raw <- read_csv(file.path(raw_dir, "ARDamRemovalList_Figshare_Oct2026.csv"),
                   col_types = cols(.default = col_character())) %>%
  clean_names()

nrow(ar_raw)   # 2338 when I looked

ar <- ar_raw %>%
  mutate(
    # state has trailing spaces ("ID ") and a few multi-state dams ("CT; RI")
    state       = str_trim(state),
    multi_state = str_detect(state, ";"),
    state_main  = str_extract(state, "^[A-Z]{2}"),   # first state listed

    # only keep years that are a clean 4-digit number
    # (a few are "pre-1959", "1930s", "2014 (or 1993)", those turn into NA)
    # filtering the text first so as.integer() doesn't throw coercion warnings
    year_removed_num = as.integer(if_else(str_detect(year_removed, "^\\d{4}$"), year_removed, NA_character_)),
    year_built_num   = as.integer(if_else(str_detect(year_built,   "^\\d{4}$"), year_built,   NA_character_)),

    decade_removed = floor(year_removed_num / 10) * 10,

    latitude  = as.numeric(latitude),
    longitude = as.numeric(longitude)
  )

# how much is missing? (last time: ~140 no removal year, ~197 no coordinates,
# only ~786 with a usable year built, only ~549 with an NID_ID)
ar %>%
  summarise(
    n               = n(),
    no_year_removed = sum(is.na(year_removed_num)),
    no_coords       = sum(is.na(latitude) | is.na(longitude)),
    no_year_built   = sum(is.na(year_built_num)),
    has_nid_id      = sum(!is.na(nid_id) & nid_id != "")
  )

# removals per year, per decade, per state
ar %>% count(year_removed_num) %>% arrange(year_removed_num) %>% print(n = 20)
ar %>% count(decade_removed) %>% arrange(decade_removed)
ar %>% count(state_main, sort = TRUE) %>% print(n = 15)

# ---- NID ----
# nation.csv from the NID downloads page (updated 2026-11-30)
# the first line of the file is "Data Last Updated:,2026-11-30" and the real header is on line 2,
# so skip = 1 (without it readr reads that first line as the header and gets 2 columns)
nid_raw <- read_csv(file.path(raw_dir, "nation.csv"),
                    skip = 1,
                    col_types = cols(.default = col_character())) %>%
  clean_names()

ncol(nid_raw)   # should be a lot more than 2 now
nrow(nid_raw)   # 92,674 when I checked
names(nid_raw)

nid <- nid_raw %>%
  mutate(
    # NID has full state names, AR uses 2-letter codes, so make a code column to match
    state_abb = coalesce(
      state.abb[match(state, state.name)],
      case_match(state,
                 "Puerto Rico"          ~ "PR",
                 "Guam"                 ~ "GU",
                 "District of Columbia" ~ "DC",
                 .default = NA_character_)
    ),

    # year completed has "Undetermined" in it (about 20%) and a couple of 0s, so only keep real years
    year_completed_num = as.integer(if_else(str_detect(year_completed, "^\\d{4}$"), year_completed, NA_character_)),
    year_completed_num = if_else(year_completed_num < 1700, NA_integer_, year_completed_num),
    decade_built       = floor(year_completed_num / 10) * 10,

    latitude  = as.numeric(latitude),
    longitude = as.numeric(longitude)
  )

# quick checks
nid %>% count(is_associated_structure)     # main dams are the "No" rows, count only those later
nid %>% summarise(
  n          = n(),
  no_year    = sum(is.na(year_completed_num)),
  no_coords  = sum(is.na(latitude) | is.na(longitude)),
  dup_nid_id = sum(duplicated(nid_id))
)
nid %>% count(year_completed_category)
nid %>% count(decade_built) %>% arrange(decade_built) %>% print(n = 30)
nid %>% count(state_abb, sort = TRUE) %>% print(n = 15)
nid %>% filter(is.na(state_abb)) %>% count(state)    # anything here didn't match a state code

# how many AR dams with an NID_ID are actually in the NID? (only ~149 of 549 last time)
ar %>%
  filter(!is.na(nid_id), nid_id != "") %>%
  summarise(with_id = n(), found_in_nid = sum(nid_id %in% nid$nid_id))

# ---- save cleaned copies so later scripts don't redo this ----
dir.create(work_dir, showWarnings = FALSE)
write_csv(ar,  file.path(work_dir, "ar_clean.csv"))
write_csv(nid, file.path(work_dir, "nid_clean.csv"))   # about 70 MB
