# R/derive_adae.R
# Derive ADAE (Adverse Events Analysis Dataset) from SDTM AE + ADSL

derive_adae <- function(ae, adsl) {
  
  ae <- convert_blanks_to_na(ae)
  
  # Subject-level variables to carry onto every AE
  adsl_vars <- exprs(TRT01P, TRT01A, SAFFL, TRTSDT, TRTEDT,
                     TRTSDTM, TRTEDTM, AGE, SEX, RACE, AGEGR1)
  
  ae %>%
    derive_vars_merged(
      dataset_add = adsl,
      by_vars     = exprs(STUDYID, USUBJID),
      new_vars    = adsl_vars
    ) %>%
    
    # AE start: impute partial dates, never before first dose
    derive_vars_dtm(
      dtc                = AESTDTC,
      new_vars_prefix    = "AST",
      highest_imputation = "M",
      min_dates          = exprs(TRTSDTM)
    ) %>%
    
    # AE end: impute partial dates to the latest possible
    derive_vars_dtm(
      dtc                = AEENDTC,
      new_vars_prefix    = "AEN",
      highest_imputation = "M",
      date_imputation    = "last",
      time_imputation    = "last"
    ) %>%
    
    derive_vars_dtm_to_dt(source_vars = exprs(ASTDTM, AENDTM)) %>%
    
    # Study day relative to first dose
    derive_vars_dy(
      reference_date = TRTSDT,
      source_vars    = exprs(ASTDT, AENDT)
    ) %>%
    
    # AE duration
    derive_vars_duration(
      new_var      = ADURN,
      new_var_unit = ADURU,
      start_date   = ASTDT,
      end_date     = AENDT,
      in_unit      = "days",
      out_unit     = "days",
      add_one      = TRUE,
      trunc_out    = FALSE
    ) %>%
    
    # Treatment-emergent flag (first dose -> last dose + 30 days)
    derive_var_trtemfl(
      trt_start_date = TRTSDTM,
      trt_end_date   = TRTEDTM,
      end_window     = 30
    ) %>%
    
    # Severity
    mutate(
      ASEV  = AESEV,
      ASEVN = as.integer(factor(AESEV, levels = c("MILD", "MODERATE", "SEVERE")))
    ) %>%
    
    # Worst-severity TEAE per subject
    restrict_derivation(
      derivation = derive_var_extreme_flag,
      args = params(
        by_vars = exprs(USUBJID),
        order   = exprs(desc(ASEVN), ASTDTM, AESEQ),
        new_var = AOCCIFL,
        mode    = "first"
      ),
      filter = TRTEMFL == "Y"
    )
}