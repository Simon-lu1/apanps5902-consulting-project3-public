# APANPS5902 Consulting Project 3: AB2YZ mobile phone survey

Client: Janice Goldfarb, Senior Director of Market Intelligence, AB2YZ (fictional telecom company).
Goal: understand customer perceptions of AB2YZ's phones and the competition through a marketing survey,
and deliver a static report plus a dynamic reporting application. Analysis must be done in **R**.

Team: Fan Yang, Qingchuan Lu

## Layout
- `data/mobile phone survey data.csv` (not included; see [`data/README.md`](data/README.md)): one row per respondent x product (10,000 respondents x 20 products = 200,000 rows). Demographics (`Age, Gender, Income, Region, Persona`) repeat across a respondent's rows. Brand perceptions `BP_*` are 0-10 scores. Funnel outcomes: `Awareness`, `Consideration`, `Consumption`, `Satisfaction` (0-1 scale), `Advocacy`.
- `part1/part1_calculations.R`: Part 1 quiz calculations (Q1-Q13).
- `part2/`: Part 2, in the folder structure the assignment requires (the Rmd files read `../Data/mobile phone survey data.csv`).
  - `Data/`: put a copy of the survey data here too (not included).
  - `Reports/constants.R`, `Reports/functions.R`: shared constants and one function per question, used by both reports.
  - `Reports/Mobile Phones -- Static Report.Rmd` / `.html`: static report (Q1-Q5 with charts, tables, and short takeaways for managers).
  - `Reports/Mobile Phones -- Dynamic Reporting Engine.Rmd`: flexdashboard + Shiny app (Introduction and Q1-Q5 pages).
- `part3/`: Part 3 code review. `make_technical_version.R` copies the 4 Part 2 source files here and knits `Mobile Phones -- Static Report -- Technical Version.html` (the static report with all code shown, plus an appendix with `constants.R` and `functions.R`), without changing the Part 2 files.
- `part4/Part_4.pdf`: Part 4 client presentation (6 slides): findings, recommendations and the Phase 2 proposal.
- `part5/Training-Materials.Rmd` / `.html` / `.md`: Part 5 training material for new team members. GitHub displays the `.md` copy directly.

## Part 2 submission files
The 5 files in `part2/Reports/`: the static report `.Rmd` and `.html`, the dynamic reporting engine `.Rmd`, `constants.R`, and `functions.R`.

## Part 3 submission files
The 5 files in `part3/`: the static report `.Rmd`, the static report technical version `.html`, the dynamic reporting engine `.Rmd`, `constants.R`, and `functions.R`.

## How to run
1. Install the R packages once:
   `install.packages(c("data.table", "ggplot2", "rmarkdown", "knitr", "formatR", "flexdashboard", "shiny", "Hmisc", "DT"))`
2. Put `mobile phone survey data.csv` in both `data/` and `part2/Data/`.
3. Part 1: `Rscript part1/part1_calculations.R` (from the repository root or from `part1/`). The script finds the CSV in the same folder, in `data/`, or in `../data/`.
4. Part 2: open the `.Rmd` files in `part2/Reports/` in RStudio. Click **Knit** for the static report and **Run Document** for the dynamic reporting engine. Both must be run from `part2/Reports/` so that `../Data/` resolves.
5. Part 3: `Rscript part3/make_technical_version.R` (from the repository root or from `part3/`). Re-run it after any change to the Part 2 files.
6. Part 5: open `part5/Training-Materials.Rmd` in RStudio and click **Knit**.

## Part 1 answers

| Q | Answer | Q | Answer |
|---|---|---|---|
| 1 | 27.8 | 8 | Next Text |
| 2 | 52.0 | 9 | 7.1 |
| 3 | 15.7 | 10 | 34.3 (Ring Ring) |
| 4 | 26.1 | 11 | 62.3 (Maybe Mobile) |
| 5 | 16.1 | 12 | 0.452 |
| 6 | Speed Dials | 13 | -0.003 |
| 7 | 86.1 (MobilitEE) | | |

## Definitions used
- Respondent-level percentages (Q1-Q5) count each `id` once.
- The funnel is conditional: each stage is only recorded for respondents who passed the previous stage (missing otherwise). A stage's rate is the mean over its non-missing values, e.g. Consumption = share of considerers who bought.
- Overall Average Perception: invert the 4 negative perceptions (Boring, Bulky, Fragile, Expensive) as `10 - score`, then average all 12 perceptions per product. Without the inversion Q8 is still Next Text, but Q9 would be 5.9.
- Age groups: 18-34, 35-49, 50-64, 65+. Income groups: <50k, 50-75k, 75-100k, 100-150k, 150k+ (matching the Q1/Q3 cutoffs).
- Aggregated engagement (Q12-Q13): a respondent's mean of the outcome across the other 19 products, missing values removed, 0 if none are measured.

## Notes on the answers
- Q6: Speed Dials (86.29%) beats Maybe Mobile (86.24%) by about one respondent.
- Q12 stays at 0.452 under other age/income cutoffs. Q13 is fit on only 195 Buzzdial consumers and its third decimal moves with the cutoffs (-0.001 to -0.005); the coefficient is not significant (p = 0.96).

## Deliverables
1. Calculations (quiz)
2. Report and dynamic application
3. Code review
4. Presentation
5. Training materials

## Contributors

- **Parts 1-3:** [Fan Yang](https://github.com/yang200347) and [Qingchuan Lu](https://github.com/Simon-lu1) (joint team work)
- **Part 4:** [Qingchuan Lu](https://github.com/Simon-lu1)
- **Part 5:** written by [Qingchuan Lu](https://github.com/Simon-lu1), submitted as a team with [Fan Yang](https://github.com/yang200347)
