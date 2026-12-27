# 01_load.R: read the tables published by the companion Python pipeline.
# Set PPP_DATA_DIR to point somewhere other than the sibling folder.

data_dir <- function() {
  d <- Sys.getenv("PPP_DATA_DIR", "../texas-health-jobs-pipeline/data/published")
  if (!file.exists(file.path(d, "manifest.json"))) {
    stop("Pipeline data not found at ", d, ". Set PPP_DATA_DIR.")
  }
  d
}

read_table <- function(name) {
  as.data.frame(nanoparquet::read_parquet(file.path(data_dir(), "tables", paste0(name, ".parquet"))))
}

prepare_panel <- function(p) {
  p$tercile   <- factor(p$ppp_tercile, levels = c("Mid", "Low", "High"))
  p$low       <- as.integer(p$tercile == "Low")
  p$high      <- as.integer(p$tercile == "High")
  p$event_qtr <- as.integer(p$event_qtr_19q4)          # 0 = 2019Q4
  p$post      <- as.integer(p$event_qtr >= 2)          # 2020Q2 onward
  # Stable: the same health subsectors are visible in all 24 quarters. The
  # pipeline flag counts hidden subsectors; the 24-quarter rule removes one more
  # county (Crane) whose data has gaps even though the count never changes.
  n_qtr    <- table(p$fips)[p$fips]
  p$stable <- !as.logical(p$flipper_full_panel) & as.integer(n_qtr) == 24L
  p$stable_1920  <- as.logical(p$balanced_no_flip_19_20)
  p$public_hosp  <- as.logical(p$has_any_ha_flag)
  p$public_loan  <- p$ha_dollars_2020 > 0              # a public hospital got a 2020 loan
  p$dfw          <- as.logical(p$is_dfw)
  p
}

load_data <- function() {
  list(
    panel    = prepare_panel(read_table("panel_event_24q")),
    county   = read_table("county_table"),
    dfw      = read_table("dfw_vs_tx_summary"),
    exclude  = read_table("exclusion_summary"),
    geo_path = file.path(data_dir(), "geo", "tx_counties_2020_20m.geojson"),
    manifest = jsonlite::fromJSON(file.path(data_dir(), "manifest.json"))
  )
}
