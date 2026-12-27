# Checks the rebuilt project against the submitted paper. Run after run_all.R:
#   Rscript tests/test_results.R
for (f in sort(list.files("R", "\\.R$", full.names = TRUE))) source(f)
library(testthat)

panel <- read_proc("panel_2019_2020.csv")
paper <- tidy_models(fit_paper_models(panel))
fixed <- tidy_models(fit_corrections(panel))
get <- function(d, m, pattern) d[d$model == m & grepl(pattern, d$term), ]

test_that("regressions match Tables 2 and 3 as printed", {
  printed <- read.csv(text = "model,term,estimate,std_error,p_value
tercile_1,high,-0.0053,0.0242,0.8261
tercile_1,low,-0.1028,0.0336,0.0027
tercile_2,high,-0.0304,0.0309,0.3273
tercile_2,low,-0.1300,0.0433,0.0032
tercile_2,log_pop,0.0027,0.0022,0.2087
tercile_3,high,-0.0093,0.0323,0.7749
tercile_3,low,-0.1226,0.0399,0.0026
tercile_3,log_pop,0.0286,0.0217,0.1908
tercile_3,gini,-0.5399,0.3907,0.1693
tercile_3,covid,0.0099,0.0153,0.5195
continuous_1,log_ppp,-0.0025,0.0019,0.1816
continuous_2,log_ppp,0.0356,0.0210,0.0923
continuous_2,log_pop,0.0078,0.0107,0.4699
continuous_2,gini,-0.9085,0.5102,0.0773
continuous_3,log_ppp,0.0371,0.0222,0.0967
continuous_3,log_pop,0.0145,0.0184,0.4337
continuous_3,gini,-1.0143,0.5974,0.0918
continuous_3,covid,0.0072,0.0162,0.6588")
  for (i in seq_len(nrow(printed))) {
    p <- printed[i, ]; r <- get(paper, p$model, p$term)
    expect_equal(nrow(r), 1)
    for (v in c("estimate", "std_error", "p_value"))
      expect_lt(abs(r[[v]] - p[[v]]), 0.000101, label = paste(p$model, p$term, v))
  }
  expect_true(all(paper$n_obs == 1045))
})

test_that("the rebuilt panel has one row per county and quarter", {
  expect_equal(anyDuplicated(panel[c("fips", "year", "qtr")]), 0)
  expect_equal(n_distinct(panel$fips), 159)
  expect_equal(nrow(panel), 159 * 8)
  expect_equal(n_distinct(panel$fips[!is.na(panel$ppp_intensity)]), 134)
})

test_that("the loan reader handles raw headers, duplicates, other states and other industries", {
  f <- tempfile(fileext = ".csv")
  writeLines(c("LoanNumber,DateApproved,BorrowerName,CurrentApprovalAmount,ProjectCountyName,ProjectState,NAICSCode",
               "1,04/10/2020,A,100,FULTON,GA,621111", "1,04/10/2020,A,100,FULTON,GA,621111",
               "2,05/10/2020,B,300,Ben Hill County,GA,623110", "3,05/10/2020,C,999,FULTON,GA,722511",
               "4,05/10/2020,D,999,DALLAS,TX,621111", "5,05/10/2020,E,50,FULTON,GA,622110"), f)
  loans <- read_georgia_loans(f)
  expect_false("borrowername" %in% names(loans))
  s <- summarize_loans(loans, read_proc("ga_counties.csv"))
  expect_equal(s$total_ppp_amount[s$fips == "13121"], 150)
  expect_equal(s$total_ppp_amount[s$fips == "13017"], 300)
  expect_true(all(s$year == 2020 & s$qtr == 2))
})

test_that("corrections use only counties whose visible subsectors never change", {
  sub <- read_proc("employment_subsector_quarter.csv") |>
    filter(year %in% 2019:2020, fips %in% stable_counties()) |>
    mutate(seen = !is.na(emp)) |> group_by(fips, naics3) |>
    summarise(k = sum(seen), .groups = "drop")
  expect_true(all(sub$k %in% c(0, 8)))
  # independent check of the corrected estimate with plain least squares
  d <- filter(panel, !is.na(log_emp), !is.na(tercile))
  b <- coef(lm(log_emp ~ I(high * post) + I(low * post) + fips + factor(year * 10 + qtr), d))
  expect_equal(unname(b["I(low * post)"]), get(fixed, "year_quarter_fe", "low")$estimate, tolerance = 1e-6)
})

test_that("no borrower-level fields are stored", {
  for (f in list.files(proc_dir, "\\.csv$", full.names = TRUE))
    expect_false(any(grepl("borrower|address|lender|loan_?number", names(read.csv(f, nrows = 1)), ignore.case = TRUE)), label = f)
})
