# 05_panel.R: join the five county files into the 2019-2020 panel used in the paper.

build_panel <- function() {
  # Every county gets all eight quarters, so hidden job counts show up as blanks.
  counties <- read_proc("ga_counties.csv")
  grid <- expand.grid(qtr = 1:4, year = 2019:2020, fips = counties$fips, stringsAsFactors = FALSE)

  panel <- grid |>
    left_join(read_proc("employment_county_quarter.csv"), by = c("fips", "year", "qtr")) |>
    left_join(read_proc("ppp_county_quarter.csv"),   by = c("fips", "year", "qtr")) |>
    left_join(read_proc("controls_2019.csv"),        by = "fips") |>
    left_join(read_proc("covid_county_quarter.csv"), by = c("fips", "year", "qtr")) |>
    left_join(counties,                              by = "fips") |>
    arrange(fips, year, qtr)

  # Dose: 2020 loan dollars per private health care worker in 2019.
  county <- panel |>
    group_by(fips) |>
    summarise(emp_2019_avg   = mean_or_na(qtrly_emp[year == 2019]),
              total_ppp_2020 = sum(total_ppp_amount[year == 2020], na.rm = TRUE)) |>
    mutate(ppp_intensity = if_else(emp_2019_avg > 0 & total_ppp_2020 > 0,
                                   total_ppp_2020 / emp_2019_avg, NA_real_),
           tercile = c("low", "mid", "high")[ntile(ppp_intensity, 3)])

  panel |>
    left_join(county, by = "fips") |>
    mutate(
      post              = as.integer(year == 2020 & qtr >= 2),
      low               = as.integer(tercile == "low"),
      high              = as.integer(tercile == "high"),
      log_emp           = log(qtrly_emp),
      log_ppp_intensity = log(ppp_intensity),
      log_pop_2019      = log(total_pop_2019),
      # New deaths per 1,000 residents. Missing counts are zero, as in the paper.
      covid_death_rate  = if_else(coalesce(new_deaths, 0) > 0, new_deaths / total_pop_2019 * 1000, 0),
      covid_case_rate   = if_else(coalesce(new_cases, 0)  > 0, new_cases  / total_pop_2019 * 1000, 0),
      rural             = as.integer(rucc_2013 >= 4)) |>
    write_proc("panel_2019_2020.csv")
}
