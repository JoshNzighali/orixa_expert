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
   
   // Lot par défaut si calcul impossible
   return 0.01;
}

//+------------------------------------------------------------------+
//| Générer le signal de trading                                     |
//+------------------------------------------------------------------+
int GenerateSignal()
{
   // Calculer moyennes mobiles manuellement
   double maFast = CalculateSimpleMA(5);
   double maSlow = CalculateSimpleMA(20);
   
   double price = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   
   // Conditions d'achat
   bool buyCondition = (maFast > maSlow) && (price > maSlow);
   
   // Conditions de vente
   bool sellCondition = (maFast < maSlow) && (price < maSlow);
   
   if(buyCondition)
   {
      Print("Signal ACHAT généré - MA Fast: ", maFast, " MA Slow: ", maSlow);
      return 1; // BUY
   }
   else if(sellCondition)
   {
      Print("Signal VENTE généré - MA Fast: ", maFast, " MA Slow: ", maSlow);
      return -1; // SELL
   }
   
   return 0; // Pas de signal
}

//+------------------------------------------------------------------+
//| Calculer moyenne mobile simple                                   |
//+------------------------------------------------------------------+
double CalculateSimpleMA(int period)
{
   double sum = 0;
   for(int i = 0; i < period; i++)
   {
      sum += iClose(_Symbol, PERIOD_M15, i);
   }
   return sum / period;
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
   
   MqlTradeRequest request;
   MqlTradeResult result;
   
   if(signal == 1) // BUY
   {
      price = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      sl = price - StopLoss * _Point;
      tp = price + TakeProfit * _Point;
      
      // Calculer profit potentiel
      double potentialProfit = (tp - price) * lotSize * 100000;
      
      Print("=== ORDRE ACHAT ===");
      Print("Prix: ", price);
      Print("Lot: ", lotSize);
      Print("SL: ", sl, " (", StopLoss, " points)");
      Print("TP: ", tp, " (", TakeProfit, " points)");
      Print("Profit potentiel: $", potentialProfit);
      
      ZeroMemory(request);
      ZeroMemory(result);
      
      request.action = TRADE_ACTION_DEAL;
      request.symbol = _Symbol;
      request.volume = lotSize;
      request.type = ORDER_TYPE_BUY;
      request.price = price;
      request.sl = sl;
      request.tp = tp;
      request.deviation = 5;
      request.magic = MagicNumber;
      request.comment = CommentText;
      request.type_filling = ORDER_FILLING_FOK;
      
      if(!OrderSend(request, result))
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
      
      Print("=== ORDRE VENTE ===");
      Print("Prix: ", price);
      Print("Lot: ", lotSize);
      Print("SL: ", sl, " (", StopLoss, " points)");
      Print("TP: ", tp, " (", TakeProfit, " points)");
      Print("Profit potentiel: $", potentialProfit);
      
      ZeroMemory(request);
      ZeroMemory(result);
      
      request.action = TRADE_ACTION_DEAL;
      request.symbol = _Symbol;
      request.volume = lotSize;
      request.type = ORDER_TYPE_SELL;
      request.price = price;
      request.sl = sl;
      request.tp = tp;
      request.deviation = 5;
      request.magic = MagicNumber;
      request.comment = CommentText;
      request.type_filling = ORDER_FILLING_FOK;
      
      if(!OrderSend(request, result))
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
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(PositionGetSymbol(i) == _Symbol)
      {
         ulong ticket = PositionGetTicket(i);
         if(PositionSelectByTicket(ticket))
         {
            if(PositionGetInteger(POSITION_MAGIC) == MagicNumber)
            {
               long type = PositionGetInteger(POSITION_TYPE);
               double currentStop = PositionGetDouble(POSITION_SL);
               
               if(type == POSITION_TYPE_BUY)
               {
                  double newStop = SymbolInfoDouble(_Symbol, SYMBOL_BID) - TrailingStop * _Point;
                  
                  if(currentStop < newStop)
                  {
                     MqlTradeRequest request;
                     MqlTradeResult result;
                     
                     ZeroMemory(request);
                     ZeroMemory(result);
                     
                     request.action = TRADE_ACTION_SLTP;
                     request.position = ticket;
                     request.symbol = _Symbol;
                     request.sl = newStop;
                     request.tp = PositionGetDouble(POSITION_TP);
                     request.magic = MagicNumber;
                     
                     if(!OrderSend(request, result))
                     {
                        Print("Erreur modification trailing stop BUY: ", GetLastError());
                     }
                     else
                     {
                        Print("Trailing Stop BUY mis à jour: ", newStop);
                     }
                  }
               }
               else if(type == POSITION_TYPE_SELL)
               {
                  double newStop = SymbolInfoDouble(_Symbol, SYMBOL_ASK) + TrailingStop * _Point;
                  
                  if(currentStop > newStop || currentStop == 0)
                  {
                     MqlTradeRequest request;
                     MqlTradeResult result;
                     
                     ZeroMemory(request);
                     ZeroMemory(result);
                     
                     request.action = TRADE_ACTION_SLTP;
                     request.position = ticket;
                     request.symbol = _Symbol;
                     request.sl = newStop;
                     request.tp = PositionGetDouble(POSITION_TP);
                     request.magic = MagicNumber;
                     
                     if(!OrderSend(request, result))
                     {
                        Print("Erreur modification trailing stop SELL: ", GetLastError());
                     }
                     else
                     {
                        Print("Trailing Stop SELL mis à jour: ", newStop);
                     }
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
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(PositionGetSymbol(i) == _Symbol)
      {
         ulong ticket = PositionGetTicket(i);
         if(PositionSelectByTicket(ticket))
         {
            if(PositionGetInteger(POSITION_MAGIC) == MagicNumber)
            {
               MqlTradeRequest request;
               MqlTradeResult result;
               
               ZeroMemory(request);
               ZeroMemory(result);
               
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
               
               request.deviation = 5;
               request.magic = MagicNumber;
               request.type_filling = ORDER_FILLING_FOK;
               
               if(!OrderSend(request, result))
               {
                  Print("Erreur fermeture position: ", GetLastError());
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
   for(int i = 0; i < PositionsTotal(); i++)
   {
      if(PositionGetSymbol(i) == _Symbol && PositionGetInteger(POSITION_MAGIC) == MagicNumber)
      {
         count++;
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
   
   HistorySelect(0, TimeCurrent());
   
   for(int i = 0; i < HistoryDealsTotal(); i++)
   {
      ulong ticket = HistoryDealGetTicket(i);
      if(ticket > 0)
      {
         string symbol = HistoryDealGetString(ticket, DEAL_SYMBOL);
         long magic = HistoryDealGetInteger(ticket, DEAL_MAGIC);
         double profit = HistoryDealGetDouble(ticket, DEAL_PROFIT);
         
         if(symbol == _Symbol && magic == MagicNumber)
         {
            totalTrades++;
            if(profit > 0) winningTrades++;
            totalProfit += profit;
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
   }
}
