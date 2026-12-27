# Run from the project folder:  Rscript tests/test_results.R
library(testthat)
source("R/01_load.R"); source("R/02_models.R")
d <- load_data(); x <- readRDS("outputs/results.rds"); p <- d$panel
near <- function(a, b, tol = 1e-6) expect_equal(a, b, tolerance = tol)

test_that("panel has one row per county and quarter", {
  expect_equal(anyDuplicated(p[c("fips", "time_id")]), 0L)
  expect_equal(length(unique(p$fips)), 205L); expect_equal(length(unique(p$time_id)), 24L)
})
test_that("stable counties show the same subsectors in all 24 quarters", {
  t <- read_table("panel_tiers_qtr")
  t <- t[t$sector_code %in% c("621", "622", "623") & t$fips %in% p$fips, ]
  key <- tapply(ifelse(t$is_suppressed, t$sector_code, ""), paste(t$fips, t$time_id), function(s) paste(sort(s), collapse = ""))
  masks <- tapply(key, substr(names(key), 1, 5), function(k) length(unique(k)))
  same <- names(masks)[masks == 1]
  full <- names(which(table(p$fips) == 24))
  expect_setequal(unique(p$fips[p$stable]), intersect(same, full))
})
test_that("post period starts in 2020Q2 and the middle group is the reference", {
  expect_equal(sort(unique(p$time_id[p$post == 1]))[1], "2020Q2")
  expect_equal(levels(p$tercile)[1], "Mid")
})
test_that("saved results match a fresh run, and the hand-built within estimator", {
  near(estimate_all(d)$main$estimate, x$results$main$estimate)
  y <- p[p$year %in% 2019:2020, ]
  m <- lm(log_qtrly_emp ~ I(post * low) + I(post * high) + factor(fips) + time_id, y)
  near(unname(coef(m)[2:3]), x$results$main$estimate[1:2])
})
test_that("full-sample results match the earlier project's published tables", {
  old <- "../tx-dfw-ppp-analysis/outputs/tables"
  skip_if_not(dir.exists(old))
  b <- read.csv(file.path(old, "robustness_summary.csv"))
  near(b$estimate[b$model == "Headline TWFE (Pre-Pandemic Controls)"], x$results$main$estimate[3:4])
  e <- read.csv(file.path(old, "event_study_24q.csv")); e$group <- sub(" vs.*", "", e$group)
  n <- x$results$event[x$results$event$sample == "All", ]
  m <- merge(e, n, by = c("group", "event_qtr")); expect_equal(nrow(m), 48L); near(m$estimate.x, m$estimate.y)
})
test_that("outputs exist and hold no personal information", {
  expect_true(all(file.exists(file.path("outputs/figures", c("fig1_maps.png", "fig2_dfw.png", "fig3_event_study.png")), "paper/texas_ppp_did_paper.pdf")))
  expect_false(any(grepl("borrower_?name|provider_?name|address|loan_?number|lender", names(p), ignore.case = TRUE)))
})
