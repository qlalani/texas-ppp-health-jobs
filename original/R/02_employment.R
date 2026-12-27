# 02_employment.R: Bureau of Labor Statistics QCEW files -> private health care jobs.
# A quarter's employment is the average of its non-zero months. Quarters with no
# positive month stay missing. BLS hides small cells by reporting them as zero.

build_employment <- function() {
  qcew <- raw_files("qcew", "\\.csv$") |>
    lapply(read_csv, show_col_types = FALSE, progress = FALSE,
           col_types = cols(area_fips = "c", industry_code = "c", .default = "?")) |>
    lapply(select, area_fips, industry_code, year, qtr, own_title, month1_emplvl:month3_emplvl) |>
    bind_rows() |>
    filter(str_starts(area_fips, "13"), !area_fips %in% not_counties, own_title == "Private")

  months <- as.matrix(select(qcew, month1_emplvl:month3_emplvl))
  months[months == 0] <- NA
  qcew$emp <- ifelse(rowSums(!is.na(months)) > 0, rowMeans(months, na.rm = TRUE), NA_real_)

  subsector <- qcew |>
    transmute(fips = area_fips, year = as.integer(year), qtr = as.integer(qtr),
              naics3 = str_sub(industry_code, 1, 3), emp) |>
    group_by(fips, year, qtr, naics3) |>
    summarise(emp = sum_or_na(emp), .groups = "drop")
  write_proc(subsector, "employment_subsector_quarter.csv")

  county <- subsector |>
    group_by(fips, year, qtr) |>
    summarise(qtrly_emp = sum_or_na(emp), .groups = "drop")
  write_proc(county, "employment_county_quarter.csv")
}
