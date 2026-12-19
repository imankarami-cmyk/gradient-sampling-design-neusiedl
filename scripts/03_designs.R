# 03_designs.R - compare designs (L levels x n replicates) WITHOUT bias, N = 60 and N = 120.
# Input : data/pixel_table.csv, results/02_reference_curve.csv
# Output: results/03_draws_nobias.csv, results/03_summary_nobias.csv, results/03_feasibility.csv

source("scripts/design_lib.R")
d   <- read_pixels()
ref <- read_reference()

# Sanity check: a "design" that uses ALL pixels must reproduce the reference curve exactly.
all_fit <- fit_models(d)
best <- read.csv("results/02_model_comparison.csv"); best <- best[best$version == REF_VERSION & best$best_AICc, "model"]
chk <- sqrt(mean((predict_curve(all_fit[[best]], ref$elevation_m) - ref$fitted)^2))
cat("Sanity check: RMSE between all-pixel refit and stored reference curve =", signif(chk, 3), "(must be ~0)\n")
stopifnot(chk < 1e-6)

# Which designs are feasible?
feas <- DESIGNS
feas$feasible <- mapply(function(L, n) !is.null(choose_levels(d, L, n)), feas$L, feas$n)
feas$levels   <- mapply(function(L, n) { l <- choose_levels(d, L, n); if (is.null(l)) "" else paste(l, collapse = " ") }, feas$L, feas$n)
print(feas, row.names = FALSE)
write.csv(feas, "results/03_feasibility.csv", row.names = FALSE)

# Run
runs <- list()
for (i in seq_len(nrow(feas))) {
  if (!feas$feasible[i]) next
  cat("Running", feas$L[i], "x", feas$n[i], "...\n")
  runs[[i]] <- run_design(d, ref, feas$L[i], feas$n[i], shift_cm = 0, seed = 1000 + i)
}
draws <- do.call(rbind, runs)
write.csv(draws, "results/03_draws_nobias.csv", row.names = FALSE)
sm <- summarise_draws(draws)
write.csv(sm, "results/03_summary_nobias.csv", row.names = FALSE)
print(sm[order(sm$N, sm$L), c("design", "N", "curve_q25", "curve_median", "curve_q75", "unsampled_median", "share_gam")], row.names = FALSE)
