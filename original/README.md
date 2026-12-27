# Georgia PPP and Health Care Employment

Did counties that got more Paycheck Protection Program (PPP) money per health care worker keep more health care jobs in 2020?

This is my graduate research paper for the M.S. in Applied Economics at Georgia Southern University (May 2025), with the R code cleaned up so anyone can rerun it.

**Paper as submitted:** [paper/PPP-Employment-Georgia-2025.pdf](paper/PPP-Employment-Georgia-2025.pdf)

## Method

- **Data:** 134 Georgia counties, eight quarters (2019–2020)
- **Outcome:** log of private health care jobs (clinics, hospitals, and nursing and residential care)
- **Treatment:** 2020 PPP dollars per 2019 health care worker, split into low, middle and high groups
- **Model:** difference-in-differences against the middle group, with standard errors clustered by county

## What the paper found

| Compared with middle-funded counties | Effect on log jobs | p-value |
| :--- | ---: | ---: |
| Low-funded, no controls | −0.103 | 0.003 |
| Low-funded, all controls | −0.123 | 0.003 |
| High-funded, all controls | −0.009 | 0.775 |

The code reproduces every coefficient, standard error and p-value checked in Tables 2 and 3.

## What I found when I went back to it

Two problems matter, and `R/07_corrections.R` shows what each one does.

1. **The time effects were too loose.** The paper controlled for quarter of the year (Q1–Q4), not for each specific quarter. That does not remove the shock every county felt in 2020.
2. **Some job counts come and go.** The Bureau of Labor Statistics hides small numbers to protect privacy. When a county's hospital count is hidden in one quarter and shown in the next, its total appears to jump.

| Low-funded vs. middle-funded | Effect on log jobs | p-value | Counties |
| :--- | ---: | ---: | ---: |
| As submitted | −0.103 | 0.003 | 134 |
| Correct time effects | −0.120 | 0.003 | 134 |
| Correct time effects, stable counties only | −0.035 | 0.059 | 101 |

Most of the original result comes from counties whose job data is hidden in some quarters. In counties with steady data, the gap is about a third as large and is no longer significant at the 5% level.

The paper also says PPP prevented steep losses in low-funded counties. These results do not show that. Low-funded counties lost more jobs than middle-funded ones, and no county went without PPP money to compare against.

I carried these lessons into the [Texas study](../README.md) that this folder belongs to. It has a longer window (2017–2022), an event study, a stable-county check, and a separate data pipeline rewritten in Python.

## Run it

Run these from this `original/` folder.

You need R 4.3 or newer and these packages: `dplyr`, `readr`, `stringr`, `fixest`, `ggplot2`, `patchwork`, `scales`, `sf`, `testthat`.

```bash
Rscript run_all.R             # uses the county files included here
Rscript tests/test_results.R  # checks the results against the paper
```

To rebuild from the original downloads, see [data/README.md](data/README.md).

## Files

| Step | File |
| :--- | :--- |
| PPP loans to county totals | `R/01_ppp_loans.R` |
| Health care jobs | `R/02_employment.R` |
| Census and rural controls | `R/03_controls.R` |
| COVID-19 cases and deaths | `R/04_covid.R` |
| Join into one panel | `R/05_panel.R` |
| The paper's six regressions | `R/06_models.R` |
| Corrected versions | `R/07_corrections.R` |
| Figures | `R/08_figures.R` |

The paper's figures were redrawn from the same data, so they look slightly different from the PDF. The pie chart (Figure 1) and the correlation matrix are only in the PDF.
