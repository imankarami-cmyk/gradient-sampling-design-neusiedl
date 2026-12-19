# helpers.R - small functions used by all scripts.
# Run all scripts from the project root folder (the one that contains scripts/ and data/).

library(mgcv)   # ships with every standard R installation

# Centre elevation at 116 m so the quadratic term is numerically stable.
ELEV_CENTRE <- 116

read_pixels <- function(path = "data/pixel_table.csv") {
  d <- read.csv(path, stringsAsFactors = FALSE)
  stopifnot(all(c("pixel_id", "area", "elevation_m", "elev_bin", "n_obs", "n_flooded") %in% names(d)))
  d$e   <- d$elevation_m - ELEV_CENTRE      # centred elevation (m)
  d$ff  <- d$n_flooded / d$n_obs            # flood frequency = response
  d
}

# The three candidate models. Binomial family: proportion response, weights = n_obs.
# (This is the same as cbind(flooded, dry) and gives the same likelihood.)
fit_models <- function(d) {
  list(
    linear    = glm(ff ~ e,           family = binomial, weights = n_obs, data = d),
    quadratic = glm(ff ~ e + I(e^2),  family = binomial, weights = n_obs, data = d),
    gam       = gam(ff ~ s(e, k = 6), family = binomial, weights = n_obs, data = d, method = "ML")
  )
}
# k = 6 keeps the smooth modest: with a handful of sampled levels a large k cannot be estimated.

# AICc computed by hand: AICc = AIC + 2k(k+1)/(n-k-1)
#   k = number of estimated parameters (effective, for the GAM), n = number of pixels (sampling units).
aicc <- function(fit, n) {
  ll <- logLik(fit)
  k  <- attr(ll, "df")
  aic <- -2 * as.numeric(ll) + 2 * k
  if (n - k - 1 <= 0) return(NA_real_)       # too few units for this model
  aic + 2 * k * (k + 1) / (n - k - 1)
}

# Dispersion = Pearson chi-square / residual df. Close to 1 if the binomial variance is right.
dispersion <- function(fit) {
  sum(residuals(fit, type = "pearson")^2) / df.residual(fit)
}

# Quasi-AICc (QAICc): log-likelihood divided by a dispersion estimate c_hat, k counts c_hat as a parameter.
qaicc <- function(fit, n, c_hat) {
  ll <- logLik(fit); k <- attr(ll, "df") + 1
  if (n - k - 1 <= 0) return(NA_real_)
  -2 * as.numeric(ll) / c_hat + 2 * k + 2 * k * (k + 1) / (n - k - 1)
}

# Predicted flood frequency on a grid of elevations (m).
predict_curve <- function(fit, elev_m) {
  as.numeric(predict(fit, newdata = data.frame(e = elev_m - ELEV_CENTRE), type = "response"))
}
