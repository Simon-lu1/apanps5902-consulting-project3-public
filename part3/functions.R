# Functions shared by the static report and the dynamic reporting engine.
# They rely on the names defined in constants.R.

library(data.table)
library(ggplot2)

# ---------- Data ----------

read_survey <- function(file = data.file) {
  dat <- fread(input = file, verbose = FALSE)
  add_groups(dat)
}

add_groups <- function(dat) {
  dat[, (age.group.name) := cut(get(age.name), breaks = age.cuts, labels = age.labels, right = FALSE)]
  dat[, (income.group.name) := cut(get(income.name), breaks = income.cuts, labels = income.labels, right = FALSE)]
  dat[]
}

category_choices <- function(dat, variable) {
  values <- dat[[variable]]
  if (is.factor(values)) levels(values) else sort(unique(values))
}

# Keep the rows whose respondent variables fall in the selected categories.
# selections: a named list of variable -> selected categories.
subset_respondents <- function(dat, selections = NULL) {
  keep <- rep(TRUE, nrow(dat))
  for (variable in names(selections)) {
    keep <- keep & dat[[variable]] %in% selections[[variable]]
  }
  dat[keep]
}

# ---------- Q1: Respondent variables ----------

# Each respondent appears once per product, so count each id once.
respondent_distribution <- function(dat, variable) {
  respondents <- unique(dat, by = id.name)
  res <- respondents[, .N, keyby = variable]
  # Factors (age and income groups) keep their natural order; others sort by size.
  if (!is.factor(res[[variable]])) setorderv(res, "N", -1)
  setkey(res, NULL)
  setnames(res, c(variable, "N"), c(category.name, respondents.name))
  res[, (category.name) := as.character(get(category.name))]
  res[, (percentage.name) := percent.scale * get(respondents.name) / sum(get(respondents.name))]
  res[]
}

# Income groups whose lower bound is at least the given income.
income_groups_from <- function(min.income) {
  income.labels[head(income.cuts, -1) >= min.income]
}

# ---------- Q2 and Q4: Engagement rates ----------

# Score from 0 to 100: percent "yes" among those asked for binary states,
# average as a percent of the maximum for Satisfaction.
engagement_score <- function(x, state) {
  scale.max <- if (state == satisfaction.name) satisfaction.max else 1
  percent.scale * mean(x, na.rm = TRUE) / scale.max
}

engagement_rates <- function(dat, state) {
  res <- dat[, setNames(list(engagement_score(get(state), state), sum(!is.na(get(state)))),
                        c(rate.name, asked.name)),
             by = product.name]
  res[get(asked.name) > 0]
}

top_products <- function(dat, state, k = default.top.k, selections = NULL) {
  res <- engagement_rates(subset_respondents(dat, selections), state)
  setorderv(res, rate.name, -1)
  res[seq_len(min(k, .N))]
}

outcome_gaps <- function(dat, first.state, second.state, k = default.top.k, selections = NULL) {
  sub <- subset_respondents(dat, selections)
  rate.columns <- c(product.name, rate.name)
  first <- engagement_rates(sub, first.state)[, ..rate.columns]
  second <- engagement_rates(sub, second.state)[, ..rate.columns]
  res <- merge(first, second, by = product.name, suffixes = c(".first", ".second"))
  setnames(res, paste0(rate.name, c(".first", ".second")), c(first.state, second.state))
  res[, (difference.name) := get(first.state) - get(second.state)]
  setorderv(res, difference.name, -1)
  res[seq_len(min(k, .N))]
}

# ---------- Q3: Overall brand perceptions ----------

perception_names <- function(dat) {
  grep(bp.pattern, names(dat), value = TRUE)
}

overall_perception <- function(dat, k = default.top.k, selections = NULL) {
  bp <- perception_names(dat)
  means <- subset_respondents(dat, selections)[, lapply(.SD, mean, na.rm = TRUE), by = product.name, .SDcols = bp]
  means[, (negative.perceptions) := lapply(.SD, function(x) bp.max - x), .SDcols = negative.perceptions]
  means[, (overall.perception.name) := rowMeans(.SD), .SDcols = bp]
  res <- means[is.finite(get(overall.perception.name)), c(product.name, overall.perception.name), with = FALSE]
  setorderv(res, overall.perception.name, -1)
  res[seq_len(min(k, .N))]
}

# ---------- Q5: Aggregated engagement models ----------

