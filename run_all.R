# run_all.R: rebuild every table, figure and the paper.  Run from this folder:
#   Rscript run_all.R
for (f in list.files("R", full.names = TRUE)) source(f)
d <- load_data()
results <- estimate_all(d)
info <- describe(d)
for (n in names(results)) write.csv(results[[n]], file.path("outputs/tables", paste0(n, ".csv")), row.names = FALSE)
write.csv(info$desc, "outputs/tables/descriptives.csv", row.names = FALSE)
write.csv(info$groups, "outputs/tables/funding_groups.csv", row.names = FALSE)
fig_maps(d); fig_dfw(d); fig_event(results$event, info$counts$counties, info$counts$stable)
saveRDS(list(results = results, info = info, dfw = d$dfw, exclude = d$exclude,
             sba = d$manifest$sba_audit[c("total_national_rows", "state_hc_loans_2020", "state_hc_dollars_2020")],
             contract = d$manifest$schema_version), "outputs/results.rds")
writeLines(capture.output(sessionInfo()), "outputs/session_info.txt")
rmarkdown::render("paper/paper.Rmd", output_file = "texas_ppp_did_paper.pdf", quiet = TRUE)
unlink("paper/texas_ppp_did_paper.log")
message("Done. Paper: paper/texas_ppp_did_paper.pdf")
