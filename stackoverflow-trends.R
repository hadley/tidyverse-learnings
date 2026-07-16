# Monthly Stack Overflow activity
# -------------------------------------------------------------------
# Data source: run stackoverflow-monthly.sql on the Stack Exchange Data
# Explorer (https://data.stackexchange.com/stackoverflow), click
# "Download CSV", and save the file as data/stackoverflow-monthly.csv.
#
# (The Data Explorer sits behind a Cloudflare browser check, so the CSV
# has to come from a real browser session rather than download.file().)

library(tidyverse)

# --- Load -----------------------------------------------------------
so <- read_csv("stackoverflow-monthly.csv") |>
  rename(month = Month) |>
  mutate(month = as_date(month))

# One row per month, one column per metric -> long, one row per
# month/metric, which is what ggplot2 wants.
metric_levels <- c(
  "Questions", "Answers", "Comments",
  "Upvotes", "Downvotes", "NewUsers", "BadgesAwarded"
)
metric_labels <- c(
  Questions     = "Questions asked",
  Answers       = "Answers posted",
  Comments      = "Comments posted",
  Votes         = "Total votes",
  NewUsers      = "New users",
  BadgesAwarded = "Badges awarded"
)

so_long <- so |>
  mutate(Votes = Upvotes + Downvotes, .keep = "unused") |>
  pivot_longer(!month, names_to = "metric", values_to = "count") |>
  mutate(count_norm = count / max(count), .by = metric) |> 
  filter(!metric %in% c("BadgesAwarded", "NewUsers")) 

# --- Plot 1: every metric, faceted ----------------------------------
ggplot(so_long, aes(month, count_norm)) +
  geom_line(aes(colour = metric), linewidth = 0.7) +
  scale_y_continuous(labels = NULL) +
  labs(
    title = "Normalised monthly stackoverflow activity",
    x = NULL,
    y = NULL,
    colour = NULL
  ) +
  theme(legend.position = "bottom")

ggsave("stackoverflow-activity.pdf", width = 13.33 / 2, height = 7.5 / 2)
