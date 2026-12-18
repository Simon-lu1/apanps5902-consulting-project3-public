# Part 1: Calculations
# Run from the repository root or the part1 folder: Rscript part1_calculations.R

library(data.table)

# Look for the CSV in the working directory, in data/, or in ../data/,
# so the script runs from the repository root, from part1/, or next to the data.
data.file <- "mobile phone survey data.csv"
data.dir <- c(".", "data", "../data")
data.dir <- data.dir[file.exists(file.path(data.dir, data.file))][1]
if(is.na(data.dir)) stop("Cannot find mobile phone survey data.csv. Run this script from the folder that contains the CSV file.")
dat <- fread(file.path(data.dir, data.file))

# One row per respondent x product (10,000 respondents x 20 products).
# Demographics repeat across a respondent's rows, so respondent-level
# questions use one row per id.
respondents <- unique(dat, by = "id")

dat[, age_group := cut(Age, breaks = c(18, 35, 50, 65, Inf), right = FALSE)]
dat[, income_group := cut(Income, breaks = c(0, 50000, 75000, 100000, 150000, Inf), right = FALSE)]

# Q1: percent of respondents aged at least 35 and under 50.
q1 <- respondents[, mean(Age >= 35 & Age < 50) * 100]
cat(sprintf("Q1: %.1f\n", q1))

# Q2: percent of respondents who are female.
q2 <- respondents[, mean(Gender == "Female") * 100]
cat(sprintf("Q2: %.1f\n", q2))

# Q3: percent of respondents with income at least 50,000 and under 75,000.
q3 <- respondents[, mean(Income >= 50000 & Income < 75000) * 100]
cat(sprintf("Q3: %.1f\n", q3))

# Q4: percent of respondents in the West region.
q4 <- respondents[, mean(Region == "West") * 100]
cat(sprintf("Q4: %.1f\n", q4))

# Q5: percent of respondents with the Materialistic Meditator persona.
q5 <- respondents[, mean(Persona == "Materialistic Meditator") * 100]
cat(sprintf("Q5: %.1f\n", q5))

# Funnel rates per product. Each stage is only asked of respondents who
# passed the previous stage (missing otherwise), so the mean over
# non-missing values is the rate among those eligible.
outcomes <- c("Awareness", "Consideration", "Consumption", "Satisfaction", "Advocacy")
funnel_rates <- function(d) {
  d[, lapply(.SD, function(x) mean(x, na.rm = TRUE) * 100), by = Product, .SDcols = outcomes]
}

# Q6: product with the highest awareness rate in the Northeast.
q6 <- funnel_rates(dat[Region == "Northeast"])[order(-Awareness)]
cat("Q6:", q6[1, Product], sprintf("(%.2f)\n", q6[1, Awareness]))

# Q7: highest advocacy rate within female respondents earning at least 100,000.
q7 <- funnel_rates(dat[Gender == "Female" & Income >= 100000])[order(-Advocacy)]
cat(sprintf("Q7: %.1f (%s)\n", q7[1, Advocacy], q7[1, Product]))

# Q8-Q9: Overall Average Perception. Negative perceptions are inverted
# (10 - score) so that higher always means better, then all 12 are averaged.
perceptions <- grep("^BP_", names(dat), value = TRUE)
negative <- c("BP_Boring_0_10", "BP_Bulky_0_10", "BP_Fragile_0_10", "BP_Expensive_0_10")
perception_means <- dat[, lapply(.SD, mean, na.rm = TRUE), by = Product, .SDcols = perceptions]
perception_means[, (negative) := lapply(.SD, function(x) 10 - x), .SDcols = negative]
perception_means[, overall := rowMeans(.SD), .SDcols = perceptions]
perception_means <- perception_means[order(-overall)]
cat("Q8:", perception_means[1, Product], "\n")
cat(sprintf("Q9: %.1f\n", perception_means[1, overall]))

# Q10-Q11: largest positive gaps between funnel rates within a product.
# Satisfaction is on a 0-1 scale, so it is converted to a percentage above.
rates <- funnel_rates(dat)
rates[, gap_consumption_awareness := Consumption - Awareness]
rates[, gap_awareness_satisfaction := Awareness - Satisfaction]
q10 <- rates[which.max(gap_consumption_awareness)]
q11 <- rates[which.max(gap_awareness_satisfaction)]
cat(sprintf("Q10: %.1f (%s)\n", q10$gap_consumption_awareness, q10$Product))
cat(sprintf("Q11: %.1f (%s)\n", q11$gap_awareness_satisfaction, q11$Product))

# Aggregated engagement: mean of the outcome over the respondent's OTHER products,
# ignoring missing values; 0 when no other product has a measured score.
aggregated_engagement <- function(dat, outcome, product) {
  other <- dat[Product != product & !is.na(get(outcome)),
               .(agg = mean(get(outcome))), by = id]
  target <- merge(dat[Product == product], other, by = "id", all.x = TRUE)
  target[is.na(agg), agg := 0]
  target
}

# Q12: odds ratio of aggregated awareness in a logistic model of Buzzdial awareness.
bd_awareness <- aggregated_engagement(dat, "Awareness", "Buzzdial")
model_awareness <- glm(Awareness ~ age_group + Gender + income_group + Region + Persona + agg,
                       family = binomial, data = bd_awareness)
cat(sprintf("Q12: %.3f\n", exp(coef(model_awareness)["agg"])))

# Q13: coefficient of aggregated satisfaction in a linear model of Buzzdial satisfaction.
# Only respondents who consumed Buzzdial have a satisfaction score; lm() drops the rest.
bd_satisfaction <- aggregated_engagement(dat, "Satisfaction", "Buzzdial")
model_satisfaction <- lm(Satisfaction ~ age_group + Gender + income_group + Region + Persona + agg,
                         data = bd_satisfaction)
cat(sprintf("Q13: %.3f\n", coef(model_satisfaction)["agg"]))
