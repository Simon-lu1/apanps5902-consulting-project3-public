# CP3_part5:Training Material

*Fan Yang, Qingchuan Lu*

``` r
str(dat)
dat[, .N, by = id.name][, table(N)]
dat[, lapply(.SD, function(x) sum(is.na(x))), .SDcols = states.of.engagement]
```

## Introduction

This guide is for new team members working on the AB2YZ mobile phone survey project. The data looks simple, but we found three main problems when working with it. In each section, we explain the problem, how we fix it, and what we get from the results.

We only show the main code for each step. The setup code, such as loading libraries and data, is hidden to keep things simple.

To run the examples, put `mobile phone survey data.csv` in the same folder as the `.Rmd` file and click **Knit**. You can also change `example.product` in the code to look at a different phone.

## 1. Missing Values Mean “Not Asked”, Not “No”

**Why it is difficult.** Not everyone answers the same questions in this survey. People are only asked about Consideration if they know the product. They are only asked about Consumption if they have considered it. Questions about Satisfaction and Advocacy are only asked if they have used the product.

If a person is not asked a question, the answer is shown as missing (`NA`). This is why the five columns have different numbers of missing values.

``` r
show_table(dat[, lapply(.SD, function(x) sum(is.na(x))), .SDcols = states.of.engagement])
```

| Awareness | Consideration | Consumption | Satisfaction | Advocacy |
|-----------|---------------|-------------|--------------|----------|
| 0         | 96264         | 146045      | 172916       | 172916   |

The pattern is clear. Every `NA` in Consideration means the person did not know about the product.

``` r
show_table(dat[, .N, by = .(Awareness, Consideration.Missing = is.na(Consideration))])
```

| Awareness | Consideration.Missing | N      |
|-----------|-----------------------|--------|
| 0         | TRUE                  | 96264  |
| 1         | FALSE                 | 103736 |

**Technique.** We treat NA as “not asked”, not “no”. We only use people who answered the question to calculate each percentage with `mean(x, na.rm = TRUE)`. We also show how many people answered, so readers can better understand the results.

``` r
consumption.right <- dat[get(product.name) == example.product, percent.scale * mean(get(consumption.name), na.rm = TRUE)]
consumption.wrong <- dat[get(product.name) == example.product, percent.scale * mean(fifelse(is.na(get(consumption.name)), 0, get(consumption.name)))]
asked <- dat[get(product.name) == example.product, sum(!is.na(get(consumption.name)))]
```

**Result.** For Buzzdial, the Consumption rate is **47.7%** among the 409 people who considered it. If we change `NA` to 0, the rate becomes 1.9%. This includes all people, not just those who answered the question. These two percentages mean different things, so we should use the first one.

Another thing to remember is that Satisfaction uses a scale from 0 to 1, while Brand Perceptions uses 0 to 10. We need to multiply Satisfaction by 100 to show it as a percentage.

## 2. One Row for Each Person and Product

**Why it is difficult.** The data has 200,000 rows, but only 10,000 people. This is because each person has one row for each of the 20 products. Their information, such as age, gender, income, region, and persona, is repeated in every row.

``` r
show_table(dat[get(id.name) == 2, .(id, Age, Gender, Product, Awareness)][1:5])
```

| id  | Age | Gender | Product      | Awareness |
|-----|-----|--------|--------------|-----------|
| 2   | 60  | Female | Smartophonic | 1         |
| 2   | 60  | Female | MobilitEE    | 1         |
| 2   | 60  | Female | Screenz      | 1         |
| 2   | 60  | Female | Next Text    | 1         |
| 2   | 60  | Female | Maybe Mobile | 1         |

If we count all rows, each person will be counted 20 times. This also makes it harder to study each person. In our model, “aggregated engagement” means a person’s average score for **all other products**. These scores are in different rows.

**Technique.** First, we use `unique(dat, by = "id")` or `uniqueN()` to count each person only once. Next, we calculate the average score for other products for each `id`. Then, we add these results back to the main product’s data. We use `all.x = TRUE` to keep everyone in the data. Finally, we change missing averages to 0, as required by our project.

