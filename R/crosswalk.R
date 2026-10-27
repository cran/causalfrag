#' OLS crosswalk of shared-information sensitivity statistics
#'
#' @description
#' Under ordinary least squares with model-based standard errors, a fixed
#' significance level and \eqn{q = 1}, the point and inference Robustness
#' Values (Cinelli and Hazlett, 2020), the conditional impact threshold for a
#' confounding variable (ITCV; Frank, 2000) and the robustness of inference to
#' replacement (RIR; Frank et al., 2013) are all functions of the focal
#' \eqn{|t|} and the residual degrees of freedom \eqn{\nu}. `crosswalk()`
#' computes all of them from that shared input, so that they can be reported
#' together with an explicit statement that their agreement is largely fixed
#' by construction and is not independent corroboration.
#'
#' @details
#' With \eqn{f = |t|/\sqrt{\nu}}, the point Robustness Value is
#' \eqn{RV = \{\sqrt{f^4 + 4f^2} - f^2\}/2}. For the inference Robustness
#' Value, let \eqn{g = t^*_{\nu-1}/\sqrt{\nu - 1}}. It is zero when
#' \eqn{f \le g}; it applies the same formula to \eqn{f - g} when
#' \eqn{g < f \le 1/g}; and when \eqn{f > 1/g} it is the extreme robustness
#' value \eqn{(f^2 - g^2)/(1 + f^2)}. This is the full definition used by
#' \code{sensemakr::robustness_value()} (version 0.1.6); the extreme branch
#' arises only for very large \eqn{|t|} relative to \eqn{\nu}. The returned
#' element \code{rv_alpha_branch} records which branch applies. The partial
#' correlation is \eqn{r = t/\sqrt{t^2 + \nu}}, the critical correlation is
#' \eqn{r^\# = c/\sqrt{c^2 + \nu}} with \eqn{c = t^*_{\nu}}, the conditional
#' ITCV is \eqn{(|r| - r^\#)/(1 - r^\#)}, and the RIR percentage is
#' \eqn{100(1 - c/|t|)}, following the \pkg{konfound} convention.
#'
#' Because the two conventions use slightly different degrees of freedom in
#' their critical terms, there is a narrow *boundary band*,
#' \eqn{c < |t| \le t^*_{\nu-1}\sqrt{\nu/(\nu - 1)}}, in which ITCV and RIR are
#' already positive while the inference Robustness Value is still zero. The
#' returned object flags whether the estimate lies in that band.
#'
#' The crosswalk applies to OLS with model-based standard errors. It should not
#' be carried over to heteroskedasticity-robust or cluster-robust standard
#' errors. E-values, Oster's delta and benchmark-based bounds use information
#' beyond \eqn{|t|} and \eqn{\nu} and are outside the crosswalk.
#'
#' @param x A fitted `lm` object, a `sens_results` object created from one, or
#'   a numeric \eqn{t} statistic (in which case `df` is required).
#' @param ... Further arguments passed to methods.
#' @param treatment Character. Name of the treatment coefficient (`lm` and
#'   `sens_results` methods).
#' @param df Residual degrees of freedom (numeric method).
#' @param n Optional number of observations, used to express RIR as a count
#'   of cases (numeric method). The count is not reported unless `n` is
#'   supplied, because it requires information beyond \eqn{|t|} and
#'   \eqn{\nu}. The `lm` method uses `nobs()`.
#' @param alpha Two-sided significance level. Default 0.05.
#'
#' @return An object of class `cf_crosswalk`: a list with the inputs (`t`,
#'   `df`, `n`, `alpha`), the partial correlation `r`, the critical values,
#'   `rv`, `rv_alpha`, `rv_alpha_branch` (`"zero"`, `"ordinary"` or
#'   `"extreme"`), `itcv`, `rir_pct`, `rir_n` (`NA` when `n` is not known),
#'   the logical flag
#'   `boundary_band`, and a data frame `table` summarising each statistic and
#'   the information it uses.
#'
#' @references
#' Cinelli, C., & Hazlett, C. (2020). Making sense of sensitivity: Extending
#' omitted variable bias. *Journal of the Royal Statistical Society: Series B*,
#' 82(1), 39--67. \doi{10.1111/rssb.12348}
#'
#' Frank, K. A. (2000). Impact of a confounding variable on a regression
#' coefficient. *Sociological Methods & Research*, 29(2), 147--194.
#' \doi{10.1177/0049124100029002001}
#'
#' Frank, K. A., Maroulis, S. J., Duong, M. Q., & Kelcey, B. M. (2013). What
#' would it take to change an inference? *Educational Evaluation and Policy
#' Analysis*, 35(4), 437--460. \doi{10.3102/0162373713493129}
#'
#' @examples
#' # From a t statistic and residual degrees of freedom
#' crosswalk(4.2228, df = 5668)
#'
#' # Supplying n adds the RIR as a count of cases
#' crosswalk(4.18, df = 783, n = 1276)
#'
#' # From a fitted model
#' fit <- lm(mpg ~ am + wt + hp, data = mtcars)
#' crosswalk(fit, treatment = "am")
#'
#' # Just above the conventional threshold: the boundary band
#' crosswalk(1.972, df = 244)
#'
#' @export
crosswalk <- function(x, ...) {
  UseMethod("crosswalk")
}

