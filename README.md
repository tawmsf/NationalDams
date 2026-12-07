# Where Dams Come Down: A National Look at Dam Removal in the United States

GES4070 Geovisualization, Project 3 · Thomas Favreau · University of Colorado Colorado Springs · Fall 2026

How have U.S. dam removals changed over time, and which states have removed the largest share of their dams? This project compares the National Inventory of Dams (dams that stand today) with the American Rivers Dam Removal Database (dams that have been removed), by state and by decade. All cleaning, counting and mapping is done in R.

![Timelapse of standing dams (blue) and removed dams (red), 1850-2026](maps/dams_timelapse.gif)

## Main findings

- Counting main dams only, there are 91,666 standing dams in the NID and 2,338 removals in the American Rivers database.
- Removals per decade grew from 12 in the 1950s to 190 in the 1990s, 474 in the 2000s and 865 in the 2010s. The 2020s already have 524.
- Pennsylvania has removed the largest share of its recorded dams (22.3%), followed by Hawaii (17.9%), Vermont (17.2%), Wisconsin (15.1%) and California (11.7%).
- Pennsylvania (425), California (191) and Wisconsin (173) have the most recorded removals.

| Share of dams removed, by state | Removals per decade |
|---|---|
| ![](maps/map_pct_removed.png) | ![](maps/dams_built_vs_removed_by_decade.png) |

More figures are in [`maps/`](maps/): standing and removed dams by state, and a map plus removals-per-year chart for PA, WI, CA and OR.

## Data

| Dataset | What it records | Source |
|---|---|---|
| National Inventory of Dams (NID), updated 2026-11-30 | Dams that exist today | U.S. Army Corps of Engineers, https://nid.sec.usace.army.mil/#/downloads |
| American Rivers Dam Removal Database, version 14 | Dams that have been removed | American Rivers, https://doi.org/10.6084/m9.figshare.5234068 (CC BY 4.0) |

The American Rivers files are included in `raw/`. The NID file (`nation.csv`, about 70 MB) is not included: download the CSV from the NID downloads page and save it as `raw/nation.csv`.

**Please cite American Rivers and the DOI above when using the removal data.**

## How to reproduce

1. Open `P3_NationalDams.Rproj` in RStudio so the working directory is the project folder.
2. Install packages: `install.packages(c("tidyverse", "janitor", "sf", "tigris", "magick"))`
3. Put `nation.csv` in `raw/`.
4. Run the scripts in order:

| Script | What it does |
|---|---|
| `scripts/01_load_clean.R` | Reads both files, cleans states, years and coordinates, writes `work/ar_clean.csv` and `work/nid_clean.csv` |
| `scripts/02_counts.R` | Dams standing and removed by state and decade; share removed; writes CSVs to `results/` and a decade chart |
| `scripts/03_map_states.R` | State choropleth maps (standing, removed, % removed) |
| `scripts/05_state_spotlights.R` | Map and removals-per-year chart for PA, WI, CA and OR |
| `scripts/04_timelapse.R` | Renders frames and stitches `maps/dams_timelapse.gif` (takes several minutes) |

## Methods and limitations

- The two datasets barely overlap (only 149 of the 549 American Rivers records with an NID ID appear in the NID), so they are compared side by side, not joined.
- Only main dams are counted from the NID (`Is Associated Structure? = No`), so dikes, spillways and similar structures are not counted twice.
- The NID lists dams that are still standing, so dams that were removed or failed long ago are missing from the early decades. About 19,000 standing dams have no completion year and cannot be placed in a decade.
- American Rivers only records removals that were reported to it, so low counts in a state may reflect reporting, not fewer removals.
- DC has no dams in the NID, so its share removed is not meaningful and is left blank on the maps.
- "Built" and "removed" decade counts measure different events and are not a running total.

## Repository structure

```
raw/        original downloads (American Rivers files; nation.csv is downloaded separately)
work/       cleaned data written by 01_load_clean.R (not tracked)
scripts/    numbered R scripts
results/    summary tables
maps/       exported figures and the timelapse
docs/       storyline and notes
```

## AI use

This project was done with LLM assistance, which Dr. Yin approved for analysis and visualization. I suggested things to the LLM, ran all code, checked the output, downloaded and cited the data myself. Log of where AI helped:

- 2026-12-02: storyline, data plan and project folder setup (Claude)
- 2026-12-02 to 2026-12-04: drafting and debugging the R scripts for cleaning, counting, mapping, spotlights and the timelapse; cross-checking the counting logic with a second implementation in Python; drafting the slide outlines, handout and speaker notes (Claude)

## Author

Thomas Favreau, UCCS GES program. Course: GES4070 Geovisualization, instructor Dr. Fuzhen Yin.
