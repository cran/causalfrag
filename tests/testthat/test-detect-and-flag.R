test_that("detect_design correctly identifies lm as regression", {
  fit <- lm(mpg ~ am + wt, data = mtcars)
  expect_equal(detect_design(fit, verbose = FALSE), "regression")
})


test_that("detect_design correctly identifies glm as regression", {
  fit <- glm(am ~ wt + hp, data = mtcars, family = binomial)
  expect_equal(detect_design(fit, verbose = FALSE), "regression")
})


test_that("detect_design returns unknown for unrecognised class", {
  fake_model <- structure(list(), class = "totally_unknown_model")
  expect_equal(detect_design(fake_model, verbose = FALSE), "unknown")
})


test_that("flag_fragility classifies point and significance robustness values", {
  res <- new_sens_results(
    design = "regression", treatment = "t", outcome = "y",
    frameworks = "sensemakr",
    results = list(sensemakr = list(rv_q = 0.25, rv_qa = 0.07))
  )
  res <- flag_fragility(res)
  expect_equal(res$fragility$point, "Highly stable")
  expect_equal(res$fragility$alpha, "Moderately fragile")
})


test_that("flag_fragility uses the E-value when no robustness value is present", {
  res <- new_sens_results(
    design = "regression", treatment = "t", outcome = "y",
    frameworks = "evalue",
    results = list(evalue = list(evalue = 1.2, evalue_lower = 1.05))
  )
  res <- flag_fragility(res)
  expect_equal(res$fragility$point, "Fragile")
  expect_equal(res$fragility$alpha, "Highly fragile")
})


test_that("flag_fragility classifies ITCV when it is the only framework", {
  res <- new_sens_results(
    design = "regression", treatment = "t", outcome = "y",
    frameworks = "itcv",
    results = list(itcv = list(itcv = 0.12))
  )
  res <- flag_fragility(res)
  expect_equal(res$fragility$overall, "Stable")
})


test_that("flag_fragility errors on non-sens_results input", {
  expect_error(flag_fragility(list()), regexp = "sens_results")
})
