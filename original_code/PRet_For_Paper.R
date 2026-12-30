library(data.table)
library(ggplot2)
library(quantregForest)
library(rsample)      # data splitting 
library(Metrics)
library(ie2misc)    # For Nash Sutcliffe function
library(VeryLargeIntegers)
library(here)

theme_set(theme_bw())

filenameP <- here("PRet_Original_data.csv")
PRetention <- as.data.frame(fread(filenameP, header=TRUE))

PRetention <- as.data.frame(PRetention)
PRetention$UID <- 1:dim(PRetention)[1]

filenameSTP <- here("NewDataOct20/Global10k2Points.csv")
STP10kV2 <- fread(file=filenameSTP,  header=TRUE)  # nrows=10,
STP10kV2 <- as.data.frame(STP10kV2)

STP10kV2$Plants_AGB_Means <- NULL
STP10kV2$UID <- 1:dim(STP10kV2)[1]
STP10kV2All <- STP10kV2
STP10kV2a <- STP10kV2[which(complete.cases(STP10kV2)),]

STP10kV2$NDVI_PCA <- NULL
STP10kV2$EVI_PCA <- NULL
STP10kV2$SoilGridsInt <- NULL
STP10kV2$ParentMaterial_GLIM <- NULL
STP10kV2 <- STP10kV2[which(complete.cases(STP10kV2)),]

summary(STP10kV2)
STP10kV2All <- NULL
STP10kV2a <- NULL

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

write.csv(PRetentionV, here("Pretention_data_Residuals.csv"), row.names=FALSE)

names(STP10kV2)
STP10kV2$ParentMaterial <- STP10kV2$Parent_Material
STP10kV2$UP_AREA <- STP10kV2$UP_AREA_1
STP10kV2$Income_cla <- STP10kV2$Income_class

Varskeep10k <- c("Temp","Rainfall","GMTEDElevation","GMTEDSlopePercent","bdod_0_15","sand_0_15","silt_0_15","clay_0_15",
                 "ph_0_15","soc_0_15","nitrogen_0_15","stp_0_20cmAvg","wv_0_15","cec_0_15","Runoff","PopDensity",
                 "Cropland_GFSAD30","MOD44BTree","MOD44BNonVeg","MOD44BShrub","MOD44BNonTree","WRB_Group","ParentMaterial",
                 "UP_AREA","Income_cla","WWFBiomes","LandUse","Lat","Long","UID","CONTINENT") 

STP10kV2preda <- as.data.frame(STP10kV2[,Varskeep10k])
STP10kV2pred <- STP10kV2preda[complete.cases(STP10kV2preda),]
table(STP10kV2pred$CONTINENT)
lSTP10kV2pred <- length(STP10kV2pred$CONTINENT)
STP10kV2pred$pred02 <- rep(0,lSTP10kV2pred)
STP10kV2pred$pred05 <- rep(0,lSTP10kV2pred)
STP10kV2pred$pred08 <- rep(0,lSTP10kV2pred)

whatqs20_80 <- c(0.2,0.5,0.8)
predOP10kAustralia <- as.data.frame(predict(qrf1, STP10kV2pred[which(STP10kV2pred$CONTINENT=="Australia"),], predict.all = T, what=whatqs20_80 ))
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Australia"),]$pred02 <- predOP10kAustralia[,1]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Australia"),]$pred05 <- predOP10kAustralia[,2]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Australia"),]$pred08 <- predOP10kAustralia[,3]
predOP10kOceania <- NULL
predOP10kOceania <- as.data.frame(predict(qrf1, STP10kV2pred[which(STP10kV2pred$CONTINENT=="Oceania"),], predict.all = T, what=whatqs20_80 ))
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Oceania"),]$pred02 <- predOP10kOceania[,1]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Oceania"),]$pred05 <- predOP10kOceania[,2]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Oceania"),]$pred08 <- predOP10kOceania[,3]
predOP10kOceania <- NULL
predOP10kAfrica <- as.data.frame(predict(qrf1, STP10kV2pred[which(STP10kV2pred$CONTINENT=="Africa"),], predict.all = T, what=whatqs20_80 ))
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Africa"),]$pred02 <- predOP10kAfrica[,1]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Africa"),]$pred05 <- predOP10kAfrica[,2]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Africa"),]$pred08 <- predOP10kAfrica[,3]
predOP10kAfrica <- NULL
predOP10kAsia <- as.data.frame(predict(qrf1, STP10kV2pred[which(STP10kV2pred$CONTINENT=="Asia"),], predict.all = T, what=whatqs20_80 ))
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Asia"),]$pred02 <- predOP10kAsia[,1]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Asia"),]$pred05 <- predOP10kAsia[,2]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Asia"),]$pred08 <- predOP10kAsia[,3]
predOP10kAsia <- NULL
predOP10kEurope <- as.data.frame(predict(qrf1, STP10kV2pred[which(STP10kV2pred$CONTINENT=="Europe"),], predict.all = T, what=whatqs20_80 ))
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Europe"),]$pred02 <- predOP10kEurope[,1]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Europe"),]$pred05 <- predOP10kEurope[,2]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="Europe"),]$pred08 <- predOP10kEurope[,3]
predOP10kEurope <- NULL
predOP10kNAmerica <- as.data.frame(predict(qrf1, STP10kV2pred[which(STP10kV2pred$CONTINENT=="North America"),], predict.all = T, what=whatqs20_80 ))
STP10kV2pred[which(STP10kV2pred$CONTINENT=="North America"),]$pred02 <- predOP10kNAmerica[,1]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="North America"),]$pred05 <- predOP10kNAmerica[,2]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="North America"),]$pred08 <- predOP10kNAmerica[,3]
predOP10kNAmerica <- NULL
predOP10kSAmerica <- as.data.frame(predict(qrf1, STP10kV2pred[which(STP10kV2pred$CONTINENT=="South America"),], predict.all = T, what=whatqs20_80 ))
STP10kV2pred[which(STP10kV2pred$CONTINENT=="South America"),]$pred02 <- predOP10kSAmerica[,1]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="South America"),]$pred05 <- predOP10kSAmerica[,2]
STP10kV2pred[which(STP10kV2pred$CONTINENT=="South America"),]$pred08 <- predOP10kSAmerica[,3]
predOP10kSAmerica <- NULL

write.csv(STP10kV2pred, here("Global10k2_P_Retention_Predictions.csv"), row.names=FALSE)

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



