test_that("ADTTE has one TTDE record per subject", {
  expect_equal(nrow(adtte), n_distinct(adtte$USUBJID))
  expect_true(all(adtte$PARAMCD == "TTDE"))
})

test_that("CNSR is only 0 or 1, and AVAL is at least 1 day", {
  expect_true(all(adtte$CNSR %in% c(0, 1)))
  expect_true(all(adtte$AVAL >= 1))
})

test_that("Only safety population subjects are included", {
  saf <- filter(adsl, SAFFL == "Y")$USUBJID
  expect_true(all(adtte$USUBJID %in% saf))
})

test_that("Events happen on or before the last dose (on-treatment)", {
  ev <- adtte %>%
    filter(CNSR == 0) %>%
    left_join(select(adsl, USUBJID, TRTEDT), by = "USUBJID")
  expect_true(all(ev$ADT <= ev$TRTEDT, na.rm = TRUE))
})

test_that("Only the 2 known subjects without a last-dose date are excluded", {
  excluded <- setdiff(filter(adsl, SAFFL == "Y")$USUBJID, adtte$USUBJID)
  expect_setequal(excluded, c("01-705-1018", "01-705-1382"))
})