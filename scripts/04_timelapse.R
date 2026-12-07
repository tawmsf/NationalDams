# 04_timelapse.R
# Project 3 - national dams study
# Timelapse: standing dams (NID) by year completed, with removals (American Rivers) lighting up red.
# Needs work/nid_clean.csv and work/ar_clean.csv from 01_load_clean.R
# cite American Rivers + DOI https://doi.org/10.6084/m9.figshare.5234068

library(tidyverse)
library(sf)
library(tigris)
library(magick)     # stitches the frames into a gif; install.packages("magick") if missing
options(tigris_use_cache = TRUE)

work_dir <- "work"; maps_dir <- "maps"
frames_dir <- file.path(maps_dir, "timelapse_frames")
dir.create(frames_dir, showWarnings = FALSE)

nid <- read_csv(file.path(work_dir, "nid_clean.csv"), show_col_types = FALSE) %>%
  filter(is_associated_structure == "No", !is.na(year_completed_num), !is.na(latitude), !is.na(longitude))
ar  <- read_csv(file.path(work_dir, "ar_clean.csv"), show_col_types = FALSE) %>%
  filter(!is.na(year_removed_num), !is.na(latitude), !is.na(longitude))

# lower 48 only for the timelapse (AK/HI would shrink everything); keep it simple with a bounding box
in_box <- function(d) d %>% filter(between(longitude, -125, -66), between(latitude, 24, 50))
nid <- in_box(nid); ar <- in_box(ar)
nrow(nid); nrow(ar)   # about 72,400 and 2,000 last time I checked in python

# state outlines so it reads as a map and not just dots
states <- states(cb = TRUE, year = 2022) %>% filter(!STUSPS %in% c("AK","HI","PR","VI","GU","AS","MP"))

# faint lat/long grid for the nav-screen look
grid <- st_graticule(lon = seq(-130, -60, by = 5), lat = seq(20, 55, by = 5), ndiscr = 100)

# ---- one frame per year ----
# every 2 years from 1850 keeps it ~90 frames, change by= if the gif is too slow/fast
years <- seq(1850, 2026, by = 2)

make_frame <- function(y) {
  s <- nid %>% filter(year_completed_num <= y)
  r <- ar  %>% filter(year_removed_num <= y)
  fresh <- r %>% filter(year_removed_num > y - 4)   # removals from the last few years get a brighter "ping"

  p <- ggplot() +
    geom_sf(data = grid, color = "#1b2a3d", linewidth = 0.15) +                     # faint nav grid
    geom_sf(data = states, fill = "#0f1a28", color = "#2c3a4d", linewidth = 0.2) +
    geom_point(data = s, aes(longitude, latitude), color = "#5aa9e6", size = 0.15, alpha = 0.5) +
    # glow = same dots drawn bigger and faint underneath, then the solid dot on top
    geom_point(data = r, aes(longitude, latitude), color = "#ff5a4e", size = 3.2, alpha = 0.10) +
    geom_point(data = r, aes(longitude, latitude), color = "#ff5a4e", size = 1.6, alpha = 0.25) +
    geom_point(data = r, aes(longitude, latitude), color = "#ff5a4e", size = 0.7, alpha = 1) +
    geom_point(data = fresh, aes(longitude, latitude), color = "#ffd2cc", size = 1.1, alpha = 1) +
    # stats sit in the empty ocean/Mexico space at the bottom left so they don't cover any states
    annotate("text", x = -124.5, y = 30.8, label = paste0("YEAR ", y), hjust = 0, vjust = 1,
             family = "mono", fontface = "bold", size = 7, color = "#9fd3ff") +
    annotate("text", x = -124.5, y = 28.6, hjust = 0, vjust = 1, family = "mono", size = 3, color = "#9fd3ff",
             lineheight = 1.1,
             label = paste0("STANDING  ", formatC(nrow(s), big.mark = ",", width = 7), "\n",
                            "REMOVED   ", formatC(nrow(r), big.mark = ",", width = 7))) +
    coord_sf(xlim = c(-125, -66), ylim = c(24, 50), expand = FALSE) +
    labs(caption = "Sources: USACE National Inventory of Dams; American Rivers Dam Removal Database v14, doi.org/10.6084/m9.figshare.5234068") +
    theme_void(base_family = "mono") +
    theme(plot.background = element_rect(fill = "#080d14", color = NA),
          plot.caption = element_text(color = "grey60", size = 6, hjust = 0.5))
  ggsave(file.path(frames_dir, sprintf("frame_%04d.png", y)), p, width = 8, height = 5, dpi = 120)
}

# clear out old frames first so a rerun never mixes old and new layouts
unlink(list.files(frames_dir, full.names = TRUE))
walk(years, make_frame)   # takes a few minutes

# ---- stitch ----
files <- list.files(frames_dir, pattern = "frame_.*png$", full.names = TRUE)
img <- image_read(files)
img <- image_join(img, rep(img[length(img)], 12))   # hold on the last frame so it doesn't loop instantly
gif <- image_animate(img, fps = 10)   # fps has to divide 100 evenly (5, 10, 20, 25...), 8 errors out
image_write(gif, file.path(maps_dir, "dams_timelapse.gif"))

# notes to self:
# - blue = dams still standing today, by the year they were finished. so it undercounts the old
#   stuff that's already gone (that's the catch with NID being only standing dams)
# - red = removals, which only start to show up in the 1970s+, and mostly recently
# - ~19k dams have no year so they never show up at all
