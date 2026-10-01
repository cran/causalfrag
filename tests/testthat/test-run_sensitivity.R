test_that("run_sensitivity returns sens_results for lm with sensemakr", {
  skip_if_not_installed("sensemakr")
  data("darfur", package = "sensemakr")
  fit <- lm(peacefactor ~ directlyharmed + age + female + village,
            data = darfur)
  res <- run_sensitivity(fit, treatment = "directlyharmed",
                         data = darfur, verbose = FALSE)
  expect_s3_class(res, "sens_results")
  expect_equal(res$design, "regression")
  expect_equal(res$treatment, "directlyharmed")
  expect_true("sensemakr" %in% res$frameworks)
  expect_true(is.numeric(res$results$sensemakr$rv_q))
  expect_true(is.numeric(res$results$sensemakr$rv_qa))
  expect_s3_class(res$crosswalk, "cf_crosswalk")
})

test_that("run_sensitivity works with evalue framework", {
  skip_if_not_installed("EValue")
  fit <- lm(mpg ~ am + wt + hp, data = mtcars)
  res <- run_sensitivity(fit, treatment = "am", data = mtcars,
                         frameworks = "evalue", verbose = FALSE)
  expect_s3_class(res, "sens_results")
  expect_true("evalue" %in% res$frameworks)
  expect_true(is.numeric(res$results$evalue$evalue))
  expect_true(res$results$evalue$evalue >= 1)
})

test_that("run_sensitivity auto-detects design", {
  skip_if_not_installed("sensemakr")
  fit <- lm(mpg ~ am + wt, data = mtcars)
  res <- run_sensitivity(fit, treatment = "am", data = mtcars,
                         verbose = FALSE)
  expect_equal(res$design, "regression")
})

test_that("run_sensitivity errors on missing treatment name", {
  fit <- lm(mpg ~ am + wt, data = mtcars)
  expect_error(
    run_sensitivity(fit, treatment = c("am", "wt"), data = mtcars),
    regexp = "single character"
  )
})

test_that("flag_fragility works on run_sensitivity output", {
  skip_if_not_installed("sensemakr")
  data("darfur", package = "sensemakr")
  fit <- lm(peacefactor ~ directlyharmed + age + female + village,
            data = darfur)
  res <- run_sensitivity(fit, treatment = "directlyharmed",
                         data = darfur, verbose = FALSE)
  res <- flag_fragility(res)
  labels <- c("Highly stable", "Stable", "Moderately fragile",
              "Fragile", "Highly fragile")
  expect_true(is.list(res$fragility))
  expect_true(res$fragility$point %in% labels)
  expect_true(res$fragility$alpha %in% labels)
  expect_null(res$cfi)
})

test_that("crosswalk() reproduces sensemakr's robustness values", {
  skip_if_not_installed("sensemakr")
  data("darfur", package = "sensemakr")
  fit <- lm(peacefactor ~ directlyharmed + age + female + village,
            data = darfur)
  cw <- crosswalk(fit, treatment = "directlyharmed")
  rv_pt  <- as.numeric(sensemakr::robustness_value(
    fit, covariates = "directlyharmed", q = 1, alpha = 1))
  rv_sig <- as.numeric(sensemakr::robustness_value(
    fit, covariates = "directlyharmed", q = 1, alpha = 0.05))
  expect_equal(cw$rv, rv_pt, tolerance = 1e-8)
  expect_equal(cw$rv_alpha, rv_sig, tolerance = 1e-8)
})

test_that("crosswalk() reproduces konfound's conditional ITCV", {
  skip_if_not_installed("konfound")
  fit <- lm(mpg ~ am + wt + hp + qsec, data = mtcars)
  ct <- summary(fit)$coefficients["wt", ]
  kf <- suppressWarnings(suppressMessages(konfound::pkonfound(
    est_eff = ct[["Estimate"]], std_err = ct[["Std. Error"]],
    n_obs = nobs(fit), n_covariates = length(coef(fit)) - 2L,
    index = "IT", to_return = "raw_output")))
  cw <- crosswalk(fit, treatment = "wt")
  expect_equal(abs(cw$itcv), abs(as.numeric(kf$itcvGz)), tolerance = 1e-4)
})