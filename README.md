# Many levels or many replicates? A small sampling-design exercise on a flooding gradient

**I ran, checked, and interpreted all results.**

## Summary
With 60 pixels, designs with 12–15 elevation levels recovered the flooding–elevation curve with lower error (median RMSE about 0.06) than designs with 10 or fewer levels (about 0.10). But the step is mostly caused by one elevation band where 43 pixels sit at 115.40 m, so this exercise cannot separate "more levels" from "includes that band." A simulated upward elevation bias of 5–15 cm changed the errors little. Error on unsampled pixels (0.23–0.26) was larger than curve error in every design, because pixel-to-pixel scatter dominates

## Question
Along a gradient, with a fixed number N of sampling units, is it better to use many gradient levels with few
replicates, or few levels with many replicates? Does the answer change when part of the gradient measurements
carry a systematic error? Small exploration, inspired by Schweiger et al. (2016), *Methods in Ecology and Evolution*.
It is **not** a replication, and no numbers from that paper are used.

## Data
596 pixels from my thesis (reed wetland, Lake Neusiedl; six sampling areas), elevation 115.37-116.999 m in 17 ten-cm bands.
Response = flood frequency = `n_flooded / n_obs` (about 527 Landsat observations per pixel, 1984-2025).
`n_flooded` comes from my satellite model, so the response is a **model estimate of flooding, not observed truth**.
Data are not included (see `data/README.md`). 4 of the 600 sampled pixels had no observations and are missing.

## Method
1. `01_inspect.R`: data checks, pixels per band and area, feasible designs.
2. `02_reference_curve.R`: three binomial models of flood frequency on elevation, weights = n_obs: linear logistic,
   quadratic logistic, GAM (`mgcv`, `s(e, k = 6)`, ML). AICc computed by hand (n = number of pixels). The best AICc model on all
   pixels is the **reference curve** (a reference, not the truth). A quasi-likelihood QAICc is reported next to it.
3. `03_designs.R`: designs of L levels x n replicates = N (N = 60 and 120). Levels = L evenly spaced bands among the bands with
   at least n pixels; replicates = n random pixels per band. 1000 random draws per design. Per draw: all three models fitted,
   model chosen by AICc, error = RMSE between fitted and reference curve over an elevation grid (200 points), and RMSE of
   predicted vs observed flood frequency on the unsampled pixels. Sanity check: the all-pixel refit reproduces the reference (RMSE 2e-13).
4. `04_bias.R`: in each draw the recorded elevation of a random 30% of the sampled pixels is shifted up by 5, 10 or 15 cm.
   Models are fitted on recorded elevations; scoring uses true elevations.
5. `05_figure.R`, `06_session_info.R`: figure, summary table, versions.

Run from the project folder: `Rscript scripts/01_inspect.R`, then 02 ... 06. About 5 minutes in total.

## Results (my run; files in `results/`)
- **Reference curve:** GAM (AICc), flood frequency falls steeply from about 0.7 at 115.4 m to about 0.2 at 115.9 m, then stays
  near 0.13-0.20 up to 117 m. Dispersion is about 140 (binomial would be 1): pixels at the same elevation differ a lot.
- **Error vs reference (median RMSE, no bias):** 15x4 0.061, 12x5 0.057, 10x6 0.095, 6x10 0.096, 5x12 0.100, 3x20 0.101 (N = 60);
  15x8 0.047, 12x10 0.044, 10x12 0.087, 6x20 0.091 (N = 120). More levels gave lower error, with a **step between 10 and 12 levels**.
- **The step is mostly a design artefact.** The 12- and 15-level designs include band 9, the band where 43 pixels sit exactly at
  115.40 m (likely a floor value of the elevation model; mean flood frequency 0.91). The designs with 10 or fewer levels skip it.
  So this exercise cannot separate "more levels" from "includes band 9".
- **Bias:** median errors changed by at most about 0.005 for most designs (5-15 cm). The exception is 3x20 at 5 cm (0.101 to 0.129),
  not monotone in the shift, so probably Monte Carlo noise. I cannot say that bias changes the ranking of designs.
- **Error on unsampled pixels** was 0.23-0.26 in every design, far larger than the curve error: it is dominated by pixel-to-pixel
  scatter that elevation does not explain. Designs differ little here.
- **Model choice:** AICc picked the GAM in at least 99% of draws; QAICc almost never did. Because of the strong overdispersion,
  AICc is overconfident and prefers the most flexible model.

## Limitations
Reference curve = all-pixel fit only; sampled pixels are part of the reference data (partly circular). Pixels are spatially
correlated and come from six areas of one lake; areas differ and are ignored by the models. One band system; one gradient
(flooding, not plants); response is model-derived; the elevation floor at 115.40 m; the bias is simulated by a fixed upward shift.
No general claims about ecology.

## Files
`scripts/`, `results/` (tables as CSV, figure as PNG), `session_info.txt`, `data/README.md`. Seeds are fixed.
