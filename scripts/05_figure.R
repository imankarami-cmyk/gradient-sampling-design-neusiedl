# 05_figure.R - main figure and summary table.
# Figure: error (median and interquartile range) against number of levels, one panel per bias scenario,
#         one line per N (60 and 120). Error = RMSE between the fitted curve and the reference curve.
# Input : results/04_summary_all.csv
# Output: results/05_main_figure.png (300 dpi), results/05_summary_table.csv

sm <- read.csv("results/04_summary_all.csv")
sm <- sm[order(sm$N, sm$bias_cm, sm$L), ]

# Summary table (rounded)
tab <- sm[, c("N", "design", "L", "n", "bias_cm", "curve_median", "curve_q25", "curve_q75",
              "unsampled_median", "share_gam", "share_gam_QAICc")]
tab[, 6:11] <- round(tab[, 6:11], 3)
write.csv(tab, "results/05_summary_table.csv", row.names = FALSE)

png("results/05_main_figure.png", width = 3000, height = 1000, res = 300)
par(mfrow = c(1, 4), mar = c(4, 4, 3, 0.5), oma = c(0, 0, 0, 0))
ylim <- c(0, max(sm$curve_q75) * 1.05)
cols <- c("60" = "steelblue", "120" = "darkorange")
for (b in sort(unique(sm$bias_cm))) {
  plot(NA, xlim = c(2, 16), ylim = ylim, xlab = "Number of levels (L)",
       ylab = if (b == 0) "Error vs reference curve (RMSE)" else "",
       main = paste0("Bias: ", b, " cm"), las = 1)
  for (N in c(60, 120)) {
    g <- sm[sm$bias_cm == b & sm$N == N, ]
    off <- if (N == 60) -0.12 else 0.12
    arrows(g$L + off, g$curve_q25, g$L + off, g$curve_q75, angle = 90, code = 3, length = 0.03, col = cols[as.character(N)])
    lines(g$L + off, g$curve_median, col = cols[as.character(N)], lwd = 2)
    points(g$L + off, g$curve_median, pch = 16, col = cols[as.character(N)])
  }
  if (b == 0) legend("topright", legend = c("N = 60", "N = 120"), col = cols, lwd = 2, pch = 16, bty = "n")
}
dev.off()
cat("Saved figure and table.\n")
