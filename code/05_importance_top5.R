# Step 6: importance of the full-data QRF (as in Fig. 3) and the top-5-predictor experiment.
source("code/common.R")
y <- d$P_retention
p <- read.csv("code/paper_fig3.csv")
set.seed(1)
m <- randomForest::randomForest(d[XV], y, ntree = 150, importance = TRUE)
i <- randomForest::importance(m)
imp <- data.frame(predictor = XV, label = p$label[match(XV, p$predictor)], paper_rank = p$paper_rank[match(XV, p$predictor)],
                  paper_relative = p$paper_relative[match(XV, p$predictor)],
                  perm_IncMSE = i[XV, "%IncMSE"], IncNodePurity = i[XV, "IncNodePurity"])
imp$label[is.na(imp$label)] <- "Land use (not in Fig. 3)"
imp$rank_perm <- rank(-imp$perm_IncMSE); imp$rank_purity <- rank(-imp$IncNodePurity)
imp <- imp[order(imp$rank_perm), ]
write.csv(imp, "results/importance.csv", row.names = FALSE)
k <- !is.na(imp$paper_rank)
rho <- c(perm = cor(imp$paper_rank[k], imp$rank_perm[k], method = "spearman"),
         purity = cor(imp$paper_rank[k], imp$rank_purity[k], method = "spearman"))
paper5 <- imp$predictor[which(imp$paper_rank <= 5)]
top <- function(r) imp$predictor[imp[[r]] <= 5]
write.csv(data.frame(measure = c("permutation (%IncMSE)", "node purity"), spearman_with_fig3 = rho,
  shared_top5 = c(length(intersect(paper5, top("rank_perm"))), length(intersect(paper5, top("rank_purity")))),
  our_top5 = c(paste(top("rank_perm"), collapse = "; "), paste(imp$predictor[order(imp$rank_purity)][1:5], collapse = "; "))),
  "results/importance_agreement.csv", row.names = FALSE)
print(read.csv("results/importance_agreement.csv")); print(imp[, c("label", "paper_rank", "rank_perm", "rank_purity")], row.names = FALSE)
sub <- function(v) function(tr, te) qrf(d[tr, v], y[tr], d[te, v])
run_all(list("All 27 predictors" = sub(XV), "Paper's top 5" = sub(paper5),
             "Our top 5 (permutation)" = sub(top("rank_perm")), "Our top 5 (node purity)" = sub(top("rank_purity"))),
        "results/runs/top5.csv")
