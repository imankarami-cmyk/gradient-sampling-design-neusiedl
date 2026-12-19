# 01_inspect.R - look at the data before modelling.
# Input : data/pixel_table.csv   (one row per pixel; you make it yourself, see data/README.md)
# Output: results/01_*.csv and printed summary

source("scripts/helpers.R")
dir.create("results", showWarnings = FALSE)
d <- read_pixels()

cat("Pixels:", nrow(d), " unique ids:", length(unique(d$pixel_id)), "\n")
cat("Missing values:", sum(is.na(d)), "\n")
cat("Elevation range (m):", round(range(d$elevation_m), 3), "\n")
cat("Observations per pixel (n_obs):\n"); print(summary(d$n_obs))

# Pixels and mean flood frequency per 10 cm band
band <- do.call(rbind, lapply(split(d, d$elev_bin), function(x)
  data.frame(elev_bin = x$elev_bin[1], pixels = nrow(x),
             mean_flood_freq = mean(x$ff), median_flood_freq = median(x$ff))))
cat("\nPer band:\n"); print(band, row.names = FALSE)
write.csv(band, "results/01_pixels_per_band.csv", row.names = FALSE)

# Pixels per area, and per area x band
area <- as.data.frame(table(area = d$area)); names(area)[2] <- "pixels"
cat("\nPer area:\n"); print(area, row.names = FALSE)
write.csv(area, "results/01_pixels_per_area.csv", row.names = FALSE)
write.csv(as.data.frame.matrix(table(d$area, d$elev_bin)), "results/01_area_by_band.csv")

# Pixels sitting exactly at the lowest elevation value (115.40 m). In the thesis data many pixels have
# this value; it looks like a floor value of the elevation model, not a real height.
floor_pix <- abs(d$elevation_m - 115.4) < 0.001
cat("\nPixels at exactly 115.40 m:", sum(floor_pix),
    " (mean flood freq", round(mean(d$ff[floor_pix]), 3), ")\n")

# Which designs are feasible? A design L x n needs L bands that each hold >= n pixels.
cat("\nBands with at least n pixels:\n")
feas <- data.frame(n = c(2, 3, 4, 5, 10, 20),
                   bands_available = sapply(c(2, 3, 4, 5, 10, 20), function(n) sum(band$pixels >= n)))
print(feas, row.names = FALSE)
write.csv(feas, "results/01_bands_available_by_n.csv", row.names = FALSE)
