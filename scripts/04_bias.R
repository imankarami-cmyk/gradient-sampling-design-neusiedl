# 04_bias.R - repeat the designs with a systematic elevation error.
# In every draw, the RECORDED elevation of a random 30% of the sampled pixels is shifted UP by 5, 10 or 15 cm
# (mimics the upward bias of LiDAR under dense reed documented in the thesis).
# Models are fitted on the shifted elevations; scoring uses the TRUE elevations (reference curve and unsampled pixels).
# The 0 cm scenario comes from script 03.
# Input : data/pixel_table.csv, results/02_reference_curve.csv, results/03_draws_nobias.csv
# Output: results/04_draws_all.csv, results/04_summary_all.csv, results/04_rank_by_scenario.csv

source("scripts/design_lib.R")
d   <- read_pixels()
ref <- read_reference()
feas <- read.csv("results/03_feasibility.csv"); feas <- feas[feas$feasible, ]

runs <- list(read.csv("results/03_draws_nobias.csv"))     # bias 0 from script 03
for (shift in c(5, 10, 15)) {
  for (i in seq_len(nrow(feas))) {
    cat("bias", shift, "cm - design", feas$L[i], "x", feas$n[i], "\n")
    # Same seed per design as in script 03 (+ shift), so the scenarios are comparable but not identical draws.
    runs[[length(runs) + 1]] <- run_design(d, ref, feas$L[i], feas$n[i], shift_cm = shift,
                                           seed = 1000 + as.integer(rownames(feas)[i]) + 10000 * shift)
  }
}
draws <- do.call(rbind, runs)
write.csv(draws, "results/04_draws_all.csv", row.names = FALSE)
sm <- summarise_draws(draws)
write.csv(sm, "results/04_summary_all.csv", row.names = FALSE)

# Ranking of designs (median error of the fitted curve vs reference) within each N and bias scenario
rk <- do.call(rbind, lapply(split(sm, list(sm$N, sm$bias_cm)), function(g) {
  g$rank_curve <- rank(g$curve_median, ties.method = "min"); g }))
write.csv(rk, "results/04_rank_by_scenario.csv", row.names = FALSE)
w <- reshape(rk[, c("design", "N", "bias_cm", "curve_median")], idvar = c("design", "N"),
             timevar = "bias_cm", direction = "wide")
w <- w[order(w$N, w[["curve_median.0"]]), ]
cat("\nMedian error vs reference curve (rows = design, columns = bias in cm):\n"); print(w, row.names = FALSE)
