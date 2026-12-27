# 03_controls.R: 2019 Census (ACS 5-year) county traits and 2013 USDA rural codes.
# Pulling from the Census needs the tidycensus package and a free CENSUS_API_KEY.

pull_acs_2019 <- function() {
  if (!requireNamespace("tidycensus", quietly = TRUE)) stop("Install tidycensus to rebuild the controls.")
  vars <- c(total_pop = "B01003_001", median_income = "B19013_001", gini = "B19083_001",
            pov_all = "B17001_001", pov_below = "B17001_002",
            ed_all = "B15003_001", ed_ba = "B15003_022", ed_ma = "B15003_023",
            ed_prof = "B15003_024", ed_phd = "B15003_025")
  a <- tidycensus::get_acs("county", variables = vars, state = "GA", year = 2019,
                           survey = "acs5", output = "wide")
  transmute(a, fips = GEOID,
            total_pop_2019     = total_popE,
            median_income_2019 = median_incomeE,
            gini_2019          = giniE,
            poverty_rate_2019  = pov_belowE / pov_allE,
            bachelor_rate_2019 = (ed_baE + ed_maE + ed_profE + ed_phdE) / ed_allE)
}

build_controls <- function() {
  rucc <- read_csv(raw_files("rucc", "\\.csv$")[1], show_col_types = FALSE,
                   col_types = cols(FIPS = "c")) |>
    transmute(fips = str_pad(FIPS, 5, pad = "0"), rucc_2013 = as.integer(RUCC_2013))
  pull_acs_2019() |> left_join(rucc, by = "fips") |> arrange(fips) |>
    write_proc("controls_2019.csv")
}
