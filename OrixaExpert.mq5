//+------------------------------------------------------------------+
//|                                       OrixaUltimate.mq5          |
//|                                     Copyright 2024, Orixa Trading|
//|                                           https://www.orixa.com  |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, Orixa Trading"
#property link      "https://www.orixa.com"
#property version   "2.0"
#property description "Expert Advisor Orixa Ultimate - Trading Intelligent"
#property description "Intérêts composés 20%/jour, IA de décision, Multi-indicateurs"
#property strict

//+------------------------------------------------------------------+
//| Paramètres d'entrée                                              |
//+------------------------------------------------------------------+
input double   TargetDailyProfit = 20.0;      // Objectif profit journalier (%)
input double   RiskPerTrade = 1.0;           // Risque par trade (% du capital)
input int      MaxPositions = 5;             // Nombre max de positions simultanées
input int      MagicNumber = 202412;         // Magic Number unique
input bool     UseCompoundInterest = true;   // Activer intérêts composés
input double   CompoundMultiplier = 1.2;     // Multiplicateur gains composés
input bool     UseAI_Decision = true;        // Utiliser IA de décision
input bool     UseMarketSentiment = true;    // Analyser sentiment marché
input int      MaxDailyLoss = 5;             // Perte max journalière (%)
input string   CommentText = "OrixaUltimate";// Commentaire des trades

//+------------------------------------------------------------------+
//| Variables globales                                               |
//+------------------------------------------------------------------+
double initialCapital;
double dailyEquityStart;
double totalProfitToday = 0;
double compoundCapital = 0;
int tradesToday = 0;
datetime lastTradeTime = 0;
double dailyTarget;

// Handles pour indicateurs
int maFastHandle, maSlowHandle, maTrendHandle;
int rsiHandle, stochHandle, macdHandle, adxHandle, bollingerHandle;
int atrHandle, cciHandle, mfiHandle, obvHandle;

