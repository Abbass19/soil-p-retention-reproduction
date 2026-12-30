library(data.table)
library(ggplot2)
library(quantregForest)
library(rsample)      # data splitting 
library(Metrics)
library(ie2misc)    # For Nash Sutcliffe function
library(VeryLargeIntegers)
library(here)

theme_set(theme_bw())
set.seed(1)                                   # ADDED: the original has no seed
pdf(here("results/step2/plots.pdf"))          # ADDED: plot file

filenameP <- here("data/PRet_Original_data.csv")
PRetention <- as.data.frame(fread(filenameP, header=TRUE))

PRetention <- as.data.frame(PRetention)
PRetention$UID <- 1:dim(PRetention)[1]


VarsWanted <- c( "Temp","Rainfall","GMTEDElevation","GMTEDSlopePercent","P_retention" ,
                   "bdod_0_15","sand_0_15","silt_0_15","clay_0_15","ph_0_15","soc_0_15",
                   "nitrogen_0_15","stp_0_20cmAvg","wv_0_15","cec_0_15", "CONTINENT",
                   "Runoff","Cropland_GFSAD30","MOD44BTree","MOD44BNonVeg","MOD44BShrub","MOD44BNonTree",
                   "WRB_Group","PopDensity","ParentMaterial","UP_AREA","Income_cla","WWFBiomes","UID","Lat","Long","LandUse")  #  # "EVI_PCAG84","NDVI_PCAG84",

PRetentionV<-as.data.frame(PRetention[,VarsWanted])

PRetentionV <- PRetentionV[which(complete.cases(PRetentionV)),]
PRet <- PRetentionV$P_retention
PRetln <- log(PRetentionV$P_retention+0.1)
PRetentionV$P_retention <- NULL
qrfPredsPRet <-as.data.frame(PRetentionV)
qrfPredsPRet$Lat <- NULL
qrfPredsPRet$Long <- NULL
qrfPredsPRet$CONTINENT <- NULL
qrfPredsPRet$UID <- NULL

qrf1 <- quantregForest(qrfPredsPRet,PRet, nthreads=1, keep.inbag=FALSE, ntree=150)
qrf1rf <- qrf1
class(qrf1rf) <- "randomForest"
qrf1rf

varImpPlot(qrf1rf, sort = T, main = "Variable Importance")

 plot(qrf1rf)
PRetentionV$P_retention <- PRet
predPRet <- predict(qrf1rf, PRetentionV, predict.all = T)
PRetentionV$predictedPRet <- predPRet$aggregate
PRetentionV$residualsPRet <- PRetentionV$P_retention - PRetentionV$predictedPRet    #  

 ggplot(PRetentionV, aes(y=predictedPRet,x=P_retention)) + geom_point(alpha=0.1) + geom_abline()

n <- dim(PRetentionV)[1]
meanobsPRet <- mean(PRetentionV$P_retention)
ctrdobsPRet <- PRetentionV$P_retention - meanobsPRet
 psi1PRet <- mean(PRetentionV$residualsPRet*PRetentionV$residualsPRet)
 sigma21PRet <- 1/n * var((PRetentionV$P_retention - PRetentionV$predictedPRet)^2) 
 c(psi1PRet - 1.96 * sqrt(sigma21PRet), psi1PRet, psi1PRet + 1.96 * sqrt(sigma21PRet))
  NSPRet <- 1-sum(PRetentionV$residualsPRet*PRetentionV$residualsPRet)/sum(ctrdobsPRet*ctrdobsPRet)
 
print(paste0('MAE: ' , mae(PRetentionV$P_retention,PRetentionV$predictedPRet) ))
print(paste0('MSE: ' ,caret::postResample(PRetentionV$predictedPRet , PRetentionV$P_retention)['RMSE']^2 ))
print(paste0('R2: ' ,caret::postResample(PRetentionV$predictedPRet, PRetentionV$P_retention)['Rsquared'] ))
print(paste0('Nash-Sutcliffe: ',NSPRet))

