# Step 2: rebuild PRet_Original_data.csv (not published) from sheet "Original_Data"
# of Final_Data_Fits.xlsx, and check it against Pretention_data_Residuals.csv.
library(data.table)
o <- as.data.frame(readxl::read_excel("data/Final_Data_Fits.xlsx", sheet = "Original_Data",
                                      guess_max = 50000, .name_repair = "minimal", na = c("", "NA")))
o <- o[, 1:42]                    # drop the monthly climate columns and the pasted fit results
txt <- sapply(o, is.character)    # blank text cells stay empty strings, as in the published CSV
o[txt] <- lapply(o[txt], function(v) { v[is.na(v)] <- ""; v })
fwrite(o, "data/PRet_Original_data.csv")

p <- fread("data/Pretention_data_Residuals.csv", data.table = FALSE)
r <- fread("data/PRet_Original_data.csv", data.table = FALSE)
v <- setdiff(names(p), c("predictedPRet", "residualsPRet"))
r <- r[complete.cases(r[, v]), v]
stopifnot(nrow(r) == nrow(p), identical(r$UID, p$UID))
for (k in v) stopifnot(isTRUE(all.equal(r[[k]], p[[k]], check.attributes = FALSE)))
cat("Rebuilt input:", nrow(o), "rows;", nrow(r), "complete rows, all", length(v),
    "columns equal to the published CSV\n")
