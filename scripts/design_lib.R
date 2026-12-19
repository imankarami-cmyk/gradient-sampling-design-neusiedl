# design_lib.R - the sampling-design engine used by 03_designs.R and 04_bias.R.
source("scripts/helpers.R")

N_DRAWS     <- 1000        # random samples per design and scenario
REF_VERSION <- "A_all_pixels"   # which reference curve from script 02 ("B_without_115.40" is the sensitivity version)
MODELS      <- c("linear", "quadratic", "gam")

# Designs: L levels x n replicates = N. Infeasible ones (not enough bands) are reported and skipped.
DESIGNS <- data.frame(
  L = c(15, 12, 10, 6, 5, 3,   15, 12, 10, 6),
  n = c( 4,  5,  6, 10, 12, 20,  8, 10, 12, 20))
DESIGNS$N <- DESIGNS$L * DESIGNS$n

# Read the reference curve (best all-pixel model) saved by script 02.
read_reference <- function() {
  r <- read.csv("results/02_reference_curve.csv")
  r <- r[r$version == REF_VERSION & r$is_reference, ]
  stopifnot(nrow(r) > 0)
  r[order(r$elevation_m), c("elevation_m", "fitted")]
}

# Levels = L bands evenly spread over the bands that hold at least n pixels.
choose_levels <- function(d, L, n) {
  cnt  <- table(d$elev_bin)
  cand <- sort(as.integer(names(cnt)[cnt >= n]))
  if (length(cand) < L) return(NULL)                     # design not feasible
  cand[round(seq(1, length(cand), length.out = L))]
}

# One random draw: pick n pixels at random in each chosen band.
draw_sample <- function(d, levels, n) {
  idx <- unlist(lapply(levels, function(b) {
    rows <- which(d$elev_bin == b)
    rows[sample.int(length(rows), n)]    # sample.int avoids the one-row trap of sample()
  }))
  idx
}

# Fit the 3 models on one sample and score them.
# s      = sampled rows (with 'e_rec' = RECORDED centred elevation, possibly shifted by the bias)
# rest   = all other pixels (with their TRUE elevation) -> error on unsampled pixels
score_draw <- function(s, rest, ref, n_units) {
  out <- list()
  fits <- tryCatch({
    f <- list(
      linear    = glm(ff ~ e_rec,          family = binomial, weights = n_obs, data = s),
      quadratic = glm(ff ~ e_rec + I(e_rec^2), family = binomial, weights = n_obs, data = s),
      gam       = gam(ff ~ s(e_rec, k = 6),    family = binomial, weights = n_obs, data = s, method = "ML"))
    f
  }, error = function(e) NULL, warning = function(w) suppressWarnings({
    list(
      linear    = glm(ff ~ e_rec,          family = binomial, weights = n_obs, data = s),
      quadratic = glm(ff ~ e_rec + I(e_rec^2), family = binomial, weights = n_obs, data = s),
      gam       = gam(ff ~ s(e_rec, k = 6),    family = binomial, weights = n_obs, data = s, method = "ML"))
  }))
  if (is.null(fits)) return(NULL)

  c_hat <- max(1, dispersion(fits$gam))
  a  <- sapply(fits, aicc,  n = n_units)
  qa <- sapply(fits, qaicc, n = n_units, c_hat = c_hat)
  if (all(is.na(a))) return(NULL)
  sel  <- names(which.min(a)); selq <- names(which.min(qa))

  grid_e <- data.frame(e_rec = ref$elevation_m - ELEV_CENTRE)
  rest_e <- data.frame(e_rec = rest$e)                    # TRUE elevation of unsampled pixels
  res <- c(selected_AICc = sel, selected_QAICc = selq)
  rm_grid <- rm_rest <- numeric(0)
  for (m in MODELS) {
    p_grid <- as.numeric(predict(fits[[m]], newdata = grid_e, type = "response"))
    p_rest <- as.numeric(predict(fits[[m]], newdata = rest_e, type = "response"))
    rm_grid[m] <- sqrt(mean((p_grid - ref$fitted)^2))     # (b) fitted curve vs reference curve
    rm_rest[m] <- sqrt(mean((p_rest - rest$ff)^2))        # (c) unsampled pixels: observed vs predicted
  }
  data.frame(t(res), t(setNames(rm_grid, paste0("rmse_curve_", MODELS))),
             t(setNames(rm_rest, paste0("rmse_unsampled_", MODELS))),
             rmse_curve_sel = rm_grid[sel], rmse_unsampled_sel = rm_rest[sel],
             rmse_curve_selQ = rm_grid[selq], rmse_unsampled_selQ = rm_rest[selq],
             c_hat = c_hat, stringsAsFactors = FALSE)
}

# Run all draws of one design in one bias scenario (shift_cm = 0 means no bias).
run_design <- function(d, ref, L, n, shift_cm, seed, ndraw = N_DRAWS, frac_biased = 0.30) {
  levels <- choose_levels(d, L, n)
  if (is.null(levels)) return(NULL)
  set.seed(seed)
  res <- vector("list", ndraw)
  for (i in seq_len(ndraw)) {
    idx <- draw_sample(d, levels, n)
    s   <- d[idx, ]
    s$e_rec <- s$e
    if (shift_cm > 0) {                                  # bias: shift RECORDED elevation of 30% of sampled pixels up
      b <- sample.int(nrow(s), round(frac_biased * nrow(s)))
      s$e_rec[b] <- s$e_rec[b] + shift_cm / 100
    }
    r <- score_draw(s, d[-idx, ], ref, n_units = nrow(s))
    if (!is.null(r)) res[[i]] <- cbind(draw = i, r)
  }
  out <- do.call(rbind, res)
  out$design <- paste0(L, "x", n); out$L <- L; out$n <- n; out$N <- L * n
  out$bias_cm <- shift_cm; out$levels <- paste(levels, collapse = " ")
  out
}

# Summary: median and interquartile range of the error, and how often each model is chosen.
summarise_draws <- function(x) {
  do.call(rbind, lapply(split(x, list(x$design, x$bias_cm), drop = TRUE), function(g) {
    q <- function(v) quantile(v, c(0.25, 0.5, 0.75), na.rm = TRUE)
    qc <- q(g$rmse_curve_sel); qu <- q(g$rmse_unsampled_sel)
    data.frame(design = g$design[1], L = g$L[1], n = g$n[1], N = g$N[1], bias_cm = g$bias_cm[1],
               draws = nrow(g),
               curve_q25 = qc[1], curve_median = qc[2], curve_q75 = qc[3],
               unsampled_q25 = qu[1], unsampled_median = qu[2], unsampled_q75 = qu[3],
               share_linear = mean(g$selected_AICc == "linear"),
               share_quadratic = mean(g$selected_AICc == "quadratic"),
               share_gam = mean(g$selected_AICc == "gam"),
               share_gam_QAICc = mean(g$selected_QAICc == "gam"), row.names = NULL)
  }))
}
