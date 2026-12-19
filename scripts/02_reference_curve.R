# 02_reference_curve.R - fit the three candidate models on ALL pixels and pick the "reference curve".
# The reference curve is only the best all-pixel fit. It is a reference, NOT the truth.
# Input : data/pixel_table.csv
# Output: results/02_model_comparison.csv, results/02_reference_curve.csv, results/02_reference_curve.png

source("scripts/helpers.R")
dir.create("results", showWarnings = FALSE)
d <- read_pixels()

# Two versions: A = all pixels (main), B = without the pixels sitting exactly at 115.40 m
# (a sensitivity check, because 115.40 m looks like a floor value of the elevation model).
versions <- list(A_all_pixels = d,
                 B_without_115.40 = d[abs(d$elevation_m - 115.4) >= 0.001, ])

comp <- list(); curves <- list(); GRID <- seq(min(d$elevation_m), max(d$elevation_m), length.out = 200)

for (v in names(versions)) {
  dv <- versions[[v]]; n <- nrow(dv)
  fits <- fit_models(dv)
  # Dispersion estimated from the most flexible model (GAM)
  c_hat <- max(1, dispersion(fits$gam))
  tab <- data.frame(
    version = v, model = names(fits), n_pixels = n,
    k = sapply(fits, function(f) attr(logLik(f), "df")),
    logLik = sapply(fits, function(f) as.numeric(logLik(f))),
    AICc = sapply(fits, aicc, n = n),
    QAICc = sapply(fits, qaicc, n = n, c_hat = c_hat),
    dispersion = sapply(fits, dispersion))
  tab$delta_AICc  <- tab$AICc - min(tab$AICc)
  tab$delta_QAICc <- tab$QAICc - min(tab$QAICc)
  tab$best_AICc   <- tab$AICc == min(tab$AICc)
  comp[[v]] <- tab
  best <- tab$model[which.min(tab$AICc)]
  cat("\n==", v, "(n =", n, ") best by AICc:", best, "| c_hat =", round(c_hat, 1), "\n")
  print(tab[, c("model", "k", "AICc", "delta_AICc", "delta_QAICc", "dispersion")], row.names = FALSE)
  for (m in names(fits))
    curves[[paste(v, m)]] <- data.frame(version = v, model = m, elevation_m = GRID,
                                        fitted = predict_curve(fits[[m]], GRID), is_reference = (m == best))
}
comp   <- do.call(rbind, comp);   write.csv(comp, "results/02_model_comparison.csv", row.names = FALSE)
curves <- do.call(rbind, curves); write.csv(curves, "results/02_reference_curve.csv", row.names = FALSE)

# Figure: observed flood frequency of every pixel + the three fitted curves (version A)
png("results/02_reference_curve.png", width = 2100, height = 1400, res = 300)
plot(d$elevation_m, d$ff, pch = 16, col = rgb(0, 0, 0, 0.25), cex = 0.6,
     xlab = "Elevation (m)", ylab = "Flood frequency (n_flooded / n_obs)",
     main = "All-pixel fits (version A)")
cols <- c(linear = "grey40", quadratic = "darkorange", gam = "steelblue")
for (m in names(cols)) {
  cc <- curves[curves$version == "A_all_pixels" & curves$model == m, ]
  lines(cc$elevation_m, cc$fitted, col = cols[m], lwd = if (cc$is_reference[1]) 3 else 1.5)
}
legend("topright", legend = names(cols), col = cols, lwd = 2, bty = "n")
dev.off()
