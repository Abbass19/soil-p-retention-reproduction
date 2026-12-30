# Step 1: download the needed files of Figshare item 28612607 and check their MD5 sums.
# Run from the project root: Rscript code/01_download_data.R
files <- data.frame(
  id   = c("60431573", "60431609", "63943794"),
  dest = c("original_code/PRet_For_Paper.R",
           "data/Pretention_data_Residuals.csv",
           "data/Final_Data_Fits.xlsx"),
  md5  = c("e46692ef6202f2ea03f138bbf3a280d0",
           "7941ad4bfe503eda9194fc561c461f21",
           "2010a2fc4ed84ce90f2db8516a9a6887"))

options(timeout = 600)
for (i in seq_len(nrow(files))) {
  f <- files[i, ]
  if (!file.exists(f$dest) || tools::md5sum(f$dest) != f$md5) {
    dir.create(dirname(f$dest), showWarnings = FALSE, recursive = TRUE)
    download.file(paste0("https://ndownloader.figshare.com/files/", f$id), f$dest, mode = "wb")
  }
  if (tools::md5sum(f$dest) != f$md5) stop("MD5 mismatch: ", f$dest)
  cat("OK ", f$dest, "\n")
}
