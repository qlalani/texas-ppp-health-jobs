# 06_models.R: the six regressions in the paper, exactly as submitted in May 2025.
# County and quarter-of-year fixed effects, standard errors clustered by county.
# fixef.rm = "none" keeps one single-observation county, as fixest did in 2025.

fit_paper_models <- function(panel) {
  fit <- function(f) feols(f, data = panel, cluster = ~fips, notes = FALSE,
                           fixef.rm = "none")
  list(
    # Table 2: low and high funding groups compared with the middle group
    tercile_1 = fit(log_emp ~ high:post + low:post | fips + qtr),
    tercile_2 = fit(log_emp ~ high:post + low:post + log_pop_2019:post | fips + qtr),
    tercile_3 = fit(log_emp ~ high:post + low:post + log_pop_2019:post + median_income_2019:post +
                      gini_2019:post + covid_death_rate:post | fips + qtr),
    # Table 3: funding per worker as a continuous measure
    continuous_1 = fit(log_emp ~ log_ppp_intensity:post | fips + qtr),
    continuous_2 = fit(log_emp ~ log_ppp_intensity:post + log_pop_2019:post + gini_2019:post | fips + qtr),
    continuous_3 = fit(log_emp ~ log_ppp_intensity:post + log_pop_2019:post + median_income_2019:post +
                         gini_2019:post + covid_death_rate:post | fips + qtr)
  )
}

tidy_models <- function(models) {
  bind_rows(lapply(names(models), function(m) {
    ct <- coeftable(models[[m]])
    data.frame(model = m, term = rownames(ct), estimate = ct[, 1], std_error = ct[, 2],
               p_value = ct[, 4], n_obs = nobs(models[[m]]),
               n_counties = unname(models[[m]]$fixef_sizes["fips"]), row.names = NULL)
  }))
}
