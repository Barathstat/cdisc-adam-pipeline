# R/derive_adtte.R
# Derive ADTTE: Time to First Dermatologic Event (TTDE)

derive_adtte <- function(adsl, adae) {
  
  adsl_saf <- filter(adsl, SAFFL == "Y")
  
  # Event: first on-treatment dermatologic TEAE
  derm_event <- event_source(
    dataset_name = "adae",
    filter = TRTEMFL == "Y" &
      (AEBODSYS == "SKIN AND SUBCUTANEOUS TISSUE DISORDERS" |
         str_detect(AEDECOD, "APPLICATION SITE")) &
      (is.na(TRTEDT) | ASTDT <= TRTEDT),
    date = ASTDT,
    order = exprs(AESEQ),          # <- add this: tie-breaker for same-day AEs
    set_values_to = exprs(
      EVNTDESC = "FIRST DERMATOLOGIC EVENT",
      SRCDOM   = "ADAE",
      SRCVAR   = "ASTDT",
      SRCSEQ   = AESEQ
    )
  )
  
  # Censoring: last dose date
  last_dose_censor <- censor_source(
    dataset_name = "adsl",
    date = TRTEDT,
    set_values_to = exprs(
      EVNTDESC = "LAST DOSE",
      SRCDOM   = "ADSL",
      SRCVAR   = "TRTEDT"
    )
  )
  
  derive_param_tte(
    dataset_adsl      = adsl_saf,
    source_datasets   = list(adsl = adsl_saf, adae = adae),
    start_date        = TRTSDT,
    event_conditions  = list(derm_event),
    censor_conditions = list(last_dose_censor),
    set_values_to     = exprs(
      PARAMCD = "TTDE",
      PARAM   = "Time to First Dermatologic Event (days)"
    )
  ) %>%
    # AVAL = days from first dose to event/censor date
    derive_vars_duration(
      new_var    = AVAL,
      start_date = STARTDT,
      end_date   = ADT
    ) %>%
    # Bring in arm and subgroups
    derive_vars_merged(
      dataset_add = adsl_saf,
      by_vars     = exprs(STUDYID, USUBJID),
      new_vars    = exprs(TRT01P, TRT01A, AGE, AGEGR1, SEX, RACE)
    )
}