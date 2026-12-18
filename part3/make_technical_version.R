# Part 3: build the technical version of the Part 2 static report, which shows all code,
# and copy the Part 2 source files so all Part 3 submission files are in this folder.
# The Part 2 files are left unchanged: the static report is copied, its setup chunk is
# switched to echo = TRUE, and the copy is knitted from part2/Reports so that
# constants.R, functions.R and ../Data/ resolve exactly as they do in Part 2.
# Run from the repository root or the part3 folder: Rscript make_technical_version.R

report.name <- "Mobile Phones -- Static Report"
source.files <- c(paste0(report.name, ".Rmd"), "Mobile Phones -- Dynamic Reporting Engine.Rmd",
                  "constants.R", "functions.R")
hidden.code <- "knitr::opts_chunk$set(echo = FALSE"
shown.code <- "knitr::opts_chunk$set(echo = TRUE"

# Find the Part 2 reports folder and this folder, whichever one we are run from.
reports.dir <- c("part2/Reports", "../part2/Reports")
reports.dir <- normalizePath(reports.dir[dir.exists(reports.dir)][1], mustWork = FALSE)
if(is.na(reports.dir) || !dir.exists(reports.dir)) stop("Cannot find part2/Reports. Run this script from the repository root or from part3.")
part3.dir <- file.path(dirname(dirname(reports.dir)), "part3")

invisible(file.copy(file.path(reports.dir, source.files), part3.dir, overwrite = TRUE))

source.lines <- readLines(file.path(reports.dir, paste0(report.name, ".Rmd")))
if(!any(grepl(hidden.code, source.lines, fixed = TRUE))) stop("No echo = FALSE setup line in the static report.")

# Appendix that displays the supporting code files sourced by the report.
supporting.files <- c("constants.R", "functions.R")
appendix <- c("", "# Appendix: Supporting Code", "",
              unlist(lapply(supporting.files, function(f) {
                c(sprintf("### %s", f), "", sprintf("```{r, code = readLines('%s'), eval = FALSE, tidy = FALSE}", f), "```", "")
              })))

technical.file <- file.path(part3.dir, paste0(report.name, " -- Technical Version.Rmd"))
writeLines(c(sub(hidden.code, shown.code, source.lines, fixed = TRUE), appendix), technical.file)

tryCatch(
  rmarkdown::render(technical.file, output_file = paste0(report.name, " -- Technical Version.html"),
                    output_dir = part3.dir, knit_root_dir = reports.dir, quiet = TRUE),
  finally = file.remove(technical.file)
)
