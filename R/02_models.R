# 02_models.R: difference-in-differences, event study and robustness checks.
# Every model has county and calendar-quarter fixed effects, with standard
# errors clustered by county.

library(fixest)
setFixest_notes(FALSE)
setFixest_nthreads(2)

CONTROLS <- "post:log_total_pop_2019 + post:gini_2019 + post:median_income_10k_2019"

fit_did <- function(data, rhs = "post:low + post:high", extra = CONTROLS) {
  f <- paste("log_qtrly_emp ~", rhs, if (nzchar(extra)) paste("+", extra), "| fips + time_id")
  feols(as.formula(f), data = data, cluster = ~fips)
}

# One row per PPP coefficient, with fixest's own (t-based) 95% interval.
tidy_did <- function(m, label, pattern = "low|high|log_ppp|ppp_elig") {
  ct <- coeftable(m); ci <- confint(m)
  k <- grep(pattern, rownames(ct))
  data.frame(model = label, term = rownames(ct)[k], estimate = ct[k, 1], se = ct[k, 2],
             p = ct[k, 4], lo = ci[k, 1], hi = ci[k, 2],
             n = nobs(m), counties = as.integer(fixef_sizes(m)["fips"]), row.names = NULL)
}
fixef_sizes <- function(m) m$fixef_sizes

fit_event <- function(data) {
  feols(log_qtrly_emp ~ i(event_qtr, low, ref = 0) + i(event_qtr, high, ref = 0) +
          i(event_qtr, log_total_pop_2019, ref = 0) + i(event_qtr, gini_2019, ref = 0) +
          i(event_qtr, median_income_10k_2019, ref = 0) | fips + time_id,
        data = data, cluster = ~fips)
}

tidy_event <- function(m, sample) {
  ct <- coeftable(m); ci <- confint(m)
  k <- grep("^event_qtr::-?[0-9]+:(low|high)$", rownames(ct))
  nm <- rownames(ct)[k]
  out <- data.frame(sample = sample,
                    group = ifelse(grepl(":low$", nm), "Low", "High"),
                    event_qtr = as.integer(sub("^event_qtr::(-?[0-9]+):.*$", "\\1", nm)),
                    estimate = ct[k, 1], se = ct[k, 2], p = ct[k, 4],
                    lo = ci[k, 1], hi = ci[k, 2], row.names = NULL)
  ref <- data.frame(sample = sample, group = c("Low", "High"), event_qtr = 0L,
                    estimate = 0, se = NA, p = NA, lo = 0, hi = 0)
  out <- rbind(out, ref)
  out[order(out$group, out$event_qtr), ]
}

joint_test <- function(m, sample, group, when = c("pre", "post")) {
  when <- match.arg(when)
  nm <- names(coef(m))
  g <- if (group == "Both") "(low|high)" else tolower(group)
  nm <- nm[grepl(paste0("^event_qtr::-?[0-9]+:", g, "$"), nm)]
  q <- as.integer(sub("^event_qtr::(-?[0-9]+):.*$", "\\1", nm))
  nm <- nm[if (when == "pre") q < 0 else q >= 2]
  w <- wald(m, keep = paste0("^", nm, "$"), print = FALSE)
  data.frame(sample = sample, group = group, period = when, f = w$stat, p = w$p, k = length(nm))
}

