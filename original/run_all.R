# Rebuild everything from the project folder:
#   Rscript run_all.R          uses the county files in data/processed (under a minute)
#   Rscript run_all.R --raw    also rebuilds jobs, loans and COVID from data/raw
#   Rscript run_all.R --raw --census    also pulls Census controls (needs an API key)

for (f in sort(list.files("R", "\\.R$", full.names = TRUE))) source(f)
args <- commandArgs(trailingOnly = TRUE)

if ("--raw" %in% args) { build_ppp(); build_employment(); build_covid() }
if ("--census" %in% args) build_controls()
build_panel()

panel  <- read_proc("panel_2019_2020.csv")
paper  <- tidy_models(fit_paper_models(panel))
fixed  <- tidy_models(fit_corrections(panel))
write_csv(paper, file.path(tab_dir, "paper_models.csv"))
write_csv(fixed, file.path(tab_dir, "corrected_models.csv"))
make_figures(panel)

print(filter(paper, grepl("low|high|log_ppp", term)), digits = 3)
print(filter(fixed, grepl("low|high", term)), digits = 3)
