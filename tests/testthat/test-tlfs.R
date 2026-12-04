test_that("TEAE table: 'Any TEAE' row matches ADAE subject counts", {
  tbl <- make_teae_table(adsl, adae, min_pct = 5)
  expect_equal(tbl$Term[1], "Any TEAE")
  
  n_pbo <- adae %>%
    filter(TRTEMFL == "Y", TRT01A == "Placebo") %>%
    distinct(USUBJID) %>% nrow()
  expect_true(startsWith(tbl$Placebo[1], paste0(n_pbo, " (")))
})

test_that("TEAE table: every PT shown reaches 5% in at least one arm", {
  tbl <- make_teae_table(adsl, adae, min_pct = 5)
  pts <- filter(tbl, startsWith(Term, "\u00a0"))
  pct <- sapply(ARMS, function(a)
    as.numeric(sub(".*\\((.*)%\\).*", "\\1", pts[[a]])))
  expect_true(all(apply(pct, 1, max) >= 5))
})