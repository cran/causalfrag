test_that("crosswalk reproduces sensemakr and konfound values (RHC example)", {
  cw <- crosswalk(4.222811086, df = 5668)
  expect_equal(cw$rv, 0.05453917, tolerance = 1e-6)
  expect_equal(cw$rv_alpha, 0.02960070, tolerance = 1e-6)
  expect_equal(cw$itcv, 0.03077289, tolerance = 1e-6)
  expect_equal(cw$r, 0.05600214, tolerance = 1e-6)
  expect_equal(cw$rir_pct, 100 * (1 - stats::qt(0.975, 5668) / 4.222811086))
  expect_false(cw$boundary_band)
})

test_that("boundary band matches the published interval for df = 244", {
  c244 <- stats::qt(0.975, 244)
  upper <- stats::qt(0.975, 243) * sqrt(244 / 243)
  expect_equal(round(c244, 4), 1.9697)
  expect_equal(round(upper, 4), 1.9738)
  cw <- crosswalk(1.972, df = 244)
  expect_true(cw$boundary_band)
  expect_gt(cw$itcv, 0)
  expect_gt(cw$rir_pct, 0)
  expect_equal(cw$rv_alpha, 0)
  expect_false(crosswalk(1.98, df = 244)$boundary_band)
})

test_that("RIR identity: 100 - RIR% = 100 c sqrt(1 - r^2) / (r sqrt(df))", {
  cw <- crosswalk(3.1, df = 400)
  lhs <- 100 - cw$rir_pct
  rhs <- 100 * cw$t_crit * sqrt(1 - cw$r^2) / (cw$r * sqrt(400))
  expect_equal(lhs, rhs, tolerance = 1e-10)
})

test_that("lm method agrees with the numeric method", {
  fit <- lm(mpg ~ am + wt + hp, data = mtcars)
  t_am <- summary(fit)$coefficients["am", "t value"]
  a <- crosswalk(fit, treatment = "am")
  b <- crosswalk(t_am, df = df.residual(fit), n = nobs(fit))
  expect_equal(a$rv, b$rv)
  expect_equal(a$itcv, b$itcv)
  expect_s3_class(as.data.frame(a), "data.frame")
  expect_error(crosswalk(fit, treatment = "nope"))
  expect_error(crosswalk(glm(am ~ wt, family = binomial, data = mtcars), "wt"))
})

test_that("CFI functions warn as deprecated", {
  res <- new_sens_results(
    design = "regression", treatment = "t", outcome = "y",
    frameworks = "sensemakr",
    results = list(sensemakr = list(rv_q = 0.14, rv_qa = 0.08,
                                    r2yd_x = 0.02, estimate = 0.10)))
  rlang::reset_warning_verbosity("causalfrag_deprecate_compute_cfi")
  expect_warning(compute_cfi(res), class = "lifecycle_warning_deprecated")
})

test_that("flag_fragility no longer computes the CFI", {
  res <- new_sens_results(
    design = "regression", treatment = "t", outcome = "y",
    frameworks = "sensemakr",
    results = list(sensemakr = list(rv_q = 0.14, rv_qa = 0.08,
                                    r2yd_x = 0.02, estimate = 0.10)))
  expect_null(flag_fragility(res)$cfi)
})
