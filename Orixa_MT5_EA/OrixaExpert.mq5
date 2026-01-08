//+------------------------------------------------------------------+
//|                                          OrixaExpert.mq5         |
//|                                     Copyright 2024, Orixa Trading|
//|                                           https://www.orixa.com  |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, Orixa Trading"
#property link      "https://www.orixa.com"
#property version   "1.00"
#property description "Expert Advisor Orixa - Trading Intelligent"
#property description "Gestion de risque: 1% par trade, 5 positions max"
#property strict

//+------------------------------------------------------------------+
//| Paramètres d'entrée                                              |
//+------------------------------------------------------------------+
input double   LotSizePercent = 1.0;          // % du capital par position (1%)
input int      MaxPositions = 5;              // Nombre max de positions
input int      MagicNumber = 202412;          // Magic Number unique
input int      StopLoss = 200;                // Stop Loss en points
input int      TakeProfit = 400;              // Take Profit en points
input int      TrailingStop = 100;            // Trailing Stop en points
input bool     UseTrailingStop = true;        // Activer Trailing Stop
input bool     UseEquityProtection = true;    // Protection du capital
input double   MaxDailyLossPercent = 5.0;     // Perte max journalière (%)
input string   CommentText = "OrixaEA";       // Commentaire des trades

//+------------------------------------------------------------------+
//| Variables globales                                               |
//+------------------------------------------------------------------+
double equityAtStart;
datetime lastTradeTime = 0;
int totalTradesToday = 0;
double dailyPL = 0.0;

//+------------------------------------------------------------------+
//| Fonction d'initialisation de l'expert                            |
//+------------------------------------------------------------------+
int OnInit()
{
   // Vérification des paramètres
   if(LotSizePercent <= 0 || LotSizePercent > 10)
   {
      Print("Erreur: LotSizePercent doit être entre 0.1 et 10");
      return(INIT_PARAMETERS_INCORRECT);
   }
   
   if(MaxPositions <= 0 || MaxPositions > 10)
   {
      Print("Erreur: MaxPositions doit être entre 1 et 10");
      return(INIT_PARAMETERS_INCORRECT);
   }
   
   equityAtStart = AccountInfoDouble(ACCOUNT_EQUITY);
   Print("=== ORIXA EXPERT INITIALISATION ===");
   Print("Capital initial: ", equityAtStart);
   Print("Taille lot: ", LotSizePercent, "% du capital");
   Print("Positions max: ", MaxPositions);
   Print("Stop Loss: ", StopLoss, " points");
   Print("Take Profit: ", TakeProfit, " points");
   
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Fonction de désinitialisation                                    |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   Print("=== ORIXA EXPERT DESACTIVATION ===");
   Print("Total trades aujourd'hui: ", totalTradesToday);
   Print("PnL journalier: ", dailyPL);
}

//+------------------------------------------------------------------+
//| Fonction tick principale                                         |
//+------------------------------------------------------------------+
void OnTick()
{
   // Vérifier l'heure du marché
   if(!IsTradingAllowed()) return;
   
   // Gérer le trailing stop
   if(UseTrailingStop)
      ManageTrailingStop();
   
   // Vérifier la protection du capital
   if(UseEquityProtection && CheckDailyLossLimit())
   {
      Print("Limite de perte journalière atteinte. Arrêt du trading.");
      return;
   }
   
   // Vérifier le nombre de positions ouvertes
   if(CountOpenPositions() >= MaxPositions)
   {
      return;
   }
   
   // Générer le signal
   int signal = GenerateSignal();
   
   // Exécuter le trade si signal valide
   if(signal != 0 && IsNewBar())
   {
      ExecuteTrade(signal);
   }
}

//+------------------------------------------------------------------+
//| Calculer la taille du lot                                        |
//+------------------------------------------------------------------+
double CalculateLotSize()
{
   double accountEquity = AccountInfoDouble(ACCOUNT_EQUITY);
   double riskAmount = accountEquity * (LotSizePercent / 100.0);
   
   // Calculer le lot basé sur le stop loss
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   double stopLossPrice = StopLoss * SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   
   if(stopLossPrice > 0)
   {
      double lotSize = riskAmount / (stopLossPrice * tickValue);
      lotSize = NormalizeDouble(lotSize, 2);
      
      // Vérifier les limites du broker
      double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
      double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
      
      if(lotSize < minLot) lotSize = minLot;
      if(lotSize > maxLot) lotSize = maxLot;
      
      return lotSize;
   }
   
   return 0.01;
}