estimate_all <- function(d) {
  p <- d$panel
  y1920 <- p[p$year %in% 2019:2020, ]
  stable <- p[p$stable, ]; s1920 <- y1920[y1920$stable, ]

  main <- rbind(
    tidy_did(fit_did(y1920, extra = ""), "(1) All, no controls"),
    tidy_did(fit_did(y1920),             "(2) All, controls"),
    tidy_did(fit_did(s1920, extra = ""), "(3) Stable, no controls"),
    tidy_did(fit_did(s1920),             "(4) Stable, controls"))

  # Placebo: pretend PPP began in 2019Q2, using pre-COVID data only.
  plac <- p[p$year <= 2019, ]; plac$post <- as.integer(plac$event_qtr >= -2)
  y1920$prf_post <- y1920$asinh_prf_per_worker * y1920$post
  s1920$prf_post <- s1920$asinh_prf_per_worker * s1920$post
  both <- function(label, f) rbind(
    cbind(check = label, tidy_did(f(FALSE), "All")),
    cbind(check = label, tidy_did(f(TRUE), "Stable")))
  pick <- function(s) if (s) s1920 else y1920
  robust <- rbind(
    both("Main model", function(s) fit_did(pick(s))),
    both("Add federal hospital aid", function(s) fit_did(pick(s), extra = paste(CONTROLS, "+ prf_post"))),
    both("Add COVID-19 death rate", function(s) fit_did(pick(s), extra = paste(CONTROLS, "+ post:covid_death_rate"))),
    both("Drop public hospital counties", function(s) { x <- pick(s); fit_did(x[!x$public_hosp, ]) }),
    both("Drop the DFW counties", function(s) { x <- pick(s); fit_did(x[!x$dfw, ]) }),
    both("Placebo: 2019 Q2 start", function(s) fit_did(if (s) plac[plac$stable, ] else plac)),
    both("Continuous: log PPP per worker", function(s) fit_did(pick(s), "post:log_ppp_intensity")),
    both("Continuous: 10 weeks of eligible payroll", function(s) fit_did(pick(s), "post:ppp_elig_10wks")))

  ev_all <- fit_event(p); ev_st <- fit_event(stable)
  event <- rbind(tidy_event(ev_all, "All"), tidy_event(ev_st, "Stable"))
  tests <- do.call(rbind, lapply(c("pre", "post"), function(w) do.call(rbind, lapply(
    c("Both", "Low", "High"), function(g) rbind(joint_test(ev_all, "All", g, w), joint_test(ev_st, "Stable", g, w))))))

  list(main = main, robust = robust, event = event, tests = tests)
}

# Sample counts and descriptive numbers quoted in the paper.
describe <- function(d) {
  p <- d$panel; u <- p[!duplicated(p$fips), ]
  row <- function(x, lab) data.frame(variable = lab, mean = mean(x), median = median(x), sd = sd(x), min = min(x), max = max(x))
  groups <- do.call(rbind, lapply(c("Low", "Mid", "High"), function(g) {
    x <- u[u$tercile == g, ]
    data.frame(group = g, counties = nrow(x), stable = sum(x$stable), min = min(x$ppp_intensity),
               median = median(x$ppp_intensity), max = max(x$ppp_intensity),
               emp_median = median(x$emp_2019_avg), rural_share = mean(x$rural_flag), public_hosp = sum(x$public_hosp),
               public_loan = sum(x$public_loan), public_loan_share = sum(x$ha_dollars_2020) / sum(x$ppp_total_2020))
  }))
  desc <- rbind(row(u$emp_2019_avg, "Health care workers, 2019 average"),
                row(u$ppp_intensity, "PPP dollars per worker, 2020"),
                row(u$total_pop_2019, "Population"),
                row(u$median_income_10k_2019 * 10000, "Median household income ($)"),
                row(u$gini_2019, "Gini index"))
  nq <- table(p$fips)
  list(desc = desc, groups = groups, counts = list(
    counties = nrow(u), stable = sum(u$stable), stable_1920 = sum(u$stable_1920),
    complete = sum(nq == 24), rows = nrow(p), public_hosp = sum(u$public_hosp),
    corr = cor(u$log_emp_2019_avg, u$log_ppp_intensity),
    corr_stable = cor(u$log_emp_2019_avg[u$stable], u$log_ppp_intensity[u$stable]),
    always_visible = sum(tapply(!as.logical(p$any_subsector_suppressed), p$fips, all)),
    always_visible_stable = sum(tapply(!as.logical(p$any_subsector_suppressed), p$fips, all)[u$fips[u$stable]])))
}