write.csv(PRetentionV, here("results/step2/Pretention_data_Residuals_ours.csv"), row.names=FALSE)


qrf_split <- initial_split(PRetentionV, CONTINENT, prop=0.7)

train_data <- training(qrf_split)
test_data <- testing(qrf_split)
table(PRetentionV$CONTINENT)
table(train_data$CONTINENT)
ggplot(train_data, aes(x=Long, y=Lat, colour=CONTINENT)) + geom_point(alpha = 0.1) + ggtitle("Training data")
table(test_data$Group)
ggplot(test_data, aes(x=Long, y=Lat, colour=CONTINENT)) + geom_point(alpha = 0.1) + ggtitle("Testing data")

names(PRetentionV)
names(train_data)
names(test_data)
rfVarsWanted <- c( "Temp","Rainfall","GMTEDElevation","GMTEDSlopePercent",
                   "bdod_0_15","sand_0_15","silt_0_15","clay_0_15","ph_0_15","soc_0_15",
                   "nitrogen_0_15","stp_0_20cmAvg","wv_0_15","cec_0_15", 
                   "Runoff","Cropland_GFSAD30","MOD44BTree","MOD44BNonVeg","MOD44BShrub","MOD44BNonTree",
                   "WRB_Group","PopDensity","ParentMaterial","UP_AREA","Income_cla","WWFBiomes","LandUse") # "EVI_PCAG84","NDVI_PCAG84",
train_dataPRet <- train_data$P_retention
train_dataLnPRet <- log(train_dataPRet+0.1)
train_dataVars <- train_data[,rfVarsWanted]
test_dataPRet <- test_data$P_retention
test_dataLnPRet <- log(test_dataPRet+0.1)
test_dataVars <- test_data[,rfVarsWanted]

names(train_dataVars)
 qrftrain <- quantregForest(train_dataVars,train_dataPRet, nthreads=1, keep.inbag=FALSE, ntree=150)
 qrftrainrf <- qrftrain
 class(qrftrainrf) <- "randomForest"
 plot(qrftrainrf)
 
 varImpPlot(qrftrainrf, sort = T, main = "Variable Importance")

 predPRetTest <- NULL
 predPRetTest <- as.data.frame(predict(qrftrain, test_dataVars, predict.all = T))
 test_data$Aggregate <- predPRetTest$"quantile= 0.5"

 ggplot(test_data, aes(y=Aggregate,x=P_retention)) + geom_point(alpha=0.1) + geom_abline()
 plot(qrftrainrf)
 
n <- dim(test_data)[1]
test_data$PRetTest_Residuals <- test_data$P_retention - test_data$Aggregate
meanobsPRetTest <- mean(test_data$P_retention)
ctrdobsPRetTest <- test_data$P_retention - meanobsPRetTest
NSPRet <- 1-sum(test_data$PRetTest_Residuals*test_data$PRetTest_Residuals)/sum(ctrdobsPRetTest*ctrdobsPRetTest)
psi1PRetTest <- mean((test_data$P_retention - test_data$Aggregate)^2)
 sigma21PRetTest <- 1/n * var((test_data$P_retention - test_data$Aggregate)^2) 

 c(psi1PRetTest - 1.96 * sqrt(sigma21PRetTest), psi1PRetTest, psi1PRetTest + 1.96 * sqrt(sigma21PRetTest))

 NSPRetTest <- 1-sum(test_data$PRetTest_Residuals*test_data$PRetTest_Residuals)/sum(ctrdobsPRetTest*ctrdobsPRetTest)
 print(paste0('MAE: ' , mae( test_data$P_retention,test_data$Aggregate) ))
 print(paste0('MSE: ' ,caret::postResample(test_data$Aggregate ,  test_data$P_retention)['RMSE']^2 ))
 print(paste0('R2: ' ,caret::postResample(test_data$Aggregate ,  test_data$P_retention)['Rsquared'] ))
 print(paste0('Nash Sutcliffe: ' ,NSPRetTest))
 print(paste0('Nash Sutcliffe: ' ,vnse(test_data$Aggregate,test_data$P_retention)))



