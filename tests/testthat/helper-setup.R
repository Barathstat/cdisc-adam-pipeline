# tests/testthat/helper-setup.R
# Load packages, source functions, and build ADaM fresh from SDTM

library(admiral)
library(dplyr)
library(tidyr)
library(stringr)
library(pharmaversesdtm)
library(survival)
library(gtsummary)
library(ggsurvfit)

for (f in list.files(here::here("R"), full.names = TRUE)) source(f)

adsl  <- derive_adsl(dm, ex, ds)
adae  <- derive_adae(ae, adsl)
adtte <- derive_adtte(adsl, adae)

# Remove attributes (e.g. variable labels) so tests compare values only
drop_attr <- function(df) {
  mutate(df, across(everything(), ~ { attributes(.x) <- NULL; .x }))
}