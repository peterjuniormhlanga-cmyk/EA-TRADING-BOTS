# EA-TRADING-BOTS

Starter MetaTrader 5 Expert Advisor for:
- Forex
- Indices
- Futures

## Added baseline EA
- `MultiMarketEA.mq5`
- EMA crossover example (configurable timeframe)
- Configurable symbols (`InpAllowedSymbols` CSV)
- Basic risk controls (lot size, SL/TP, slippage, magic number)
- One open position per symbol/magic

## How to continue
1. Open `MultiMarketEA.mq5` in MetaEditor.
2. Compile and attach to your chart.
3. Set `InpAllowedSymbols` for your broker symbols (for example: `EURUSD,US100,GER40`).
4. Tune periods and risk inputs for your market/session.

> This is a starter template and should be forward-tested/demo-tested before live use.