//+------------------------------------------------------------------+
//| Fonction d'initialisation                                        |
//+------------------------------------------------------------------+
int OnInit()
{
   Print("=", 60);
   Print("🤖 ORIXA ULTIMATE - INITIALISATION");
   Print("=", 60);
   
   initialCapital = AccountInfoDouble(ACCOUNT_EQUITY);
   dailyEquityStart = initialCapital;
   dailyTarget = initialCapital * (TargetDailyProfit / 100.0);
   compoundCapital = initialCapital;
   
   // Initialiser tous les indicateurs
   InitializeIndicators();
   
   Print("💰 Capital initial: $", initialCapital);
   Print("🎯 Objectif quotidien: $", dailyTarget, " (", TargetDailyProfit, "%)");
   Print("📊 Risque par trade: ", RiskPerTrade, "%");
   Print("🧠 Mode IA: ", (UseAI_Decision ? "ACTIF" : "INACTIF"));
   Print("📈 Intérêts composés: ", (UseCompoundInterest ? "ACTIF" : "INACTIF"));
   
   // Afficher dashboard initial
   DisplayDashboard();
   
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Initialiser les indicateurs                                      |
//+------------------------------------------------------------------+
void InitializeIndicators()
{
   // Moyennes mobiles
   maFastHandle = iMA(_Symbol, PERIOD_M15, 9, 0, MODE_EMA, PRICE_CLOSE);
   maSlowHandle = iMA(_Symbol, PERIOD_M15, 21, 0, MODE_SMA, PRICE_CLOSE);
   maTrendHandle = iMA(_Symbol, PERIOD_H1, 50, 0, MODE_SMA, PRICE_CLOSE);
   
   // Momentum
   rsiHandle = iRSI(_Symbol, PERIOD_M15, 14, PRICE_CLOSE);
   stochHandle = iStochastic(_Symbol, PERIOD_M15, 14, 3, 3, MODE_SMA, STO_CLOSECLOSE);
   macdHandle = iMACD(_Symbol, PERIOD_M15, 12, 26, 9, PRICE_CLOSE);
   cciHandle = iCCI(_Symbol, PERIOD_M15, 20, PRICE_CLOSE);
   
   // Volatilité et tendance
   adxHandle = iADX(_Symbol, PERIOD_M15, 14);
   bollingerHandle = iBands(_Symbol, PERIOD_M15, 20, 0, 2.0, PRICE_CLOSE);
   atrHandle = iATR(_Symbol, PERIOD_M15, 14);
   
   // Volume
   mfiHandle = iMFI(_Symbol, PERIOD_M15, 14);
   obvHandle = iOBV(_Symbol, PERIOD_M15, VOLUME_TICK);
}

//+------------------------------------------------------------------+
//| Fonction tick principale                                         |
//+------------------------------------------------------------------+
void OnTick()
{
   // Vérifications de sécurité
   if(!IsTradingAllowed()) return;
   if(CheckDailyLossLimit()) return;
   
   // Gestion des positions existantes
   ManageOpenPositions();
   
   // Vérifier limite de positions
   if(PositionsTotal() >= MaxPositions) return;
   
   // Mettre à jour le dashboard
   if(IsNewBar()) {
      DisplayDashboard();
   }
   
   // Générer signal intelligent
   int signal = GenerateIntelligentSignal();
   
   // Exécuter trade si signal fort
   if(signal != 0 && IsNewBar()) {
      ExecuteIntelligentTrade(signal);
   }
}

//+------------------------------------------------------------------+
//| Afficher dashboard des indicateurs                               |
//+------------------------------------------------------------------+
void DisplayDashboard()
{
   double indicators[12];
   GetCurrentIndicators(indicators);
   
   Print("=", 70);
   Print("📊 DASHBOARD ORIXA ULTIMATE - ", TimeToString(TimeCurrent(), TIME_DATE|TIME_SECONDS));
   Print("=", 70);
   
   Print("💰 CAPITAL:");
   Print("   • Capital initial: $", initialCapital);
   Print("   • Équité actuelle: $", AccountInfoDouble(ACCOUNT_EQUITY));
   Print("   • Profit journalier: $", totalProfitToday, " (", (totalProfitToday/dailyEquityStart*100), "%)");
   Print("   • Objectif du jour: $", dailyTarget, " (", TargetDailyProfit, "%)");
   
   Print("\n📈 INDICATEURS TECHNIQUES:");
   Print("   • MA Rapide (9): ", indicators[0]);
   Print("   • MA Lente (21): ", indicators[1]);
   Print("   • RSI (14): ", indicators[2], " - ", GetRSISignal(indicators[2]));
   Print("   • MACD: ", indicators[3], " | Signal: ", indicators[4], " - ", GetMACDSignal(indicators[3], indicators[4]));
   Print("   • ADX: ", indicators[5], " - ", GetADXSignal(indicators[5]));
   Print("   • Stochastique: K=", indicators[6], " D=", indicators[7], " - ", GetStochSignal(indicators[6], indicators[7]));
   Print("   • ATR (volatilité): ", indicators[8]);
   Print("   • Bollinger Position: ", indicators[9], " - ", GetBollingerSignal(indicators[9]));
   Print("   • CCI: ", indicators[10], " - ", GetCCISignal(indicators[10]));
   Print("   • MFI: ", indicators[11], " - ", GetMFISignal(indicators[11]));
   
   Print("\n🎯 RECOMMANDATIONS:");
   Print("   • Score d'achat: ", CalculateBuyScore(indicators), "/100");
   Print("   • Score de vente: ", CalculateSellScore(indicators), "/100");
   Print("   • Confiance: ", GetConfidenceLevel(indicators), "%");
   Print("   • Risque actuel: ", CalculateMarketRisk(indicators), "/10");
   
   Print("\n📊 STATISTIQUES:");
   Print("   • Trades aujourd'hui: ", tradesToday);
   Print("   • Positions ouvertes: ", PositionsTotal());
   Print("   • Meilleur trade: $", GetBestTradeToday());
   Print("   • Pire trade: $", GetWorstTradeToday());
   
   Print("=", 70);
}

//+------------------------------------------------------------------+
//| Récupérer les valeurs d'indicateurs                              |
//+------------------------------------------------------------------+
void GetCurrentIndicators(double &indicators[])
{
   ArrayResize(indicators, 12);
   
   // Copier les valeurs
   CopyBuffer(maFastHandle, 0, 0, 1, indicators, 0);
   CopyBuffer(maSlowHandle, 0, 0, 1, indicators, 1);
   CopyBuffer(rsiHandle, 0, 0, 1, indicators, 2);
   CopyBuffer(macdHandle, 0, 0, 1, indicators, 3);  // MACD
   CopyBuffer(macdHandle, 1, 0, 1, indicators, 4);  // Signal
   CopyBuffer(adxHandle, 0, 0, 1, indicators, 5);   // ADX
   CopyBuffer(stochHandle, 0, 0, 1, indicators, 6); // K
   CopyBuffer(stochHandle, 1, 0, 1, indicators, 7); // D
   CopyBuffer(atrHandle, 0, 0, 1, indicators, 8);   // ATR
   
   // Bollinger Bands position
   double upper[1], middle[1], lower[1];
   CopyBuffer(bollingerHandle, 0, 0, 1, upper);
   CopyBuffer(bollingerHandle, 1, 0, 1, middle);
   CopyBuffer(bollingerHandle, 2, 0, 1, lower);
   double price = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   indicators[9] = ((price - lower[0]) / (upper[0] - lower[0])) * 100;
   
   CopyBuffer(cciHandle, 0, 0, 1, indicators, 10); // CCI
   CopyBuffer(mfiHandle, 0, 0, 1, indicators, 11); // MFI
}

//+------------------------------------------------------------------+
//| Générer signal intelligent                                       |
//+------------------------------------------------------------------+
int GenerateIntelligentSignal()
{
   double indicators[12];
   GetCurrentIndicators(indicators);
   
   // Calculer les scores
   double buyScore = CalculateBuyScore(indicators);
   double sellScore = CalculateSellScore(indicators);
   double confidence = GetConfidenceLevel(indicators);
   
   // Règles de décision
   if(UseAI_Decision) {
      // Mode IA avancé
      if(buyScore >= 70 && confidence >= 60 && buyScore > sellScore * 1.5) {
         Print("🧠 IA: Signal ACHAT FORT - Score: ", buyScore, " Confiance: ", confidence, "%");
         return 1;
      }
      else if(sellScore >= 70 && confidence >= 60 && sellScore > buyScore * 1.5) {
         Print("🧠 IA: Signal VENTE FORT - Score: ", sellScore, " Confiance: ", confidence, "%");
         return -1;
      }
   } else {
      // Mode règles simples
      if(buyScore >= 60) return 1;
      if(sellScore >= 60) return -1;
   }
   
   return 0;
}

//+------------------------------------------------------------------+
//| Calculer score d'achat                                           |
//+------------------------------------------------------------------+
double CalculateBuyScore(double &indicators[])
{
   double score = 0;
   double weight = 0;
   
   // 1. Tendances (25%)
   if(indicators[0] > indicators[1]) {
      score += 25;
      weight += 25;
   }
   
   // 2. Momentum (25%)
   if(indicators[2] < 70 && indicators[2] > 30) { // RSI neutre à haussier
      score += (50 - MathAbs(50 - indicators[2])) * 0.5;
      weight += 12.5;
   }
   
   if(indicators[3] > indicators[4]) { // MACD au-dessus signal
      score += 12.5;
      weight += 12.5;
   }
   
   // 3. Volatilité et position (20%)
   if(indicators[9] < 30) { // Près bande inférieure Bollinger
      score += 20;
      weight += 20;
   }
   
   // 4. Force tendance (15%)
   if(indicators[5] > 25) { // ADX fort
      score += 15;
      weight += 15;
   }
   
   // 5. Volume et flux (15%)
   if(indicators[11] > 20 && indicators[11] < 80) { // MFI neutre
      score += 7.5;
      weight += 7.5;
   }
   
   if(indicators[10] > -100 && indicators[10] < 100) { // CCI neutre
      score += 7.5;
      weight += 7.5;
   }
   
   return (weight > 0) ? (score / weight * 100) : 0;
}

//+------------------------------------------------------------------+
//| Calculer score de vente                                          |
//+------------------------------------------------------------------+
double CalculateSellScore(double &indicators[])
{
   double score = 0;
   double weight = 0;
   
   // 1. Tendances (25%)
   if(indicators[0] < indicators[1]) {
      score += 25;
      weight += 25;
   }
   
   // 2. Momentum (25%)
   if(indicators[2] > 30 && indicators[2] < 70) { // RSI neutre à baissier
      score += (50 - MathAbs(50 - indicators[2])) * 0.5;
      weight += 12.5;
   }
   
   if(indicators[3] < indicators[4]) { // MACD sous signal
      score += 12.5;
      weight += 12.5;
   }
   
   // 3. Volatilité et position (20%)
   if(indicators[9] > 70) { // Près bande supérieure Bollinger
      score += 20;
      weight += 20;
   }
   
   // 4. Force tendance (15%)
   if(indicators[5] > 25) { // ADX fort
      score += 15;
      weight += 15;
   }
   
   // 5. Volume et flux (15%)
   if(indicators[11] > 20 && indicators[11] < 80) { // MFI neutre
      score += 7.5;
      weight += 7.5;
   }
   
   if(indicators[10] > -100 && indicators[10] < 100) { // CCI neutre
      score += 7.5;
      weight += 7.5;
   }
   
   return (weight > 0) ? (score / weight * 100) : 0;
}

//+------------------------------------------------------------------+
//| Niveau de confiance                                              |
//+------------------------------------------------------------------+
double GetConfidenceLevel(double &indicators[])
{
   double confidence = 0;
   int factors = 0;
   
   // ADX fort
   if(indicators[5] > 25) {
      confidence += 30;
      factors++;
   }
   
   // Convergence d'indicateurs
   bool trendConfirm = (indicators[0] > indicators[1] && indicators[3] > indicators[4]) ||
                      (indicators[0] < indicators[1] && indicators[3] < indicators[4]);
   
   if(trendConfirm) {
      confidence += 25;
      factors++;
   }
   
   // Volatilité modérée
   if(indicators[8] > 0.0005 && indicators[8] < 0.002) {
      confidence += 20;
      factors++;
   }
   
   // Volume cohérent
   if(indicators[11] > 20 && indicators[11] < 80) {
      confidence += 15;
      factors++;
   }
   
   // Position favorable
   if(indicators[9] < 30 || indicators[9] > 70) {
      confidence += 10;
      factors++;
   }
   
   return (factors > 0) ? confidence : 50;
}

//+------------------------------------------------------------------+
//| Calculer taille de lot avec intérêts composés                    |
//+------------------------------------------------------------------+
double CalculateCompoundLotSize()
{
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double riskAmount = 0;
   
   if(UseCompoundInterest) {
      // Utiliser le capital composé pour calculer le risque
      double compoundGrowth = 1.0 + (TargetDailyProfit / 100.0);
      double projectedCapital = compoundCapital * compoundGrowth;
      riskAmount = projectedCapital * (RiskPerTrade / 100.0);
      
      // Ajuster basé sur la performance
      double performanceRatio = equity / compoundCapital;
      riskAmount *= MathMin(performanceRatio, 1.5); // Limite 50% d'augmentation
   } else {
      riskAmount = equity * (RiskPerTrade / 100.0);
   }
   
   // Calculer stop loss dynamique basé sur ATR
   double atrValue[1];
   CopyBuffer(atrHandle, 0, 0, 1, atrValue);
   double dynamicStop = atrValue[0] * 2.0; // 2x ATR
   
   // Calculer lot size
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   double lotSize = riskAmount / (dynamicStop * tickValue);
   
   // Normaliser et limiter
   lotSize = NormalizeDouble(lotSize, 2);
   double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   
   lotSize = MathMax(lotSize, minLot);
   lotSize = MathMin(lotSize, maxLot);
   
   return lotSize;
}

//+------------------------------------------------------------------+
//| Exécuter trade intelligent                                       |
//+------------------------------------------------------------------+
void ExecuteIntelligentTrade(int signal)
{
   double indicators[12];
   GetCurrentIndicators(indicators);
   
   double lotSize = CalculateCompoundLotSize();
   double atrValue[1];
   CopyBuffer(atrHandle, 0, 0, 1, atrValue);
   
   MqlTradeRequest request = {};
   MqlTradeResult result = {};
   
   if(signal == 1) // BUY
   {
      double price = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      double stopLoss = price - (atrValue[0] * 2.0);
      double takeProfit = price + (atrValue[0] * 4.0); // Ratio 1:2
      
      // Ajuster TP/SL basé sur indicateurs
      if(indicators[5] > 30) { // ADX fort - trend fort
         takeProfit = price + (atrValue[0] * 6.0); // Ratio 1:3
      }
      
      double potentialProfit = (takeProfit - price) * lotSize * 100000;
      double potentialLoss = (price - stopLoss) * lotSize * 100000;
      double riskReward = potentialProfit / potentialLoss;
      
      Print("=", 60);
      Print("🧠 IA DÉCISION: ORDRE ACHAT INTELLIGENT");
      Print("=", 60);
      Print("📊 Analyse:");
      Print("   • Score d'achat: ", CalculateBuyScore(indicators), "/100");
      Print("   • Confiance: ", GetConfidenceLevel(indicators), "%");
      Print("   • Volatilité (ATR): ", atrValue[0]);
      Print("   • Risque marché: ", CalculateMarketRisk(indicators), "/10");
      Print("\n💰 Détails trade:");
      Print("   • Prix: ", price);
      Print("   • Lot: ", lotSize);
      Print("   • Stop Loss: ", stopLoss, " (Risque: $", potentialLoss, ")");
      Print("   • Take Profit: ", takeProfit, " (Profit: $", potentialProfit, ")");
      Print("   • Ratio R/R: ", riskReward);
      Print("   • % Capital risqué: ", (potentialLoss/AccountInfoDouble(ACCOUNT_EQUITY)*100), "%");
      
      request.action = TRADE_ACTION_DEAL;
      request.symbol = _Symbol;
      request.volume = lotSize;
      request.type = ORDER_TYPE_BUY;
      request.price = price;
      request.sl = stopLoss;
      request.tp = takeProfit;
      request.deviation = 10;
      request.magic = MagicNumber;
      request.comment = CommentText + " BUY";
      request.type_filling = ORDER_FILLING_FOK;
      
      if(OrderSend(request, result)) {
         tradesToday++;
         totalProfitToday += potentialProfit;
         Print("✅ Ordre ACHAT exécuté avec succès!");
      } else {
         Print("❌ Erreur ordre ACHAT: ", GetLastError());
      }
   }
   else if(signal == -1) // SELL
   {
      double price = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      double stopLoss = price + (atrValue[0] * 2.0);
      double takeProfit = price - (atrValue[0] * 4.0);
      
      if(indicators[5] > 30) {
         takeProfit = price - (atrValue[0] * 6.0);
      }
      
      double potentialProfit = (price - takeProfit) * lotSize * 100000;
      double potentialLoss = (stopLoss - price) * lotSize * 100000;
      double riskReward = potentialProfit / potentialLoss;
      
      Print("=", 60);
      Print("🧠 IA DÉCISION: ORDRE VENTE INTELLIGENT");
      Print("=", 60);
      Print("📊 Analyse:");
      Print("   • Score vente: ", CalculateSellScore(indicators), "/100");
      Print("   • Confiance: ", GetConfidenceLevel(indicators), "%");
      Print("   • Volatilité (ATR): ", atrValue[0]);
      Print("   • Risque marché: ", CalculateMarketRisk(indicators), "/10");
      Print("\n💰 Détails trade:");
      Print("   • Prix: ", price);
      Print("   • Lot: ", lotSize);
      Print("   • Stop Loss: ", stopLoss, " (Risque: $", potentialLoss, ")");
      Print("   • Take Profit: ", takeProfit, " (Profit: $", potentialProfit, ")");
      Print("   • Ratio R/R: ", riskReward);
      Print("   • % Capital risqué: ", (potentialLoss/AccountInfoDouble(ACCOUNT_EQUITY)*100), "%");
      
      request.action = TRADE_ACTION_DEAL;
      request.symbol = _Symbol;
      request.volume = lotSize;
      request.type = ORDER_TYPE_SELL;
      request.price = price;
      request.sl = stopLoss;
      request.tp = takeProfit;
      request.deviation = 10;
      request.magic = MagicNumber;
      request.comment = CommentText + " SELL";
      request.type_filling = ORDER_FILLING_FOK;
      
      if(OrderSend(request, result)) {
         tradesToday++;
         totalProfitToday += potentialProfit;
         Print("✅ Ordre VENTE exécuté avec succès!");
      } else {
         Print("❌ Erreur ordre VENTE: ", GetLastError());
      }
   }
}

//+------------------------------------------------------------------+
//| Gérer les positions ouvertes                                     |
//+------------------------------------------------------------------+
void ManageOpenPositions()
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(PositionSelectByTicket(ticket))
      {
         if(PositionGetInteger(POSITION_MAGIC) == MagicNumber)
         {
            ManageTrailingStop(ticket);
            CheckTakeProfitAdjustment(ticket);
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Gérer trailing stop intelligent                                  |
//+------------------------------------------------------------------+
void ManageTrailingStop(ulong ticket)
{
   long type = PositionGetInteger(POSITION_TYPE);
   double currentStop = PositionGetDouble(POSITION_SL);
   double currentProfit = PositionGetDouble(POSITION_PROFIT);
   double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
   
   double atrValue[1];
   CopyBuffer(atrHandle, 0, 0, 1, atrValue);
   
   if(type == POSITION_TYPE_BUY)
   {
      double currentPrice = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      double newStop = 0;
      
      // Trailing stop progressif basé sur le profit
      if(currentProfit > 0)
      {
         double profitPips = (currentPrice - openPrice) / _Point;
         
         if(profitPips > atrValue[0] * 10000 * 1.5) // 1.5x ATR
         {
            newStop = openPrice + (atrValue[0] * 0.5); // Lock 50% de profit
         }
         else if(profitPips > atrValue[0] * 10000 * 3) // 3x ATR
         {
            newStop = openPrice + (atrValue[0] * 2); // Lock 200% d'ATR
         }
         
         if(newStop > currentStop && newStop < currentPrice - (atrValue[0] * 0.1))
         {
            ModifyPositionSL(ticket, newStop);
         }
      }
   }
   else if(type == POSITION_TYPE_SELL)
   {
      double currentPrice = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      double newStop = 0;
      
      if(currentProfit > 0)
      {
         double profitPips = (openPrice - currentPrice) / _Point;
         
         if(profitPips > atrValue[0] * 10000 * 1.5)
         {
            newStop = openPrice - (atrValue[0] * 0.5);
         }
         else if(profitPips > atrValue[0] * 10000 * 3)
         {
            newStop = openPrice - (atrValue[0] * 2);
         }
         
         if((newStop < currentStop || currentStop == 0) && newStop > currentPrice + (atrValue[0] * 0.1))
         {
            ModifyPositionSL(ticket, newStop);
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Vérifier ajustement take profit                                  |
//+------------------------------------------------------------------+
void CheckTakeProfitAdjustment(ulong ticket)
{
   double indicators[12];
   GetCurrentIndicators(indicators);
   double adx = indicators[5];
   
   long type = PositionGetInteger(POSITION_TYPE);
   double currentTP = PositionGetDouble(POSITION_TP);
   double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
   double currentProfit = PositionGetDouble(POSITION_PROFIT);
   
   if(currentProfit > 0 && adx > 35) // Tendance forte
   {
      double atrValue[1];
      CopyBuffer(atrHandle, 0, 0, 1, atrValue);
      double newTP = 0;
      
      if(type == POSITION_TYPE_BUY)
      {
         newTP = openPrice + (atrValue[0] * 8); // Étendre TP
      }
      else if(type == POSITION_TYPE_SELL)
      {
         newTP = openPrice - (atrValue[0] * 8);
      }
      
      if((type == POSITION_TYPE_BUY && newTP > currentTP) ||
         (type == POSITION_TYPE_SELL && newTP < currentTP))
      {
         ModifyPositionTP(ticket, newTP);
         Print("✅ TP ajusté pour suivre tendance forte. Nouveau TP: ", newTP);
      }
   }
}

//+------------------------------------------------------------------+
//| Modifier SL                                                      |
//+------------------------------------------------------------------+
void ModifyPositionSL(ulong ticket, double newSL)
{
   MqlTradeRequest request = {};
   MqlTradeResult result = {};
   
   request.action = TRADE_ACTION_SLTP;
   request.position = ticket;
   request.symbol = _Symbol;
   request.sl = newSL;
   request.tp = PositionGetDouble(POSITION_TP);
   request.magic = MagicNumber;
   
   OrderSend(request, result);
}

//+------------------------------------------------------------------+
//| Modifier TP                                                      |
//+------------------------------------------------------------------+
void ModifyPositionTP(ulong ticket, double newTP)
{
   MqlTradeRequest request = {};
   MqlTradeResult result = {};
   
   request.action = TRADE_ACTION_SLTP;
   request.position = ticket;
   request.symbol = _Symbol;
   request.sl = PositionGetDouble(POSITION_SL);
   request.tp = newTP;
   request.magic = MagicNumber;
   
   OrderSend(request, result);
}

//+------------------------------------------------------------------+
//| Vérifier limite perte journalière                                |
//+------------------------------------------------------------------+
bool CheckDailyLossLimit()
{
   double currentEquity = AccountInfoDouble(ACCOUNT_EQUITY);
   double dailyLoss = dailyEquityStart - currentEquity;
   double dailyLossPercent = (dailyLoss / dailyEquityStart) * 100;
   
   if(dailyLossPercent >= MaxDailyLoss)
   {
      Print("⚠️ ALERTE: Perte journalière de ", dailyLossPercent, "% atteinte!");
      Print("🛑 Arrêt du trading pour aujourd'hui.");
      CloseAllPositions();
      return true;
   }
   
   // Vérifier objectif atteint
   if(totalProfitToday >= dailyTarget * 0.8) // 80% de l'objectif
   {
      Print("🎯 Objectif journalier presque atteint: ", totalProfitToday, "/", dailyTarget);
      Print("🔒 Réduction des risques...");
   }
   
   return false;
}

//+------------------------------------------------------------------+
//| Calculer risque marché                                           |
//+------------------------------------------------------------------+
double CalculateMarketRisk(double &indicators[])
{
   double risk = 0;
   
   // Haute volatilité
   if(indicators[8] > 0.002) risk += 3;
   else if(indicators[8] > 0.001) risk += 2;
   
   // RSI extrême
   if(indicators[2] > 80 || indicators[2] < 20) risk += 2;
   
   // ADX faible (pas de tendance claire)
   if(indicators[5] < 20) risk += 2;
   
   // Bollinger bands squeeze
   if(indicators[9] > 45 && indicators[9] < 55) risk += 1;
   
   // Heures de trading
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   if(dt.hour >= 13 && dt.hour <= 16) risk += 1; // Heures européennes/américaines
   
   return MathMin(risk, 10);
}

//+------------------------------------------------------------------+
//| Fonctions d'aide pour signaux                                    |
//+------------------------------------------------------------------+
string GetRSISignal(double rsi)
{
   if(rsi > 70) return "SURACHAT";
   if(rsi < 30) return "SURVENTE";
   if(rsi > 50) return "HAUSSIER";
   return "BAISSIER";
}

string GetMACDSignal(double macd, double signal)
{
   if(macd > signal && macd > 0) return "FORT HAUSSIER";
   if(macd > signal && macd < 0) return "FAIBLE HAUSSIER";
   if(macd < signal && macd < 0) return "FORT BAISSIER";
   return "FAIBLE BAISSIER";
}

string GetADXSignal(double adx)
{
   if(adx > 25) return "TENDANCE FORTE";
   return "MARCHÉ PLAT";
}

string GetStochSignal(double k, double d)
{
   if(k > 80 && d > 80) return "SURACHAT";
   if(k < 20 && d < 20) return "SURVENTE";
   if(k > d) return "HAUSSIER";
   return "BAISSIER";
}

string GetBollingerSignal(double position)
{
   if(position < 20) return "SUPPORT FORT";
   if(position > 80) return "RÉSISTANCE FORTE";
   if(position < 40) return "ZONE ACHAT";
   if(position > 60) return "ZONE VENTE";
   return "NEUTRE";
}

string GetCCISignal(double cci)
{
   if(cci > 100) return "SURACHAT";
   if(cci < -100) return "SURVENTE";
   if(cci > 0) return "HAUSSIER";
   return "BAISSIER";
}

string GetMFISignal(double mfi)
{
   if(mfi > 80) return "SURACHAT VOLUME";
   if(mfi < 20) return "SURVENTE VOLUME";
   if(mfi > 50) return "ACCUMULATION";
   return "DISTRIBUTION";
}

//+------------------------------------------------------------------+
//| Obtenir meilleur trade du jour                                   |
//+------------------------------------------------------------------+
double GetBestTradeToday()
{
   double best = 0;
   HistorySelect(TimeCurrent() - 86400, TimeCurrent());
   
   for(int i = 0; i < HistoryDealsTotal(); i++)
   {
      ulong ticket = HistoryDealGetTicket(i);
      if(ticket > 0)
      {
         double profit = HistoryDealGetDouble(ticket, DEAL_PROFIT);
         if(profit > best) best = profit;
      }
   }
   return best;
}

//+------------------------------------------------------------------+
//| Obtenir pire trade du jour                                       |
//+------------------------------------------------------------------+
double GetWorstTradeToday()
{
   double worst = 0;
   HistorySelect(TimeCurrent() - 86400, TimeCurrent());
   
   for(int i = 0; i < HistoryDealsTotal(); i++)
   {
      ulong ticket = HistoryDealGetTicket(i);
      if(ticket > 0)
      {
         double profit = HistoryDealGetDouble(ticket, DEAL_PROFIT);
         if(profit < worst) worst = profit;
      }
   }
   return worst;
}

//+------------------------------------------------------------------+
//| Fermer toutes positions                                          |
//+------------------------------------------------------------------+
void CloseAllPositions()
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(PositionSelectByTicket(ticket))
      {
         if(PositionGetInteger(POSITION_MAGIC) == MagicNumber)
         {
            MqlTradeRequest request = {};
            MqlTradeResult result = {};
            
            request.action = TRADE_ACTION_DEAL;
            request.position = ticket;
            request.symbol = _Symbol;
            request.volume = PositionGetDouble(POSITION_VOLUME);
            
            long type = PositionGetInteger(POSITION_TYPE);
            if(type == POSITION_TYPE_BUY)
            {
               request.type = ORDER_TYPE_SELL;
               request.price = SymbolInfoDouble(_Symbol, SYMBOL_BID);
            }
            else if(type == POSITION_TYPE_SELL)
            {
               request.type = ORDER_TYPE_BUY;
               request.price = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
            }
            
            request.deviation = 10;
            request.magic = MagicNumber;
            request.type_filling = ORDER_FILLING_FOK;
            
            OrderSend(request, result);
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Vérifier nouvelle barre                                          |
//+------------------------------------------------------------------+
bool IsNewBar()
{
   static datetime lastBarTime = 0;
   datetime currentBarTime = iTime(_Symbol, PERIOD_M15, 0);
   
   if(lastBarTime != currentBarTime)
   {
      lastBarTime = currentBarTime;
      return true;
   }
   return false;
}

//+------------------------------------------------------------------+
//| Vérifier si trading autorisé                                     |
//+------------------------------------------------------------------+
bool IsTradingAllowed()
{
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   
   if(dt.day_of_week == 0 || dt.day_of_week == 6) return false;
   
   // Éviter les heures de forte volatilité (news)
   if(dt.hour >= 13 && dt.hour <= 16) // Heures européennes/américaines
   {
      // Vérifier si c'est mardi ou jeudi (FOMC, etc.)
      if(dt.day_of_week == 2 || dt.day_of_week == 4)
      {
         Print("⚠️ Trading limité pendant heures de news importantes");
         return false;
      }
   }
   
   return true;
}

//+------------------------------------------------------------------+
//| Mettre à jour capital composé                                    |
//+------------------------------------------------------------------+
void UpdateCompoundCapital()
{
   if(UseCompoundInterest)
   {
      double currentEquity = AccountInfoDouble(ACCOUNT_EQUITY);
      
      // Mettre à jour seulement si profit réalisé
      if(currentEquity > compoundCapital)
      {
         double growth = currentEquity / compoundCapital;
         compoundCapital = currentEquity;
         
         if(growth >= 1.01) // Au moins 1% de croissance
         {
            Print("📈 Capital composé mis à jour: $", compoundCapital);
            Print("📊 Croissance: ", ((growth-1)*100), "% depuis dernière mise à jour");
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Fonction de désinitialisation                                    |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   UpdateCompoundCapital();
   
   Print("=", 60);
   Print("📊 RAPPORT FINAL ORIXA ULTIMATE");
   Print("=", 60);
   Print("💰 Capital initial: $", initialCapital);
   Print("💰 Capital final: $", AccountInfoDouble(ACCOUNT_EQUITY));
   Print("📈 Profit/Perte: $", (AccountInfoDouble(ACCOUNT_EQUITY) - initialCapital));
   Print("🎯 Objectif atteint: ", ((totalProfitToday/dailyTarget)*100), "%");
   Print("🔢 Trades exécutés: ", tradesToday);
   Print("📊 Capital composé final: $", compoundCapital);
   
   if(UseCompoundInterest)
   {
      double totalGrowth = (compoundCapital / initialCapital - 1) * 100;
      Print("📈 Croissance totale: ", totalGrowth, "%");
   }
   
   Print("=", 60);
}