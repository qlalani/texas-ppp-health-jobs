# 03_figures.R: the three figures in the paper.

library(ggplot2)
INK <- "#1f1f1d"; MUTED <- "#6b6a65"; GRID <- "#e6e5e0"
BLUE <- "#2a78d6"; ORANGE <- "#eb6834"; EMPTY <- "#ecebe6"
SEQ <- c("#cde2fb", "#86b6ef", "#3987e5", "#1c5cab", "#0d366b")   # light to dark

theme_did <- function() {
  theme_minimal(base_size = 10) +
    theme(text = element_text(color = INK), axis.text = element_text(color = MUTED),
          panel.grid.minor = element_blank(), panel.grid.major = element_line(color = GRID, linewidth = 0.3),
          strip.text = element_text(face = "bold", hjust = 0), plot.title = element_text(face = "bold", size = 10.5),
          plot.background = element_rect(fill = "white", color = NA), legend.position = "bottom")
}

save_figure <- function(plot, name, w, h) {
  ggsave(file.path("outputs/figures", paste0(name, ".png")), plot, width = w, height = h, dpi = 220, bg = "white")
}

fig_maps <- function(d) {
  geo <- sf::st_read(d$geo_path, quiet = TRUE)
  geo$fips <- sprintf("%05d", as.integer(geo$fips))
  m <- merge(geo, d$county[, c("fips", "emp_2019_avg", "ppp_intensity", "in_analytic_sample", "is_dfw")], by = "fips")
  m$emp_2019_avg[!m$in_analytic_sample] <- NA
  m$jobs <- cut(m$emp_2019_avg, c(0, 100, 500, 2000, 10000, Inf), right = FALSE,
                labels = c("<100", "100-499", "500-1,999", "2,000-9,999", "10,000+"))
  m$dose <- cut(m$ppp_intensity, c(0, 2500, 5000, 10000, 25000, Inf), right = FALSE,
                labels = c("<$2.5k", "$2.5-5k", "$5-10k", "$10-25k", "$25k+"))
  m <- sf::st_transform(m, 3083)                        # Texas equal-area projection
  dfw <- sf::st_union(m[m$is_dfw, ])
  one <- function(v, title) {
    ggplot(m) + geom_sf(fill = EMPTY, color = "white", linewidth = 0.15) +
      geom_sf(data = m[!is.na(m[[v]]), ], aes(fill = .data[[v]]), color = "white", linewidth = 0.15) +
      geom_sf(data = dfw, fill = NA, color = INK, linewidth = 0.6) +
      scale_fill_manual(values = SEQ, name = NULL, drop = FALSE) +
      labs(title = title) + theme_void(base_size = 10) +
      theme(plot.title = element_text(face = "bold", hjust = 0.5, size = 10.5, color = INK),
            legend.position = "bottom", legend.key.size = unit(0.32, "cm"), legend.text = element_text(size = 7.5, color = MUTED))
  }
  save_figure(patchwork::wrap_plots(one("jobs", "Health care workers, 2019"),
                                    one("dose", "PPP dollars per worker, 2020")), "fig1_maps", 7.4, 4.1)
}

fig_dfw <- function(d) {
  x <- d$county[as.logical(d$county$is_dfw), ]
  med <- median(d$county$ppp_intensity[as.logical(d$county$in_analytic_sample)])
  x$name <- reorder(x$county_name, x$ppp_intensity)
  p <- ggplot(x, aes(ppp_intensity, name)) +
    geom_col(fill = BLUE, width = 0.62) +
        geom_text(aes(x = 120, label = scales::dollar(ppp_intensity, accuracy = 1)), hjust = 0, size = 2.9, color = "white", fontface = "bold") +
    annotate("segment", x = med, xend = med, y = 0.5, yend = 12, color = INK, linewidth = 0.5, linetype = "dashed") +
    annotate("text", x = med + 90, y = 11.8, hjust = 0, label = paste("Texas median", scales::dollar(med, accuracy = 1)), size = 2.9, color = INK) +
    scale_x_continuous(labels = scales::dollar, expand = expansion(c(0, 0.04))) +
    scale_y_discrete(expand = expansion(add = c(0.6, 1.2))) +
    labs(x = "PPP dollars per 2019 health care worker", y = NULL) + theme_did() +
    theme(panel.grid.major.y = element_blank())
  save_figure(p, "fig2_dfw", 6.4, 3.7)
}

fig_event <- function(event, n_all, n_stable) {
  event$sample <- factor(event$sample, c("All", "Stable"),
                         c(paste0("All ", n_all, " counties"), paste0(n_stable, " stable counties")))
  event$group <- factor(event$group, c("Low", "High"), c("Low vs. middle funding", "High vs. middle funding"))
  p <- ggplot(event, aes(event_qtr, estimate, color = group)) +
    annotate("rect", xmin = 1.5, xmax = 12.5, ymin = -Inf, ymax = Inf, fill = "#f4f3ee") +
    geom_hline(yintercept = 0, color = MUTED, linewidth = 0.4) +
    geom_linerange(aes(ymin = lo, ymax = hi), linewidth = 0.55, alpha = 0.55) +
    geom_point(size = 1.7) + facet_grid(sample ~ group) +
    scale_color_manual(values = c(BLUE, ORANGE), guide = "none") +
    scale_x_continuous(breaks = seq(-11, 9, 4), labels = 2017:2022) +
    scale_y_continuous(labels = scales::label_number(accuracy = 0.1, style_positive = "plus")) +
    labs(x = "First quarter of each year marked. Shading: after PPP began (2020 Q2 onward)",
         y = "Difference in log employment, relative to 2019 Q4") +
    theme_did() + theme(panel.spacing = unit(0.9, "lines"))
  save_figure(p, "fig3_event_study", 7.2, 5.0)
}
