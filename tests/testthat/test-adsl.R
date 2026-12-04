test_that("ADSL has one row per subject, same as DM", {
  expect_equal(nrow(adsl), n_distinct(adsl$USUBJID))
  expect_equal(nrow(adsl), nrow(dm))
})

test_that("Screen failures are never randomized or in safety population", {
  sf <- filter(adsl, ARM == "Screen Failure")
  expect_true(all(sf$RANDFL == "N"))
  expect_true(all(sf$SAFFL == "N"))
})

test_that("Population flags only take Y or N", {
  expect_setequal(unique(adsl$RANDFL), c("Y", "N"))
  expect_setequal(unique(adsl$SAFFL),  c("Y", "N"))
})

test_that("Treatment end is never before treatment start", {
  expect_true(all(adsl$TRTEDT >= adsl$TRTSDT, na.rm = TRUE))
  expect_true(all(adsl$TRTDURD >= 1, na.rm = TRUE))
})

test_that("Every randomized subject is COMPLETED or DISCONTINUED", {
  rand <- filter(adsl, RANDFL == "Y")
  expect_true(all(rand$EOSSTT %in% c("COMPLETED", "DISCONTINUED")))
})

test_that("ADSL matches pharmaverseadam reference (values)", {
  cmp <- inner_join(
    select(adsl, USUBJID, SAFFL, TRTDURD, EOSSTT) %>% drop_attr(),
    select(pharmaverseadam::adsl, USUBJID, SAFFL, TRTDURD, EOSSTT) %>% drop_attr(),
    by = "USUBJID", suffix = c("", ".ref")
  )
  expect_equal(nrow(cmp), nrow(adsl))
  expect_equal(cmp$SAFFL,   cmp$SAFFL.ref)
  expect_equal(cmp$TRTDURD, cmp$TRTDURD.ref)
  expect_equal(cmp$EOSSTT,  cmp$EOSSTT.ref)
})