#' @rdname crosswalk
#' @export
crosswalk.default <- function(x, ..., df, n = NULL, alpha = 0.05) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x)) {
    rlang::abort("`x` must be a single finite t statistic, an `lm` object, or a `sens_results` object.")
  }
  if (missing(df) || !is.numeric(df) || length(df) != 1L || !is.finite(df) || df <= 2) {
    rlang::abort("`df` must be a single number greater than 2.")
  }
  if (!is.numeric(alpha) || length(alpha) != 1L || alpha <= 0 || alpha >= 1) {
    rlang::abort("`alpha` must be a single number in (0, 1).")
  }
  if (is.null(n)) {
    n <- NA_real_
  } else if (!is.numeric(n) || length(n) != 1L || !is.finite(n) || n <= df) {
    rlang::abort("`n` must be a single number greater than `df`.")
  }
  .crosswalk_core(t = x, df = df, n = n, alpha = alpha, treatment = NA_character_)
}

#' @rdname crosswalk
#' @export
crosswalk.lm <- function(x, treatment, ..., alpha = 0.05) {
  if (inherits(x, "glm")) {
    rlang::abort("The crosswalk applies to OLS fits from `lm()`, not `glm()`.")
  }
  coefs <- summary(x)$coefficients
  if (missing(treatment) || !treatment %in% rownames(coefs)) {
    rlang::abort(glue::glue(
      "`treatment` must name a coefficient of the model. Available: ",
      "{paste(rownames(coefs), collapse = ', ')}"
    ))
  }
  if (!is.null(x$weights)) {
    rlang::warn("Weighted least squares: the crosswalk uses the model-based t statistic as reported by `summary()`.")
  }
  .crosswalk_core(
    t = unname(coefs[treatment, "t value"]),
    df = stats::df.residual(x),
    n = stats::nobs(x),
    alpha = alpha,
    treatment = treatment
  )
}

#' @rdname crosswalk
#' @export
crosswalk.sens_results <- function(x, ..., alpha = 0.05) {
  if (!is.null(x$crosswalk)) return(x$crosswalk)
  rlang::abort(paste0(
    "This `sens_results` object has no crosswalk. Objects created by ",
    "`run_sensitivity()` from an `lm` fit include one; otherwise call ",
    "`crosswalk()` on the fitted model or on a t statistic."
  ))
}

