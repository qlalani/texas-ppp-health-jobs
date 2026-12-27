# 00_setup.R: packages, folders and small helpers used by every step.

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(stringr)
  library(fixest)
})

raw_dir  <- Sys.getenv("GA_PPP_RAW_DIR", "data/raw")
proc_dir <- "data/processed"
tab_dir  <- "outputs/tables"
fig_dir  <- "outputs/figures"
for (d in c(proc_dir, tab_dir, fig_dir)) dir.create(d, recursive = TRUE, showWarnings = FALSE)

health_naics <- c("621", "622", "623")   # clinics, hospitals, nursing/residential care
not_counties <- c("13000", "13999")      # statewide and "unknown county" codes

read_proc  <- function(file) read_csv(file.path(proc_dir, file), show_col_types = FALSE,
                                      col_types = cols(fips = col_character()))
write_proc <- function(x, file) write_csv(x, file.path(proc_dir, file), na = "")

raw_files <- function(folder, pattern) {
  f <- sort(list.files(file.path(raw_dir, folder), pattern = pattern, full.names = TRUE))
  if (!length(f)) stop("No raw files in ", file.path(raw_dir, folder), ". See data/README.md.")
  f
}

# Sum and mean that return NA, not zero, when every value is missing.
sum_or_na  <- function(x) if (all(is.na(x))) NA_real_ else sum(x, na.rm = TRUE)
mean_or_na <- function(x) if (all(is.na(x))) NA_real_ else mean(x, na.rm = TRUE)
