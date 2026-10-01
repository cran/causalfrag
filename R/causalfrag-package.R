#' causalfrag: Cross-Framework Sensitivity Analysis with an OLS Crosswalk
#'
#' @description
#' \pkg{causalfrag} runs, classifies, interprets and reports sensitivity
#' analyses for unmeasured confounding across several frameworks.
#'
#' Its central reporting tool is [crosswalk()]. Under ordinary least squares
#' with model-based standard errors, the point and inference Robustness
#' Values, the conditional ITCV and RIR are all functions of the focal
#' \eqn{|t|} and residual degrees of freedom, so their agreement is largely
#' fixed by construction. `crosswalk()` reports them together with that
#' dependence made explicit, and flags the narrow boundary band in which ITCV
#' and RIR are positive while the inference Robustness Value is still zero.
#'
#' @section Main workflow:
#' ```r
#' fit <- lm(outcome ~ treatment + covariates, data = mydata)
#' crosswalk(fit, treatment = "treatment")       # shared-information audit
#' res <- run_sensitivity(fit, treatment = "treatment", data = mydata)
#' res <- flag_fragility(res)                    # per-framework classification
#' print(res)
#' generate_report(res)
#' ```
#'
#' @section Deprecated:
#' The Causal Fragility Index ([compute_cfi()] and related functions) is
#' deprecated as of version 0.2.0. It averaged statistics that, under OLS,
#' share the same test information. `sens_report()` was renamed
#' [fragility_report()] to avoid masking `confoundvis::sens_report()`.
#'
#' @section Supported sensitivity frameworks:
#' \itemize{
#'   \item \strong{sensemakr}: Cinelli & Hazlett (2020) partial R-squared approach
#'   \item \strong{EValue}: VanderWeele & Ding (2017) E-value metrics
#'   \item \strong{konfound}: Frank (2000) Impact Threshold (ITCV)
#'   \item \strong{rbounds}: Rosenbaum (2002) bounds for matched designs
#' }
#'
#' @section Relationship to confoundvis:
#' \pkg{confoundvis} provides visualization tools for sensitivity analysis.
#' \pkg{causalfrag} provides the multi-framework runner, the crosswalk,
#' per-framework classification and reporting, and can use \pkg{confoundvis}
#' graphics.
#'
#' @references
#' Frank, K. A. (2000). Impact of a confounding variable on the inference of
#' a regression coefficient. \emph{Sociological Methods & Research}, 29(2),
#' 147--194. \doi{10.1177/0049124100029002001}
#'
#' Cinelli, C., & Hazlett, C. (2020). Making sense of sensitivity: Extending
#' omitted variable bias. \emph{Journal of the Royal Statistical Society:
#' Series B}, 82(1), 39--67. \doi{10.1111/rssb.12348}
#'
#' VanderWeele, T. J., & Ding, P. (2017). Sensitivity analysis in
#' observational research: Introducing the E-value. \emph{Annals of Internal
#' Medicine}, 167(4), 268--274. \doi{10.7326/M16-2607}
#'
#' @author Subir Hait \email{haitsubi@@msu.edu}
#'
#' @docType package
#' @name causalfrag-package
#' @aliases causalfrag
"_PACKAGE"

utils::globalVariables(c("."))

#' @importFrom cli cli_alert_info cli_alert_success cli_alert_warning
#' @importFrom cli cli_alert_danger cli_h1 cli_h2
#' @importFrom rlang abort warn inform check_installed
#' @importFrom glue glue
#' @importFrom jsonlite toJSON fromJSON
NULL