``` r
# A respondent's average of a state over every product except the one being modeled;
# 0 when none of those products has a measured value.
aggregated_engagement <- function(dat, state, product) {
  other <- dat[get(product.name) != product & !is.na(get(state)), .(Aggregated.Engagement = mean(get(state))), by = id.name]
  res <- merge(dat[get(product.name) == product, .SD, .SDcols = c(id.name, state)], other, by = id.name, all.x = TRUE)
  res[is.na(Aggregated.Engagement), Aggregated.Engagement := 0]
  res[]
}

agg <- aggregated_engagement(dat, satisfaction.name, example.product)
no.other <- agg[Aggregated.Engagement == 0, .N]
n.model <- agg[!is.na(get(satisfaction.name)), .N]
show_table(agg[!is.na(get(satisfaction.name))][1:5], 2)
```

| id  | Satisfaction | Aggregated.Engagement |
|-----|--------------|-----------------------|
| 15  | 0.4          | 0.58                  |
| 106 | 0.2          | 0.52                  |
| 259 | 0.7          | 0.40                  |
| 374 | 0.3          | 0.35                  |
| 439 | 0.3          | 0.70                  |

**Result.** We now have one row for each person for Buzzdial. The `Aggregated.Engagement` column is ready to use in our model. The table shows some of the 195 people who rated Buzzdial. The model automatically removes people who have no answer for the outcome.

Out of 10,000 people, 739 did not have satisfaction scores for other products, so we used 0 for them. If we used an inner merge, these people would be removed from the data.

## 3. Brand Perceptions Can Have Different Meanings

**Why it is difficult.** There are 12 brand perception columns (`BP_...`), and each has a score from 0 to 10. However, four of them describe negative things (Boring, Bulky, Fragile, Expensive). For these questions, a higher score means something bad.

If we simply calculate the average, brands with high negative scores may get better results. Also, only people who know the product answer these questions. Other people have missing values.

**Technique.** First, we calculate the average score for each question and product, without counting missing values (`NA`). Next, we change the negative scores using `10 - average`. Finally, we calculate the average of all scores to get the Overall Average Perception.

``` r
# Overall Average Perception per product, with or without inverting the negative traits.
overall_perception <- function(dat, invert = TRUE) {
  bp <- grep(bp.pattern, names(dat), value = TRUE)
  means <- dat[, lapply(.SD, mean, na.rm = TRUE), by = product.name, .SDcols = bp]
  if (invert) means[, (negative.perceptions) := lapply(.SD, function(x) bp.max - x), .SDcols = negative.perceptions]
  means[, Overall := rowMeans(.SD), .SDcols = bp]
  means[order(-Overall), .(Product, Overall, Rank = seq_len(.N))]
}
inverted <- overall_perception(dat, invert = TRUE)
raw <- overall_perception(dat, invert = FALSE)
compare <- merge(inverted, raw, by = product.name, suffixes = c(".Inverted", ".Raw"))[order(Rank.Inverted)]
show_table(compare[get(product.name) %in% c(head(inverted[[product.name]], 3), example.product)], 2)
```

| Product     | Overall.Inverted | Rank.Inverted | Overall.Raw | Rank.Raw |
|-------------|------------------|---------------|-------------|----------|
| Next Text   | 7.12             | 1             | 5.87        | 1        |
| Cellularity | 6.85             | 2             | 5.63        | 2        |
| All Buttons | 6.47             | 3             | 5.59        | 4        |
| Buzzdial    | 2.69             | 20            | 4.19        | 18       |

**Result.** After fixing the negative scores, Buzzdial ranks **20 out of 20**. Without this change, it ranks 18 because high negative scores are treated as good scores. The top brand stays in first place, but its score changes from 7.1 to 5.9.

We should not use these scores to predict **Awareness** because only people who know the product have these scores. This means everyone in this group already knows the product, so the model cannot give us useful results.

## Instructions for New Team Members

- First, run `explore_data` to check the rows for each `id` and how many values are missing.
- When showing percentages, make sure to use the correct number of people. Also show how many people were asked.
- Use `id` to remove repeated people when counting people. Keep all rows when looking at product results.
- When combining data, use `all.x = TRUE` to keep everyone. Check how missing values should be handled.
- Keep column names and negative scores in the constants section. This makes it easier to update the code when we get new survey data.
