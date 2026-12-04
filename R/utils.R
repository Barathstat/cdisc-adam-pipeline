# R/utils.R
# Helpers that write files and return their paths (for targets format = "file")

save_adam <- function(adsl, adae, adtte, dir = "output/adam") {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  paths <- file.path(dir, c("adsl.rds", "adae.rds", "adtte.rds"))
  saveRDS(adsl,  paths[1])
  saveRDS(adae,  paths[2])
  saveRDS(adtte, paths[3])
  paths
}

save_km <- function(km_plot, path = "output/tlf/f_km_ttde.png") {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  ggsave(path, ggsurvfit_build(km_plot), width = 9, height = 6, dpi = 300)
  path
}