.crosswalk_core <- function(t, df, n, alpha, treatment) {
  at   <- abs(t)
  # konfound convention: critical value with df degrees of freedom
  c_nu <- stats::qt(1 - alpha / 2, df)
  # sensemakr convention: critical value with df - 1 degrees of freedom
  c_nu1 <- stats::qt(1 - alpha / 2, df - 1)

  f   <- at / sqrt(df)
  rv  <- .rv_h(f)
  # inference RV: full sensemakr definition (zero / ordinary / extreme)
  g   <- c_nu1 / sqrt(df - 1)
  if (f <= g) {
    rv_alpha <- 0
    rv_alpha_branch <- "zero"
  } else if (f <= 1 / g) {
    rv_alpha <- .rv_h(f - g)
    rv_alpha_branch <- "ordinary"
  } else {
    rv_alpha <- (f^2 - g^2) / (1 + f^2)
    rv_alpha_branch <- "extreme"
  }

  r      <- t / sqrt(t^2 + df)
  r_crit <- c_nu / sqrt(c_nu^2 + df)
  itcv   <- (abs(r) - r_crit) / (1 - r_crit)

  rir_pct <- 100 * (1 - c_nu / at)
  rir_n   <- if (is.na(n)) NA_real_ else if (rir_pct > 0) n * rir_pct / 100 else 0

  rv_threshold <- c_nu1 * sqrt(df / (df - 1))
  band <- at > c_nu && at <= rv_threshold

  tab <- data.frame(
    statistic   = c("Partial correlation r", "Robustness Value (point)",
                    "Robustness Value (inference)", "Conditional ITCV",
                    "RIR (percent)"),
    value       = c(r, rv, rv_alpha, itcv, rir_pct),
    target      = c("effect size", "point estimate to zero",
                    "loss of significance", "loss of significance",
                    "loss of significance"),
    uses        = rep("|t| and df", 5L),
    stringsAsFactors = FALSE
  )

  structure(
    list(
      treatment = treatment, t = t, df = df, n = n, alpha = alpha,
      r = r, r_crit = r_crit, t_crit = c_nu, t_crit_rv = c_nu1,
      rv = rv, rv_alpha = rv_alpha, rv_alpha_branch = rv_alpha_branch,
      itcv = itcv,
      rir_pct = rir_pct, rir_n = rir_n,
      boundary_band = band, rv_alpha_threshold = rv_threshold,
      significant = at > c_nu,
      table = tab
    ),
    class = "cf_crosswalk"
  )
}

#' @export
print.cf_crosswalk <- function(x, digits = 4, ...) {
  cli::cli_h2("OLS crosswalk: statistics determined by |t| and df")
  lab <- if (!is.na(x$treatment)) paste0(" for '", x$treatment, "'") else ""
  cat(sprintf("  t%s = %s, residual df = %s, alpha = %s\n\n",
              lab, format(round(x$t, 4)), format(x$df), format(x$alpha)))
  cat(sprintf("  %-30s %10s   %s\n", "Statistic", "Value", "Target"))
  for (i in seq_len(nrow(x$table))) {
    v <- x$table$value[i]
    vs <- if (x$table$statistic[i] == "RIR (percent)") sprintf("%9.1f%%", v)
          else formatC(v, digits = digits, format = "f", width = 10)
    cat(sprintf("  %-30s %10s   %s\n", x$table$statistic[i], vs, x$table$target[i]))
  }
  if (!is.na(x$rir_n) && x$rir_n > 0) {
    cat(sprintf("\n  RIR as cases: about %s of %s observations would need to be replaced.\n",
                format(round(x$rir_n)), format(x$n)))
  } else if (is.na(x$rir_n) && x$rir_pct > 0) {
    cat("\n  RIR as cases: supply `n` to convert the percentage into a number of cases.\n")
  }
  if (identical(x$rv_alpha_branch, "extreme")) {
    cat("  Inference RV uses the extreme branch (f > 1/g), as in sensemakr.\n")
  }
  cat("\n")
  cli::cli_alert_info(paste0(
    "All five values are functions of the same |t| and df. Agreement among ",
    "them is largely fixed by construction and is not independent ",
    "corroboration."
  ))
  if (isTRUE(x$boundary_band)) {
    cli::cli_alert_warning(sprintf(paste0(
      "Boundary band: |t| lies between %.4f and %.4f, so ITCV and RIR are ",
      "positive while the inference Robustness Value is still zero. The two ",
      "conventions use different degrees of freedom in their critical values."),
      x$t_crit, x$rv_alpha_threshold))
  }
  if (!isTRUE(x$significant)) {
    cli::cli_alert_warning("The estimate is not significant at this alpha; ITCV and RIR then describe the change needed to reach significance.")
  }
  cli::cli_alert_info("E-values, Oster's delta and benchmark bounds use additional information and are outside this crosswalk.")
  invisible(x)
}

#' @export
as.data.frame.cf_crosswalk <- function(x, ...) {
  x$table
}

# Robustness value function h(x) = {sqrt(x^4 + 4x^2) - x^2} / 2, written in the
# numerically stable form used by sensemakr: 2 / (1 + sqrt(1 + 4 / x^2)).
.rv_h <- function(x) {
  if (x <= 0) return(0)
  2 / (1 + sqrt(1 + 4 / x^2))
}
