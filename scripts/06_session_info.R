# 06_session_info.R - log R and package versions.
library(mgcv)
sink("session_info.txt"); print(sessionInfo()); cat("\nSeeds: 1000 + design number (script 03); 1000 + design number + 10000 x shift in cm (script 04)\n"); sink()
cat("Wrote session_info.txt\n")
