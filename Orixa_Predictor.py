#!/usr/bin/env python3
"""
ORIXA PREDICTOR - Script de prédiction pour MetaTrader 5
Analyse les marchés et prédit les meilleurs moments pour trader
"""

import pandas as pd
import numpy as np
from datetime import datetime, timedelta
import warnings
warnings.filterwarnings('ignore')

class OrixaPredictor:
    """Prédicteur de signaux de trading"""
    
    def __init__(self, capital=1000):
        self.capital = capital
        self.position_size = capital * 0.01  # 1% par position
        self.max_positions = 5
        self.risk_reward_ratio = 2.0  # 1:2
        
    def predict_signal(self, symbol="EURUSD", timeframe="M15"):
        """Prédit le signal de trading"""
        print(f"🔮 Prédiction pour {symbol} ({timeframe})")
        print("=" * 50)
        
        # Simulation de données (dans la vraie vie, connectez-vous à MT5)
        np.random.seed(42)
        dates = pd.date_range(end=datetime.now(), periods=100, freq='15min')
        
        # Générer des données de prix réalistes
        prices = np.cumprod(1 + np.random.randn(100) * 0.0005) * 1.1000
        prices = np.round(prices, 5)
        
        # Créer DataFrame
        df = pd.DataFrame({
            'open': prices * 0.999,
            'high': prices * 1.001,
            'low': prices * 0.998,
            'close': prices,
            'volume': np.random.randint(100, 1000, 100)
        }, index=dates)
        
        # Calculer les indicateurs
        df['sma_5'] = df['close'].rolling(5).mean()
        df['sma_20'] = df['close'].rolling(20).mean()
        df['sma_50'] = df['close'].rolling(50).mean()
        
        # RSI
        delta = df['close'].diff()
        gain = (delta.where(delta > 0, 0)).rolling(14).mean()
        loss = (-delta.where(delta < 0, 0)).rolling(14).mean()
        rs = gain / loss
        df['rsi'] = 100 - (100 / (1 + rs))
        
        # Dernières valeurs
        last_close = df['close'].iloc[-1]
        sma_5 = df['sma_5'].iloc[-1]
        sma_20 = df['sma_20'].iloc[-1]
        sma_50 = df['sma_50'].iloc[-1]
        rsi = df['rsi'].iloc[-1]
        
        # Calculer le score
        score = 0
        
        # Tendances
        if sma_5 > sma_20 > sma_50:
            score += 3
            trend = "HAUSSIÈRE FORTE"
        elif sma_5 < sma_20 < sma_50:
            score -= 3
            trend = "BAISSIÈRE FORTE"
        elif sma_5 > sma_20:
            score += 1
            trend = "HAUSSIÈRE FAIBLE"
        else:
            score -= 1
            trend = "BAISSIÈRE FAIBLE"
        
        # RSI
        if rsi < 30:
            score += 2
            rsi_signal = "SURVENTE (ACHAT)"
        elif rsi > 70:
            score -= 2
            rsi_signal = "SURACHAT (VENTE)"
        else:
            score += 0.5 if rsi > 50 else -0.5
            rsi_signal = "NEUTRE"
        
        # Décision
        if score >= 3:
            signal = "ACHAT"
            confidence = "ÉLEVÉE"
            entry_price = last_close + 0.0001
            stop_loss = entry_price - 0.0020
            take_profit = entry_price + 0.0040
        elif score <= -3:
            signal = "VENTE"
            confidence = "ÉLEVÉE"
            entry_price = last_close - 0.0001
            stop_loss = entry_price + 0.0020
            take_profit = entry_price - 0.0040
        else:
            signal = "ATTENDRE"
            confidence = "FAIBLE"
            entry_price = stop_loss = take_profit = 0
        
        # Affichage
        print(f"📊 DERNIÈRE CÔTATION:")
        print(f"   Prix: {last_close:.5f}")
        print(f"   Tendance: {trend}")
        print(f"   RSI: {rsi:.1f} - {rsi_signal}")
        print(f"   Score: {score:.1f}/5")
        print(f"   Confiance: {confidence}")
        
        if signal != "ATTENDRE":
            print(f"\n🎯 SIGNAL: {signal}")
            print(f"💵 Prix d'entrée: {entry_price:.5f}")
            print(f"🛑 Stop Loss: {stop_loss:.5f}")
            print(f"✅ Take Profit: {take_profit:.5f}")
            
            # Calculer le profit potentiel
            lot_size = self.position_size / 100000  # Pour Forex
            if signal == "ACHAT":
                potential_profit = (take_profit - entry_price) * lot_size * 100000
                potential_loss = (entry_price - stop_loss) * lot_size * 100000
            else:
                potential_profit = (entry_price - take_profit) * lot_size * 100000
                potential_loss = (stop_loss - entry_price) * lot_size * 100000
            
            print(f"\n💰 ANALYSE RISQUE/PROFIT:")
            print(f"   Profit potentiel: ${potential_profit:.2f}")
            print(f"   Risque: ${potential_loss:.2f}")
            print(f"   Ratio R/R: {potential_profit/potential_loss:.2f}")
            print(f"   % du capital: {(potential_profit/self.capital*100):.1f}%")
            
            # Recommandation de position
            print(f"\n📈 RECOMMANDATION:")
            print(f"   Ouvrir position {signal}")
            print(f"   Taille: 1% du capital (${self.position_size:.2f})")
            print(f"   SL: {abs(stop_loss-entry_price)*10000:.0f} pips")
            print(f"   TP: {abs(take_profit-entry_price)*10000:.0f} pips")
        
        return signal, score
    
    def calculate_portfolio_risk(self, positions=5):
        """Calcule le risque du portefeuille"""
        print(f"\n📊 ANALYSE RISQUE PORTEFEUILLE")
        print("=" * 50)
        
        risk_per_trade = self.capital * 0.01  # 1% par trade
        total_risk = risk_per_trade * positions
        
        print(f"Capital: ${self.capital:.2f}")
        print(f"Risque par trade: ${risk_per_trade:.2f} (1%)")
        print(f"Positions max: {positions}")
        print(f"Risque total: ${total_risk:.2f} ({total_risk/self.capital*100:.1f}%)")
        
        # Scénarios
        print(f"\n🎯 SCÉNARIOS:")
        
        # Scénario optimiste (60% win rate)
        winning_trades = int(positions * 0.6)
        losing_trades = positions - winning_trades
        
        avg_win = risk_per_trade * 2  # Ratio 1:2
        avg_loss = risk_per_trade
        
        total_profit = (winning_trades * avg_win) - (losing_trades * avg_loss)
        
        print(f"Scénario optimiste (60% win rate):")
        print(f"  Trades gagnants: {winning_trades}")
        print(f"  Trades perdants: {losing_trades}")
        print(f"  Profit estimé: ${total_profit:.2f}")
        print(f"  ROI: {(total_profit/self.capital*100):.1f}%")
        
        # Scénario réaliste (55% win rate)
        winning_trades = int(positions * 0.55)
        losing_trades = positions - winning_trades
        
        total_profit = (winning_trades * avg_win) - (losing_trades * avg_loss)
        
        print(f"\nScénario réaliste (55% win rate):")
        print(f"  Trades gagnants: {winning_trades}")
        print(f"  Trades perdants: {losing_trades}")
        print(f"  Profit estimé: ${total_profit:.2f}")
        print(f"  ROI: {(total_profit/self.capital*100):.1f}%")

