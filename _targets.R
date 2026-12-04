# _targets.R
# Pipeline: SDTM -> ADaM -> TLFs -> Report

library(targets)
library(tarchetypes)

tar_option_set(packages = c(
  "admiral", "dplyr", "tidyr", "stringr", "lubridate",
  "pharmaversesdtm", "gtsummary", "survival", "ggsurvfit"
))

tar_source()  # loads every function in R/

list(
  # ---- SDTM inputs ----
  tar_target(dm, pharmaversesdtm::dm),
  tar_target(ex, pharmaversesdtm::ex),
  tar_target(ds, pharmaversesdtm::ds),
  tar_target(ae, pharmaversesdtm::ae),
  
  # ---- ADaM ----
  tar_target(adsl,  derive_adsl(dm, ex, ds)),
  tar_target(adae,  derive_adae(ae, adsl)),
  tar_target(adtte, derive_adtte(adsl, adae)),
  tar_target(adam_files, save_adam(adsl, adae, adtte), format = "file"),
  
  # ---- TLFs ----
  tar_target(t_demog,  make_demog_table(adsl)),
  tar_target(t_teae,   make_teae_table(adsl, adae, min_pct = 5)),
  tar_target(f_km,     make_km_plot(adtte)),
  tar_target(f_km_file, save_km(f_km), format = "file"),
  tar_target(t_cox,    make_cox_table(adtte)),
  tar_target(t_median, make_median_table(adtte)),
  tar_target(t_ph,     make_ph_test(adtte)),
  
  # ---- Report ----
  tar_quarto(report, "reports/report.qmd")
)