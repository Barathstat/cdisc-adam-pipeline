test_that("ADAE keeps every SDTM AE record, one row per AE", {
  expect_equal(nrow(adae), nrow(ae))
  expect_equal(nrow(distinct(adae, USUBJID, AESEQ)), nrow(adae))
})

test_that("TEAEs fall inside the treatment window (first dose to last dose + 30)", {
  teae <- filter(adae, TRTEMFL == "Y")
  expect_true(all(teae$ASTDT >= teae$TRTSDT, na.rm = TRUE))
  expect_true(all(teae$ASTDT <= teae$TRTEDT + 30, na.rm = TRUE))
})

test_that("There is no study day 0", {
  expect_false(any(adae$ASTDY == 0, na.rm = TRUE))
})

test_that("Worst-severity flag: at most one per subject, only on TEAEs", {
  flagged <- filter(adae, AOCCIFL == "Y")
  expect_equal(nrow(flagged), n_distinct(flagged$USUBJID))
  expect_true(all(flagged$TRTEMFL == "Y"))
})

test_that("ADAE matches pharmaverseadam reference (values)", {
  cmp <- inner_join(
    select(adae, USUBJID, AESEQ, TRTEMFL, ASTDY) %>% drop_attr(),
    select(pharmaverseadam::adae, USUBJID, AESEQ, TRTEMFL, ASTDY) %>% drop_attr(),
    by = c("USUBJID", "AESEQ"), suffix = c("", ".ref")
  )
  expect_equal(nrow(cmp), nrow(adae))
  expect_equal(cmp$TRTEMFL, cmp$TRTEMFL.ref)
  expect_equal(cmp$ASTDY,   cmp$ASTDY.ref)
})