def main():
    """Fonction principale"""
    print("=" * 60)
    print("🤖 ORIXA PREDICTOR - SYSTEME DE PREDICTION")
    print("=" * 60)
    
    capital = float(input("\n💰 Entrez votre capital ($): ") or "1000")
    
    predictor = OrixaPredictor(capital=capital)
    
    # Analyser plusieurs paires
    pairs = ["EUR/USD", "GBP/USD", "USD/JPY", "XAU/USD"]
    
    for pair in pairs:
        print(f"\n{'='*50}")
        signal, score = predictor.predict_signal(pair, "M15")
        
        if signal != "ATTENDRE":
            print(f"✅ {pair}: Signal {signal} (Score: {score:.1f})")
        else:
            print(f"⏸️  {pair}: Aucun signal clair (Score: {score:.1f})")
    
    # Analyse risque portefeuille
    predictor.calculate_portfolio_risk(positions=5)
    
    print(f"\n{'='*60}")
    print("📈 RÉSUMÉ DES RECOMMANDATIONS:")
    print("1. Utilisez 1% du capital par position")
    print("2. Maximum 5 positions simultanées")
    print("3. Ratio Stop Loss/Take Profit: 1:2")
    print("4. Stop Loss journalier: -5% du capital")
    print("5. Testez toujours sur compte démo d'abord")
    
    input("\n↵ Appuyez sur Entrée pour quitter...")

if __name__ == "__main__":
    main()
