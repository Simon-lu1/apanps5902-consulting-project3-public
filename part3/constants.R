# Constants shared by the static report and the dynamic reporting engine.

data.file <- "../Data/mobile phone survey data.csv"

# Column names in the survey data
id.name <- "id"
age.name <- "Age"
gender.name <- "Gender"
income.name <- "Income"
region.name <- "Region"
persona.name <- "Persona"
product.name <- "Product"

# Derived grouping columns
age.group.name <- "Age Group"
income.group.name <- "Income Group"

# Age groups: [18, 35), [35, 50), [50, 65), [65, Inf)
age.cuts <- c(18, 35, 50, 65, Inf)
age.labels <- c("18-34", "35-49", "50-64", "65+")

# Income groups: under 50K, [50K, 75K), [75K, 100K), [100K, 150K), 150K+
income.cuts <- c(-Inf, 50000, 75000, 100000, 150000, Inf)
income.labels <- c("Under $50K", "$50K-$75K", "$75K-$100K", "$100K-$150K", "$150K+")

respondent.variables <- c(age.group.name, gender.name, income.group.name, region.name, persona.name)

# States of engagement (the marketing funnel), in funnel order.
# Each state is only recorded for respondents who reached the previous one.
awareness.name <- "Awareness"
consideration.name <- "Consideration"
consumption.name <- "Consumption"
satisfaction.name <- "Satisfaction"
advocacy.name <- "Advocacy"
states.of.engagement <- c(awareness.name, consideration.name, consumption.name, satisfaction.name, advocacy.name)

# Satisfaction is recorded on a 0-1 scale (tenths), so its maximum score is 1.
satisfaction.max <- 1

# Brand perceptions are 0-10 scores; negative traits are inverted as 10 - average.
bp.pattern <- "^BP_"
bp.max <- 10
negative.perceptions <- c("BP_Boring_0_10", "BP_Bulky_0_10", "BP_Fragile_0_10", "BP_Expensive_0_10")

aggregated.engagement.name <- "Aggregated.Engagement"

# Column names used in result tables
percentage.name <- "Percentage"
category.name <- "Category"
respondents.name <- "Respondents"
rate.name <- "Rate"
asked.name <- "Asked"
variable.name <- "Variable"
odds.ratio.name <- "Odds Ratio"
coefficient.name <- "Coefficient"
p.value.name <- "p-value"
overall.perception.name <- "Overall Average Perception"
difference.name <- "Difference"

percent.scale <- 100
confidence.level <- 0.95

# Defaults for the questions in the static report
default.top.k <- 5
default.digits <- 1
focus.product <- "Buzzdial"
focus.region <- "Northeast"
focus.gender <- "Female"
focus.min.income <- 100000

# Display
bar.color <- "#2b6c8f"
