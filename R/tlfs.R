# R/tlfs.R
# Tables, listings and figures

ARMS <- c("Placebo", "Xanomeline Low Dose", "Xanomeline High Dose")

# ---- Table 1: Demographics (randomized population, planned arm) ----
make_demog_table <- function(adsl) {
  adsl %>%
    filter(RANDFL == "Y") %>%
    mutate(
      TRT01P = factor(TRT01P, levels = ARMS),
      AGEGR1 = factor(AGEGR1, levels = c("<65", "65-80", ">80"))
    ) %>%
    select(TRT01P, AGE, AGEGR1, SEX, RACE) %>%
    tbl_summary(
      by = TRT01P,
      label = list(AGE ~ "Age (years)", AGEGR1 ~ "Age group",
                   SEX ~ "Sex", RACE ~ "Race"),
      type = AGE ~ "continuous2",
      statistic = AGE ~ c("{mean} ({sd})",
                          "{median} ({p25}, {p75})",
                          "{min}, {max}")
    ) %>%
    add_overall(last = TRUE) %>%
    modify_header(label ~ "**Characteristic**") %>%
    bold_labels()
}



# ---- Table 2: TEAEs by SOC and PT (safety population, actual arm) ----
make_teae_table <- function(adsl, adae, min_pct = 0) {
  denom <- adsl %>% filter(SAFFL == "Y") %>% count(TRT01A, name = "N")
  teae  <- adae %>% filter(SAFFL == "Y", TRTEMFL == "Y")
  
  any <- teae %>% distinct(USUBJID, TRT01A) %>% count(TRT01A) %>%
    mutate(AEBODSYS = "Any TEAE", AEDECOD = "", level = 0)
  soc <- teae %>% distinct(USUBJID, TRT01A, AEBODSYS) %>%
    count(TRT01A, AEBODSYS) %>% mutate(AEDECOD = "", level = 1)
  pt  <- teae %>% distinct(USUBJID, TRT01A, AEBODSYS, AEDECOD) %>%
    count(TRT01A, AEBODSYS, AEDECOD) %>% mutate(level = 2)
  
  # Keep PTs reaching min_pct in at least one arm, and only their SOCs
  pt <- pt %>%
    left_join(denom, by = "TRT01A") %>%
    group_by(AEBODSYS, AEDECOD) %>%
    filter(any(100 * n / N >= min_pct)) %>%
    ungroup() %>%
    select(-N)
  soc <- soc %>% filter(AEBODSYS %in% pt$AEBODSYS)
  
  soc_order <- soc %>% group_by(AEBODSYS) %>% summarise(tot = sum(n))
  pt_order  <- pt %>% group_by(AEBODSYS, AEDECOD) %>%
    summarise(pt_tot = sum(n), .groups = "drop")
  
  bind_rows(any, soc, pt) %>%
    left_join(denom, by = "TRT01A") %>%
    mutate(value = sprintf("%d (%.1f%%)", n, 100 * n / N)) %>%
    select(level, AEBODSYS, AEDECOD, TRT01A, value) %>%
    pivot_wider(names_from = TRT01A, values_from = value, values_fill = "0") %>%
    left_join(soc_order, by = "AEBODSYS") %>%
    left_join(pt_order, by = c("AEBODSYS", "AEDECOD")) %>%
    arrange(level > 0, desc(tot), AEBODSYS, level, desc(pt_tot)) %>%
    mutate(Term = if_else(level == 2,
                          paste0("\u00a0\u00a0\u00a0\u00a0", AEDECOD),
                          AEBODSYS)) %>%
    select(Term, all_of(ARMS))
}




# ---- Figure 1: KM plot (note: 1 - CNSR, because CDISC CNSR=1 means censored) ----
make_km_plot <- function(adtte) {
  adtte %>%
    mutate(TRT01A = factor(TRT01A, levels = ARMS)) %>%
    survfit2(Surv(AVAL, 1 - CNSR) ~ TRT01A, data = .) %>%
    ggsurvfit() +
    add_censor_mark() +
    add_risktable() +
    add_pvalue() +
    labs(
      x = "Days since first dose",
      y = "Probability of no dermatologic event",
      title = "Time to First Dermatologic Event (Safety Population)"
    )
}

# ---- Table 3: Cox model, hazard ratios vs placebo ----
make_cox_table <- function(adtte) {
  adtte %>%
    mutate(TRT01A = factor(TRT01A, levels = ARMS)) %>%
    coxph(Surv(AVAL, 1 - CNSR) ~ TRT01A, data = .) %>%
    tbl_regression(exponentiate = TRUE, label = TRT01A ~ "Treatment")
}



# ---- Table: median time to event (NR = not reached) ----
make_median_table <- function(adtte) {
  fit <- adtte %>%
    mutate(TRT01A = factor(TRT01A, levels = ARMS)) %>%
    survfit(Surv(AVAL, 1 - CNSR) ~ TRT01A, data = .)
  tab <- summary(fit)$table
  nr  <- function(x) ifelse(is.na(x), "NR", format(x))
  
  tibble(
    Arm             = ARMS,
    N               = tab[, "n.max"],
    Events          = tab[, "events"],
    `Median (days)` = nr(tab[, "median"]),
    `95% CI`        = paste0(nr(tab[, "0.95LCL"]), ", ", nr(tab[, "0.95UCL"]))
  )
}

# ---- Proportional hazards test ----
make_ph_test <- function(adtte) {
  adtte %>%
    mutate(TRT01A = factor(TRT01A, levels = ARMS)) %>%
    coxph(Surv(AVAL, 1 - CNSR) ~ TRT01A, data = .) %>%
    cox.zph()
}