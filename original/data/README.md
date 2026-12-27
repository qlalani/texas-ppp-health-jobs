# Data

All sources are public. `processed/` holds county totals only. The raw loan files include borrower names and addresses, so they are never stored here, and the code reads only the six columns it needs.

| Source | Put raw files in | Used for |
| :--- | :--- | :--- |
| [Small Business Administration PPP Loan Data](https://data.sba.gov/dataset/ppp-foia) (all CSV files, about 5 GB) | `raw/sba/` | Loan dollars |
| [Bureau of Labor Statistics QCEW](https://www.bls.gov/cew/downloadable-data-files.htm), NAICS 621, 622 and 623, 2018–2021 | `raw/qcew/` | Private health care jobs |
| [New York Times COVID-19 data](https://github.com/nytimes/covid-19-data), `us-counties-2020.csv` and `us-counties-2021.csv` | `raw/nyt/` | Cases and deaths |
| [USDA Rural-Urban Continuum Codes 2013](https://www.ers.usda.gov/data-products/rural-urban-continuum-codes/) | `raw/rucc/` | Rural flag |
| Census ACS 5-year, 2019 (through `tidycensus`, needs a free key) | none | Population, income, inequality |

Then run `Rscript run_all.R --raw`. Add `--census` to pull the Census controls again.

**Included files**

| File | One row per |
| :--- | :--- |
| `ppp_county_quarter.csv` | county and quarter with a loan |
| `employment_county_quarter.csv`, `employment_subsector_quarter.csv` | county and quarter; the second also splits by subsector |
| `controls_2019.csv` | county |
| `covid_county_quarter.csv` | county and quarter |
| `panel_2019_2020.csv` | county and quarter, all sources joined |

A blank job count means the Bureau of Labor Statistics hid the number or reported none. It does not mean zero jobs.

**What was checked:** the jobs, COVID and loan steps were rerun from raw files, and the panel matches the one used for the paper. The loan step was rerun from a saved Georgia health care extract, not the full national files. The Census pull was not rerun; its saved output from 2025 is used.
