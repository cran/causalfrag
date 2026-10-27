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

test_that("inference RV uses the extreme branch when f > 1/g", {
  cw <- crosswalk(8, df = 10)
  g <- stats::qt(0.975, 9) / sqrt(9)
  f <- 8 / sqrt(10)
  expect_identical(cw$rv_alpha_branch, "extreme")
  expect_equal(cw$rv_alpha, (f^2 - g^2) / (1 + f^2), tolerance = 1e-12)
  expect_equal(cw$rv_alpha, 0.7880277, tolerance = 1e-6)
  expect_identical(crosswalk(4.18, df = 783)$rv_alpha_branch, "ordinary")
  expect_identical(crosswalk(1.972, df = 244)$rv_alpha_branch, "zero")
})

test_that("inference RV is continuous at the switch between branches", {
  for (df in c(10, 20, 50)) {
    g <- stats::qt(0.975, df - 1) / sqrt(df - 1)
    t_switch <- sqrt(df) / g
    below <- crosswalk(t_switch * (1 - 1e-9), df = df)$rv_alpha
    above <- crosswalk(t_switch * (1 + 1e-9), df = df)$rv_alpha
    expect_equal(below, 1 - g^2, tolerance = 1e-6)
    expect_equal(above, 1 - g^2, tolerance = 1e-6)
  }
})

test_that("point and inference RVs match sensemakr over a (t, df) grid", {
  skip_if_not_installed("sensemakr", minimum_version = "0.1.6")
  grid <- expand.grid(t = c(0.5, 1.5, 1.97, 2.1, 3, 4.18, 6, 8, 12, 25, 60, 150, 500),
                      df = c(5, 10, 20, 50, 100, 783, 5000))
  for (i in seq_len(nrow(grid))) {
    t <- grid$t[i]; df <- grid$df[i]
    cw <- crosswalk(t, df = df)
    expect_equal(cw$rv, as.numeric(sensemakr::robustness_value(t, dof = df, alpha = 1)),
                 tolerance = 1e-10, info = paste("t =", t, "df =", df))
    expect_equal(cw$rv_alpha, as.numeric(sensemakr::robustness_value(t, dof = df, alpha = 0.05)),
                 tolerance = 1e-10, info = paste("t =", t, "df =", df))
  }
})

test_that("RIR case count needs n", {
  cw <- crosswalk(4.18, df = 783)
  expect_true(is.na(cw$rir_n))
  expect_gt(cw$rir_pct, 0)
  cw_n <- crosswalk(4.18, df = 783, n = 1276)
  expect_equal(round(cw_n$rir_n), 677)
  expect_error(crosswalk(4.18, df = 783, n = 500))
  fit <- lm(mpg ~ am + wt + hp, data = mtcars)
  expect_equal(crosswalk(fit, treatment = "am")$n, nobs(fit))
})
