# 01_ppp_loans.R: Small Business Administration loan files -> county x quarter totals.
# Only six columns are read, so borrower names and addresses never enter the project.

loan_columns <- c("loannumber", "dateapproved", "currentapprovalamount",
                  "naicscode", "projectstate", "projectcountyname")

# The national files are about 5 GB, so read in chunks and keep Georgia only.
read_georgia_loans <- function(files) {
  read_one <- function(file) {
    header <- names(read_csv(file, n_max = 0, show_col_types = FALSE))
    key    <- tolower(str_remove_all(header, "_"))
    wanted <- header[match(loan_columns, key)]
    if (anyNA(wanted)) stop("Missing loan columns in ", basename(file))
    keep_ga <- DataFrameCallback$new(function(chunk, pos) {
      names(chunk) <- loan_columns[match(names(chunk), wanted)]
      filter(chunk, projectstate == "GA")
    })
    read_csv_chunked(file, keep_ga, chunk_size = 100000, progress = FALSE,
                     col_types = do.call(cols_only, setNames(rep(list("c"), length(wanted)), wanted)),
                     locale = locale(encoding = "latin1"))
  }
  bind_rows(lapply(files, read_one))
}

county_key <- function(x) str_to_upper(str_trim(str_remove(x, regex(" County$", ignore_case = TRUE))))

summarize_loans <- function(loans, counties) {
  loans |>
    mutate(date   = as.Date(dateapproved, "%m/%d/%Y"),
           year   = as.integer(format(date, "%Y")),
           qtr    = (as.integer(format(date, "%m")) + 2L) %/% 3L,
           amount = as.numeric(currentapprovalamount),
           fips   = counties$fips[match(county_key(projectcountyname), county_key(counties$county_name))]) |>
    filter(!is.na(amount), !is.na(year), !is.na(fips),
           str_sub(naicscode, 1, 3) %in% health_naics) |>
    distinct(loannumber, .keep_all = TRUE) |>          # one source file was a duplicate copy
    group_by(fips, year, qtr) |>
    summarise(total_ppp_amount = sum(amount), total_loans = n(),
              median_loan_size = median(amount), .groups = "drop")
}

build_ppp <- function() {
  loans <- read_georgia_loans(raw_files("sba", "\\.csv$"))
  out   <- summarize_loans(loans, read_proc("ga_counties.csv"))
  write_proc(out, "ppp_county_quarter.csv")
}