//+------------------------------------------------------------------+
//| Générer le signal de trading                                     |
//+------------------------------------------------------------------+
int GenerateSignal()
{
   // Stratégie 1: Moyennes mobiles
   double maFast5 = iMA(_Symbol, PERIOD_M15, 5, 0, MODE_SMA, PRICE_CLOSE, 0);
   double maSlow20 = iMA(_Symbol, PERIOD_M15, 20, 0, MODE_SMA, PRICE_CLOSE, 0);
   double maSlow50 = iMA(_Symbol, PERIOD_M15, 50, 0, MODE_SMA, PRICE_CLOSE, 0);
   
   // Stratégie 2: RSI
   double rsi = iRSI(_Symbol, PERIOD_M15, 14, PRICE_CLOSE, 0);
   
   // Stratégie 3: MACD
   double macdMain = iMACD(_Symbol, PERIOD_M15, 12, 26, 9, PRICE_CLOSE, MODE_MAIN, 0);
   double macdSignal = iMACD(_Symbol, PERIOD_M15, 12, 26, 9, PRICE_CLOSE, MODE_SIGNAL, 0);
   
   double price = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   
   // Score du signal
   int score = 0;
   
   // Condition 1: Moyennes mobiles (2 points)
   if(maFast5 > maSlow20 && maSlow20 > maSlow50)
      score += 2;
   else if(maFast5 < maSlow20 && maSlow20 < maSlow50)
      score -= 2;
   
   // Condition 2: RSI (1 point)
   if(rsi < 30)
      score += 1;
   else if(rsi > 70)
      score -= 1;
   
   // Condition 3: MACD (2 points)
   if(macdMain > macdSignal && macdMain > 0)
      score += 2;
   else if(macdMain < macdSignal && macdMain < 0)
      score -= 2;
   
   // Décision finale
   if(score >= 3)
   {
      Print("Signal ACHAT fort - Score: ", score);
      return 1; // BUY
   }
   else if(score <= -3)
   {
      Print("Signal VENTE fort - Score: ", score);
      return -1; // SELL
   }
   
   return 0; // Pas de signal
}

//+------------------------------------------------------------------+
//| Exécuter un trade                                                |
//+------------------------------------------------------------------+
void ExecuteTrade(int signal)
{
   double lotSize = CalculateLotSize();
   double price = 0;
   double sl = 0;
   double tp = 0;
   
   if(signal == 1) // BUY
   {
      price = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      sl = price - StopLoss * _Point;
      tp = price + TakeProfit * _Point;
      
      // Calculer profit potentiel
      double potentialProfit = (tp - price) * lotSize * 100000;
      double riskReward = (tp - price) / (price - sl);
      
      Print("=== ORDRE ACHAT ===");
      Print("Prix: ", price);
      Print("Lot: ", lotSize);
      Print("SL: ", sl, " (Risque: $", (price - sl) * lotSize * 100000, ")");
      Print("TP: ", tp, " (Profit potentiel: $", potentialProfit, ")");
      Print("Ratio R/R: ", riskReward);
      
      // Envoyer l'ordre
      if(!OrderSend(_Symbol, OP_BUY, lotSize, price, 3, sl, tp, CommentText, MagicNumber))
      {
         Print("Erreur ordre ACHAT: ", GetLastError());
      }
      else
      {
         totalTradesToday++;
      }
   }
   else if(signal == -1) // SELL
   {
      price = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      sl = price + StopLoss * _Point;
      tp = price - TakeProfit * _Point;
      
      // Calculer profit potentiel
      double potentialProfit = (price - tp) * lotSize * 100000;
      double riskReward = (price - tp) / (sl - price);
      
      Print("=== ORDRE VENTE ===");
      Print("Prix: ", price);
      Print("Lot: ", lotSize);
      Print("SL: ", sl, " (Risque: $", (sl - price) * lotSize * 100000, ")");
      Print("TP: ", tp, " (Profit potentiel: $", potentialProfit, ")");
      Print("Ratio R/R: ", riskReward);
      
      // Envoyer l'ordre
      if(!OrderSend(_Symbol, OP_SELL, lotSize, price, 3, sl, tp, CommentText, MagicNumber))
      {
         Print("Erreur ordre VENTE: ", GetLastError());
      }
      else
      {
         totalTradesToday++;
      }
   }
}

