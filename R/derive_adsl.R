# R/derive_adsl.R
# Derive ADSL (Subject-Level Analysis Dataset) from SDTM DM, EX, DS

derive_adsl <- function(dm, ex, ds) {
  
  # SDTM stores missing text as "" -> convert to NA
  dm <- convert_blanks_to_na(dm)
  ex <- convert_blanks_to_na(ex)
  ds <- convert_blanks_to_na(ds)
  
  # Convert EX dates from ISO 8601 text to datetime
  ex_ext <- ex %>%
    derive_vars_dtm(dtc = EXSTDTC, new_vars_prefix = "EXST") %>%
    derive_vars_dtm(dtc = EXENDTC, new_vars_prefix = "EXEN",
                    time_imputation = "last")
  
  dm %>%
    select(-DOMAIN) %>%
    mutate(TRT01P = ARM, TRT01A = ACTARM) %>%
    
    # Treatment start = first valid dose (active > 0, or placebo)
    derive_vars_merged(
      dataset_add = ex_ext,
      by_vars     = exprs(STUDYID, USUBJID),
      filter_add  = (EXDOSE > 0 | (EXDOSE == 0 & str_detect(EXTRT, "PLACEBO"))) &
        !is.na(EXSTDTM),
      new_vars    = exprs(TRTSDTM = EXSTDTM, TRTSTMF = EXSTTMF),
      order       = exprs(EXSTDTM, EXSEQ),
      mode        = "first"
    ) %>%
    
    # Treatment end = last valid dose
    derive_vars_merged(
      dataset_add = ex_ext,
      by_vars     = exprs(STUDYID, USUBJID),
      filter_add  = (EXDOSE > 0 | (EXDOSE == 0 & str_detect(EXTRT, "PLACEBO"))) &
        !is.na(EXENDTM),
      new_vars    = exprs(TRTEDTM = EXENDTM, TRTETMF = EXENTMF),
      order       = exprs(EXENDTM, EXSEQ),
      mode        = "last"
    ) %>%
    
    # Dates + treatment duration
    derive_vars_dtm_to_dt(source_vars = exprs(TRTSDTM, TRTEDTM)) %>%
    derive_var_trtdurd() %>%
    
    # Randomized flag
    derive_var_merged_exist_flag(
      dataset_add   = ds,
      by_vars       = exprs(STUDYID, USUBJID),
      new_var       = RANDFL,
      condition     = DSDECOD == "RANDOMIZED",
      false_value   = "N",
      missing_value = "N"
    ) %>%
    
    # Safety flag = received at least one dose
    derive_var_merged_exist_flag(
      dataset_add   = ex,
      by_vars       = exprs(STUDYID, USUBJID),
      new_var       = SAFFL,
      condition     = EXDOSE > 0 | (EXDOSE == 0 & str_detect(EXTRT, "PLACEBO")),
      false_value   = "N",
      missing_value = "N"
    ) %>%
    
    # End-of-study status
    derive_vars_merged(
      dataset_add = ds,
      by_vars     = exprs(STUDYID, USUBJID),
      filter_add  = DSCAT == "DISPOSITION EVENT",
      new_vars    = exprs(EOSSTT = case_when(
        DSDECOD == "COMPLETED"      ~ "COMPLETED",
        DSDECOD == "SCREEN FAILURE" ~ NA_character_,
        TRUE                        ~ "DISCONTINUED"
      )),
      missing_values = exprs(EOSSTT = "ONGOING")
    ) %>%
    
    # Discontinuation reason
    derive_vars_merged(
      dataset_add = ds,
      by_vars     = exprs(STUDYID, USUBJID),
      filter_add  = DSCAT == "DISPOSITION EVENT" &
        !(DSDECOD %in% c("COMPLETED", "SCREEN FAILURE")),
      new_vars    = exprs(DCSREAS = DSDECOD)
    ) %>%
    
    # Age group
    mutate(AGEGR1 = case_when(
      AGE < 65  ~ "<65",
      AGE <= 80 ~ "65-80",
      AGE > 80  ~ ">80"
    ))
}
