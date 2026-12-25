# Do shrinking counties apply less for federal flood mitigation?

Final project for CLMTG5120, Machine Learning and AI for Climate (Columbia University, Fall 2026).
Author: Xinyue Wen. Paper: [PDF](paper/Wen_Xinyue_ML_Final_Paper.pdf), [Word](paper/Wen_Xinyue_ML_Final_Paper.docx)

**Question.** After accounting for the flood propensity implied by a county's weather and for its size in 1990, are persistently shrinking U.S. counties still less likely to apply for FEMA's BRIC and FMA flood-mitigation grants?

**Answer.** Shrinking counties were about 5 percentage points less likely to apply than similar counties (95% interval 1.8 to 8.2), compared with a raw gap of 16.2 points. Most of the difference between the two numbers comes from county size and other 1990 characteristics. The remaining gap is less certain under other definitions of applying: it is 2.4 points (−0.7 to 5.5) when only single-county applications count. These are associations and cannot show that decline causes fewer applications.

The flood model behind the propensity has a Brier skill score of 0.140 on the test years 2020–2023, compared with 0.116 for logistic regression on the same features.

![Estimated gap by definition of applying](outputs/figures/model2_outcome_definitions.png)

*Estimated gap by definition of applying. Negative values mean that shrinking counties were less likely to apply. Parentheses give the number of counties that applied, out of 3,108. BRIC and FMA are FEMA's two annual competitions; project scoping means planning a project.*

## How the project works

| Step | File | What it does |
|---|---|---|
| 0 | `scripts/00_download.sh` | Downloads the raw NOAA files (about 700 MB) |
| 1 | `notebooks/01_data_prep.ipynb` | Turns daily weather and storm reports into a table with one row per county and month |
| 2 | `notebooks/02_flood_propensity_model.ipynb` | Model 1: predicts monthly flood reports from weather, tests on 2020–2023, and computes a flood propensity for each county |
| 3 | `notebooks/03_who_applies.ipynb` | Model 2: estimates the gap for shrinking counties and predicts which counties apply |

The notebooks are saved with their outputs, so the results can be read without running anything.

**Data splits**

| Model | Training and validation | Test |
|---|---|---|
| Model 1 | 2007–2019 in four year blocks, with a second validation loop for tuning | 2020–2023 |
| Model 2, prediction | Five spatial folds made of 3° × 3° cells, three random assignments | Held-out folds |
| Model 2, gap | Each county is predicted by models trained on the other four of five random folds, 20 repetitions; spatial blocks as a stricter version | Not applicable |

## Reproduce the results

You need [Miniforge](https://github.com/conda-forge/miniforge) or another conda installation, about 1 GB of disk space for the data (plus the conda environment), and a bash shell with `curl` (on Windows, Git Bash).

```bash
# 1. Create the environment
conda env create -f environment.yml
conda activate mlclim

# 2. Download the raw NOAA data
bash scripts/00_download.sh

# 3. Run the notebooks in order
cd notebooks
jupyter nbconvert --to notebook --execute --inplace --ExecutePreprocessor.timeout=3600 01_data_prep.ipynb
jupyter nbconvert --to notebook --execute --inplace --ExecutePreprocessor.timeout=3600 02_flood_propensity_model.ipynb
jupyter nbconvert --to notebook --execute --inplace --ExecutePreprocessor.timeout=3600 03_who_applies.ipynb
```

On a laptop, notebook 02 takes about 8 minutes and notebook 03 about 10 minutes. Random seeds are fixed. Small differences can still appear with other package versions, or if NOAA has updated a Storm Events file since December 24, 2026.

## Data

| Data | Source | In this repository? |
|---|---|---|
| Daily precipitation and temperature, county averages, 1981–2023 | [NOAA nClimGrid-Daily](https://www.ncei.noaa.gov/products/land-based-station/nclimgrid-daily), EpiNOAA files | No, step 0 downloads them |
| Flood and flash-flood reports, 1996–2023 | [NOAA Storm Events Database](https://www.ncei.noaa.gov/stormevents/) | No, step 0 downloads them |
| Mitigation subapplications, FY2020–2023 | [OpenFEMA HMA Subapplications v2](https://www.fema.gov/openfema-data-page/hma-subapplications-v2), retrieved December 1, 2026 | Yes, `data/external/gis_project/` |
| Inland-flood exposure | [FEMA National Risk Index](https://www.fema.gov/about/openfema/data-sets/national-risk-index-data) v1.20 | Yes, in `county_analysis.csv` |
| Population 1990–2020 on 2010 boundaries | [IPUMS NHGIS](https://www.nhgis.org/) v21.0 | Yes, in `county_analysis.csv` |
| Income and education, 1990 | U.S. Bureau of Economic Analysis table CAINC1; USDA Economic Research Service | Yes, `econ1990.csv` |
| Metropolitan status, 1993 | [USDA Rural-Urban Continuum Codes](https://www.ers.usda.gov/data-products/rural-urban-continuum-codes/) | Yes, in `county_period_panel.csv` |
| County boundaries, 2010 | U.S. Census Bureau TIGER/Line | Yes, simplified |

The files in `data/external/gis_project/` were prepared for my GIS course project (QMSS GR5070), which studied the same grant programs with regression models. The flood model, the BRIC and FMA outcome, and the machine-learning analysis are new in this project.

## Folders

```
scripts/          download script
notebooks/        the three notebooks, with outputs
data/external/    prepared input tables (included)
data/raw/         NOAA downloads (not included)
data/processed/   tables written by the notebooks (large files not included)
outputs/tables/   the main result tables as .csv
outputs/figures/  the figures as .png
paper/            the paper
```

`outputs/tables/` holds most of the numbers reported in the paper; the rest are printed in the notebooks. File names start with `model1_` or `model2_`.

## Limits to keep in mind

- The propensity describes how often a county's weather resembles weather that produced flood reports. It is not a measure of physical flood hazard, because rivers, terrain, drainage and storm surge are not in the model.
- "Applied" means that a local application that reached FEMA names the county. The applicant can be the county, a town in it or a regional body. Applications stopped by a state are not visible.
- Most shrinking counties were already losing people before 1990, so controlling for 1990 population may hide part of the gap. Notebook 03 repeats the estimate with earlier populations.
- The comparison of outcome definitions was made after the main estimate was known, so it is exploratory.
- The model should not be used to decide who deserves funding.

## Use of AI

I used Claude Code (Anthropic; models Claude Fable 5.2 and Claude Opus 5.6) on my own computer. It helped narrow the design, wrote and ran most of the code, checked the analysis for errors, and drafted the text of the paper and this README. I chose the research question and the scope, and I am responsible for the content.

## Data terms

This product uses the Federal Emergency Management Agency's OpenFEMA API, but is not endorsed by FEMA. The Federal Government or FEMA cannot vouch for the data or analyses derived from these data after the data have been retrieved from the Agency's website(s).

The population data come from IPUMS NHGIS, whose terms do not allow redistribution without permission. Please download them from NHGIS instead of reusing the copy in this repository.

Population data: Jonathan Schroeder, David Van Riper, Steven Manson, Grace Cooper, Zachary Krause, Tracy Kugler, Tsu Zhu, and Steven Ruggles. IPUMS National Historical Geographic Information System: Version 21.0 [dataset]. Minneapolis, MN: IPUMS. 2026. http://doi.org/10.18128/D050.V21.0