//+------------------------------------------------------------------+
//| Gérer le trailing stop                                           |
//+------------------------------------------------------------------+
void ManageTrailingStop()
{
   for(int i = 0; i < OrdersTotal(); i++)
   {
      if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
      {
         if(OrderSymbol() == _Symbol && OrderMagicNumber() == MagicNumber)
         {
            if(OrderType() == OP_BUY)
            {
               double currentStop = OrderStopLoss();
               double newStop = SymbolInfoDouble(_Symbol, SYMBOL_BID) - TrailingStop * _Point;
               
               if(currentStop < newStop)
               {
                  if(OrderModify(OrderTicket(), OrderOpenPrice(), newStop, OrderTakeProfit(), 0))
                  {
                     Print("Trailing Stop BUY mis à jour: ", newStop);
                  }
               }
            }
            else if(OrderType() == OP_SELL)
            {
               double currentStop = OrderStopLoss();
               double newStop = SymbolInfoDouble(_Symbol, SYMBOL_ASK) + TrailingStop * _Point;
               
               if(currentStop > newStop || currentStop == 0)
               {
                  if(OrderModify(OrderTicket(), OrderOpenPrice(), newStop, OrderTakeProfit(), 0))
                  {
                     Print("Trailing Stop SELL mis à jour: ", newStop);
                  }
               }
            }
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Vérifier la limite de perte journalière                          |
//+------------------------------------------------------------------+
bool CheckDailyLossLimit()
{
   double currentEquity = AccountInfoDouble(ACCOUNT_EQUITY);
   double dailyLoss = equityAtStart - currentEquity;
   double dailyLossPercent = (dailyLoss / equityAtStart) * 100;
   
   if(dailyLossPercent >= MaxDailyLossPercent)
   {
      Print("!!! ALERTE: Perte journalière de ", dailyLossPercent, "% atteinte !");
      Print("Seuil maximum: ", MaxDailyLossPercent, "%");
      
      // Fermer toutes les positions
      CloseAllPositions();
      return true;
   }
   
   return false;
}

//+------------------------------------------------------------------+
//| Fermer toutes les positions                                      |
//+------------------------------------------------------------------+
void CloseAllPositions()
{
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
      {
         if(OrderSymbol() == _Symbol && OrderMagicNumber() == MagicNumber)
         {
            if(OrderType() == OP_BUY)
            {
               if(!OrderClose(OrderTicket(), OrderLots(), SymbolInfoDouble(_Symbol, SYMBOL_BID), 3))
               {
                  Print("Erreur fermeture BUY: ", GetLastError());
               }
            }
            else if(OrderType() == OP_SELL)
            {
               if(!OrderClose(OrderTicket(), OrderLots(), SymbolInfoDouble(_Symbol, SYMBOL_ASK), 3))
               {
                  Print("Erreur fermeture SELL: ", GetLastError());
               }
            }
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Compter les positions ouvertes                                   |
//+------------------------------------------------------------------+
int CountOpenPositions()
{
   int count = 0;
   for(int i = 0; i < OrdersTotal(); i++)
   {
      if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
      {
         if(OrderSymbol() == _Symbol && OrderMagicNumber() == MagicNumber)
         {
            count++;
         }
      }
   }
   return count;
}

//+------------------------------------------------------------------+
//| Vérifier si c'est une nouvelle barre                             |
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
//| Vérifier si le trading est autorisé                              |
//+------------------------------------------------------------------+
bool IsTradingAllowed()
{
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   
   // Du lundi au vendredi seulement
   if(dt.day_of_week == 0 || dt.day_of_week == 6)
      return false;
   
   // Heures de trading Forex
   int currentHour = dt.hour;
   if(currentHour < 1 || currentHour > 23)
      return false;
   
   return true;
}

//+------------------------------------------------------------------+
//| Calculer les statistiques                                        |
//+------------------------------------------------------------------+
void CalculateStatistics()
{
   int totalTrades = 0;
   int winningTrades = 0;
   double totalProfit = 0;
   
   for(int i = 0; i < OrdersHistoryTotal(); i++)
   {
      if(OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
      {
         if(OrderSymbol() == _Symbol && OrderMagicNumber() == MagicNumber)
         {
            totalTrades++;
            if(OrderProfit() > 0) winningTrades++;
            totalProfit += OrderProfit();
         }
      }
   }
   
   if(totalTrades > 0)
   {
      double winRate = (double)winningTrades / totalTrades * 100;
      Print("=== STATISTIQUES ===");
      Print("Trades totaux: ", totalTrades);
      Print("Trades gagnants: ", winningTrades, " (", winRate, "%)");
      Print("Profit total: $", totalProfit);
      Print("Profit moyen par trade: $", totalProfit / totalTrades);
   }
}
