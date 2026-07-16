#!/usr/bin/env Rscript

# Plot how the total number of *open* issues has changed over the last 6 months
# for testthat, roxygen2, and dbplyr (plus the combined total).
#
# The GitHub API only reports an issue's current state, so we reconstruct the
# historical open count: an issue is "open" on date `d` if it was created on or
# before `d` and was either never closed or closed after `d`. We therefore need
# every issue's created_at / closed_at, which we pull with the gh package.

library(gh)
library(dplyr)
library(purrr)
library(lubridate)
library(ggplot2)

repos <- c(
  testthat = "r-lib/testthat",
  roxygen2 = "r-lib/roxygen2",
  dbplyr   = "tidyverse/dbplyr",
  S7       = "RConsortium/S7"
)

window_start <- Sys.Date() - months(12)
cache_file   <- "open-issues-cache.rds"

# Fetch every issue (open + closed) for a repo, excluding pull requests.
# `.limit = Inf` follows pagination to the end.
fetch_issues <- function(repo) {
  message("Fetching issues for ", repo, " ...")
  issues <- gh(
    "/repos/{owner}/{repo}/issues",
    owner = sub("/.*", "", repo),
    repo  = sub(".*/", "", repo),
    state = "all",
    per_page = 100,
    .limit = Inf
  )

  # The issues endpoint also returns pull requests; drop them.
  issues <- keep(issues, ~ is.null(.$pull_request))

  tibble(
    created_at = as.Date(map_chr(issues, "created_at")),
    closed_at  = as.Date(map_chr(issues, ~ .$closed_at %||% NA_character_))
  )
}

# Raw per-issue data, cached to disk. Delete open-issues-cache.rds (or run with
# `--refresh`) to re-download.
refresh <- "--refresh" %in% commandArgs(trailingOnly = TRUE)
if (!refresh && file.exists(cache_file)) {
  message("Loading cached issue data from ", cache_file)
  raw <- readRDS(cache_file)
} else {
  raw <- imap_dfr(repos, function(repo, name) {
    fetch_issues(repo) |> mutate(package = name)
  })
  saveRDS(raw, cache_file)
  message("Cached issue data to ", cache_file)
}

# Count issues open on each date in the window.
open_over_time <- function(issues) {
  dates <- seq(window_start, Sys.Date(), by = "day")
  tibble(
    date = dates,
    open = map_int(dates, function(d) {
      sum(issues$created_at <= d & (is.na(issues$closed_at) | issues$closed_at > d))
    })
  )
}

per_package <- raw |>
  group_by(package) |>
  group_modify(~ open_over_time(.x)) |>
  mutate(package = factor(package, levels = c("testthat", "dbplyr", "roxygen2", "S7"))) |>
  ungroup()

ggplot(per_package, aes(date, open, colour = package)) +
  geom_step() +
  scale_x_date(minor_breaks = "1 month") + 
  labs(
    x = NULL,
    y = "Open issues",
    colour = NULL
  ) + 
  theme(legend.position = "bottom")
ggsave("open-issues.pdf", width = 13.33 / 2, height = 7.5 / 2)

ggplot(per_package, aes(date, open, colour = package)) +
  geom_hline(yintercept = 25, colour = "white", linewidth = 2) +
  scale_x_date(minor_breaks = "1 month") + 
  geom_step() +
  labs(
    x = NULL,
    y = "Open issues",
    colour = NULL
  ) + 
  theme(legend.position = "bottom")
ggsave("open-issues-vline.pdf", width = 13.33 / 2, height = 7.5 / 2)

per_package |> 
  summarise(total_open = sum(open), .by  = date) |>
  ggplot(aes(date, total_open)) +
  geom_step() + 
  expand_limits(y = 0) +
  labs(x = NULL, y = "Open issues")  
ggsave("open-issues-total.pdf", width = 13.33 / 2, height = 7.5 / 2)
