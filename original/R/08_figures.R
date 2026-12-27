# 08_figures.R: the paper's figures, redrawn from the panel.

suppressPackageStartupMessages({ library(ggplot2); library(patchwork); library(sf) })

make_figures <- function(panel) {
  county <- panel |> distinct(fips, county_name, emp_2019_avg, total_ppp_2020, ppp_intensity, tercile)
  save   <- function(p, name, w, h) ggsave(file.path(fig_dir, name), p, width = w, height = h, dpi = 200, bg = "white")
  z      <- function(x) as.numeric(scale(log(ifelse(x > 0, x, NA))))
  theme_set(theme_minimal(base_size = 11))

  shapes <- readRDS(file.path(proc_dir, "ga_county_shapes.rds")) |> select(fips) |>
    left_join(mutate(county, jobs = z(emp_2019_avg), dose = z(ppp_intensity)), by = "fips")
  map <- function(v, title) ggplot(shapes) + geom_sf(aes(fill = .data[[v]]), color = "white", linewidth = .1) +
    labs(title = title) + theme_void()
  maps <- (map("jobs", "Health care jobs, 2019") | map("dose", "PPP dollars per worker, 2020")) +
    plot_layout(guides = "collect") &
    scale_fill_viridis_c(option = "plasma", na.value = "grey85", limits = range(c(shapes$jobs, shapes$dose), na.rm = TRUE),
                         name = "Standard deviations from the average county (log scale)") &
    theme(legend.position = "bottom", legend.key.width = unit(1.4, "cm"), legend.title.position = "top")
  save(maps, "fig2_maps.png", 9, 6)

  top10 <- function(v, title, lab) county |> slice_max(.data[[v]], n = 10) |>
    ggplot(aes(.data[[v]], reorder(county_name, .data[[v]]))) + geom_col(fill = "#2F6690") +
    scale_x_continuous(labels = lab, n.breaks = 4) + labs(title = title, x = NULL, y = NULL)
  comma <- scales::label_comma(); money <- scales::label_dollar(scale_cut = scales::cut_short_scale())
  save(top10("emp_2019_avg", "Health care jobs, 2019", comma) |
         top10("total_ppp_2020", "PPP dollars, 2020", money) |
         top10("ppp_intensity", "PPP dollars per worker", money), "fig3_top_counties.png", 13, 4.5)

  dist <- ggplot(filter(panel, year == 2020, !is.na(log_emp)), aes(log_emp)) +
    geom_histogram(bins = 40, fill = "#2F6690", color = "white") + labs(x = "Log employment, 2020", y = "County-quarters")
  box <- ggplot(filter(county, !is.na(tercile)), aes(factor(tercile, c("low", "mid", "high")), log(ppp_intensity))) +
    geom_boxplot(fill = "#D9E3EA") + labs(x = "Funding group", y = "Log PPP dollars per worker")
  save(dist | box, "fig4_distributions.png", 10, 4)

  fit <- ggplot(filter(county, !is.na(ppp_intensity)), aes(log(emp_2019_avg), log(ppp_intensity))) +
    geom_point(color = "#2F6690") + geom_smooth(method = "lm", formula = y ~ x, color = "#9A3B26") +
    labs(x = "Log health care jobs, 2019", y = "Log PPP dollars per worker, 2020")
  save(fit, "fig5_alignment.png", 6.5, 5)
}
