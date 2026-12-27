# PPP Loans and Texas Health Care Jobs

Did Texas counties that received more Paycheck Protection Program (PPP) money per health care worker keep more health care jobs?

**Short answer:** there is no clear effect. Jobs in low-funding counties changed by −1.4% compared with middle-funding counties (p = 0.50, 205 counties). The data cannot rule out a modest effect.

**Paper:** [paper/texas_ppp_did_paper.pdf](paper/texas_ppp_did_paper.pdf)

![Event study](outputs/figures/fig3_event_study.png)

## How it improves on my Georgia paper

This study is an enhanced version of my 2025 graduate paper on Georgia. The [paper](original/paper/PPP-Employment-Georgia-2025.pdf) and its cleaned-up code are in [`original/`](original/).

| | Georgia (2025) | Texas (2026) |
| :--- | :--- | :--- |
| Counties and time | 134 counties, 2019–2020 | 205 counties, 2017–2022 |
| Time effects | Quarter of the year | Every quarter has its own effect |
| Trends before the loans | Not tested | Event study |
| Hidden job counts | Not handled | Results repeated for 116 counties with steady data |
| Data work | R scripts | Separate, tested [Python pipeline](https://github.com/qlalani/texas-health-jobs-pipeline) |

## Method

- Counties split into low, middle and high PPP dollars per worker
- Difference-in-differences with county and quarter fixed effects, 2019-2020
- Quarterly event study, 2017-2022
- Every main result shown for all 205 counties and for the 116 counties whose data are reported consistently

## Files

| Path | Contents |
|---|---|
| `R/01_load.R` | Reads the pipeline tables and defines the samples |
| `R/02_models.R` | All models |
| `R/03_figures.R` | The three figures |
| `run_all.R` | Rebuilds everything |
| `paper/paper.Rmd` | Paper source. Results are filled in from the models |
| `tests/test_results.R` | Checks on the data and results |
| `outputs/` | Tables, figures and package versions |
| `original/` | The 2025 Georgia paper, with its data and code |

## Run it

The data come from [texas-health-jobs-pipeline](https://github.com/qlalani/texas-health-jobs-pipeline). Clone it next to this project, or set `PPP_DATA_DIR` to its `data/published` folder.

You need R, pandoc and a LaTeX installation with xelatex. The paper uses the Charter font, which comes with macOS.

```r
install.packages(c("fixest", "nanoparquet", "ggplot2", "patchwork", "scales", "sf", "jsonlite", "rmarkdown", "testthat"))
```

```bash
Rscript run_all.R
Rscript tests/test_results.R
```
