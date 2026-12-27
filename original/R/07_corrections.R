# 07_corrections.R: what changes when the paper's two main problems are fixed.
#  1. The paper used quarter-of-year effects (Q1..Q4), which do not absorb the 2020
#     shock. Year-quarter effects do.
#  2. BLS hides a subsector in some quarters and shows it in others, so a county's
#     total can jump without any real change. "Stable" counties show the same
#     subsectors in all eight quarters.

stable_counties <- function() {
  read_proc("employment_subsector_quarter.csv") |>
    filter(year %in% 2019:2020, !is.na(emp)) |>
    group_by(fips, year, qtr) |>
    summarise(visible = paste(sort(naics3), collapse = "+"), .groups = "drop") |>
    group_by(fips) |>
    filter(n() == 8, n_distinct(visible) == 1) |>
    pull(fips) |> unique()
}

fit_corrections <- function(panel) {
  panel$yq <- panel$year * 10 + panel$qtr
  stable   <- filter(panel, fips %in% stable_counties())
  fit <- function(f, d) feols(f, data = d, cluster = ~fips, notes = FALSE,
                           fixef.rm = "none")
  base <- log_emp ~ high:post + low:post | fips + yq
  # Controls are pre-2020 traits only. COVID deaths happen after the loans.
  ctrl <- log_emp ~ high:post + low:post + log_pop_2019:post + median_income_2019:post + gini_2019:post | fips + yq
  list(as_submitted      = fit(log_emp ~ high:post + low:post | fips + qtr, panel),
       year_quarter_fe   = fit(base, panel),
       plus_controls     = fit(ctrl, panel),
       stable            = fit(base, stable),
       stable_controls   = fit(ctrl, stable))
}
