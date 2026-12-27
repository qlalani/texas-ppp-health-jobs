# 04_covid.R: New York Times daily running totals -> new cases and deaths per quarter.

build_covid <- function() {
  raw_files("nyt", "us-counties.*\\.csv$") |>
    lapply(read_csv, show_col_types = FALSE, progress = FALSE, col_types = cols(fips = "c")) |>
    bind_rows() |>
    filter(state == "Georgia", !is.na(fips)) |>
    mutate(year = as.integer(format(date, "%Y")),
           qtr  = (as.integer(format(date, "%m")) + 2L) %/% 3L) |>
    group_by(fips, year, qtr) |>
    summarise(cases = max(cases), deaths = max(deaths), .groups = "drop") |>
    arrange(fips, year, qtr) |>
    group_by(fips) |>
    mutate(new_cases  = cases  - lag(cases,  default = 0),
           new_deaths = deaths - lag(deaths, default = 0)) |>
    ungroup() |>
    select(fips, year, qtr, new_cases, new_deaths) |>
    write_proc("covid_county_quarter.csv")
}