# A respondent's average of the state across the products NOT being modeled,
# ignoring missing values; 0 when none of those products has a measured value.
add_aggregated_engagement <- function(dat, state, products) {
  other <- dat[!(get(product.name) %in% products) & !is.na(get(state)),
               .(agg = mean(get(state))), by = id.name]
  setnames(other, "agg", aggregated.engagement.name)
  model.dat <- merge(dat[get(product.name) %in% products], other, by = id.name, all.x = TRUE)
  model.dat[is.na(get(aggregated.engagement.name)), (aggregated.engagement.name) := 0]
  model.dat[]
}

create_formula <- function(outcome, inputs) {
  as.formula(sprintf("`%s` ~ %s", outcome, paste(sprintf("`%s`", inputs), collapse = " + ")))
}

# Turn coefficient names like "`Age Group`35-49" into "Age Group: 35-49".
clean_term_names <- function(terms) {
  terms <- gsub("`", "", terms)
  for (variable in respondent.variables) {
    terms <- sub(sprintf("^%s(?=.)", variable), paste0(variable, ": "), terms, perl = TRUE)
  }
  terms
}

# Estimates with confidence intervals and p-values.
# Logistic models report odds ratios (Wald intervals); linear models report coefficients.
model_table <- function(model, logistic, level = confidence.level) {
  coefs <- summary(model)$coefficients
  tail.prob <- 1 - (1 - level) / 2
  crit <- if (logistic) qnorm(tail.prob) else qt(tail.prob, df.residual(model))
  est <- coefs[, "Estimate"]
  lower <- est - crit * coefs[, "Std. Error"]
  upper <- est + crit * coefs[, "Std. Error"]
  if (logistic) {
    est <- exp(est); lower <- exp(lower); upper <- exp(upper)
  }
  ci.names <- sprintf("%g%% CI %s", percent.scale * level, c("Lower", "Upper"))
  res <- data.table(clean_term_names(rownames(coefs)), est, lower, upper, coefs[, ncol(coefs)])
  setnames(res, c(variable.name, if (logistic) odds.ratio.name else coefficient.name, ci.names, p.value.name))
  res
}

# Satisfaction uses a linear regression; every other state uses a logistic regression.
fit_engagement_model <- function(dat, state, products, inputs) {
  model.dat <- add_aggregated_engagement(dat, state, products)
  logistic <- state != satisfaction.name
  model <- if (logistic) {
    glm(create_formula(state, inputs), family = binomial, data = model.dat)
  } else {
    lm(create_formula(state, inputs), data = model.dat)
  }
  list(table = model_table(model, logistic), n = nobs(model), logistic = logistic)
}

# ---------- Display ----------

round_numerics <- function(x, digits) {
  x <- copy(x)
  numeric.cols <- names(x)[sapply(x, is.double)]
  x[, (numeric.cols) := lapply(.SD, round, digits = digits), .SDcols = numeric.cols]
  x[]
}

# Small p-values are shown as "< 0.001" (for 3 digits) instead of rounding to zero.
format_p_values <- function(x, digits = 3) {
  x <- copy(x)
  threshold <- 10^-digits
  x[, (p.value.name) := ifelse(get(p.value.name) < threshold, paste0("< ", threshold),
                               formatC(get(p.value.name), format = "f", digits = digits))]
  x[]
}

# Bar chart of one value per label. sort = TRUE orders the bars in decreasing order;
# otherwise the order of the rows is kept (e.g. age groups).
plot_bars <- function(res, label, value, title = NULL, y.label = value, digits = default.digits,
                      show.values = TRUE, sort = TRUE, suffix = "%") {
  res <- copy(res)
  order <- if (sort) res[order(-get(value)), get(label)] else res[, get(label)]
  res[, bar.label := factor(get(label), levels = order)]
  res[, value.text := paste0(formatC(get(value), format = "f", digits = digits), suffix)]
  p <- ggplot(res, aes(x = bar.label, y = .data[[value]])) +
    geom_col(fill = bar.color, width = 0.7) +
    labs(title = title, x = NULL, y = y.label) +
    theme_minimal(base_size = 13) +
    theme(panel.grid.major.x = element_blank(), plot.title = element_text(face = "bold"))
  if (show.values) {
    p <- p + geom_text(aes(label = value.text, vjust = ifelse(.data[[value]] >= 0, -0.4, 1.3)), size = 4.2)
  }
  p + scale_y_continuous(expand = expansion(mult = c(0.08, 0.12)))
}
