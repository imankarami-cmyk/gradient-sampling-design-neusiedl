# Data

The input file `data/pixel_table.csv` is **not included** in this repository. It is derived from my MSc thesis data
(Landsat time series, LiDAR elevation model from the Land Burgenland survey), and I have not checked whether the
LiDAR terms allow redistribution of pixel elevations.

## Format (one row per pixel, 596 rows in my run)

| column | meaning |
|---|---|
| pixel_id | pixel name |
| area | sampling area (6 areas around Lake Neusiedl) |
| elevation_m | LiDAR terrain elevation (m), 114.5-117.0 m range, here 115.37-117.00 m |
| elev_bin | 10 cm elevation band number (8 = 115.3-115.4 m ... 24 = 116.9-117.0 m) |
| n_obs | number of cloud-free Landsat observations 1984-2025 |
| n_flooded | observations classified as flooded by the thesis mNDWI+EVI model (probability >= 0.5607) |

`n_flooded` is a **satellite-model estimate**, not observed flooding.
It was made with `00_make_pixel_table.R` (not part of this repository; it needs the 316,000-row observation file).
