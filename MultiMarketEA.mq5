#property strict
#property description "Starter multi-market EA for Forex, Indices, and Futures"

input string InpAllowedSymbols = ""; // Optional CSV: e.g. EURUSD,US100,GER40,XAUUSD
input ENUM_TIMEFRAMES InpSignalTimeframe = PERIOD_M15;
input int InpFastMAPeriod = 9;
input int InpSlowMAPeriod = 21;
input double InpLotSize = 0.10;
input int InpStopLossPoints = 300;
input int InpTakeProfitPoints = 600;
input int InpDeviationPoints = 20;
input long InpMagicNumber = 260416;

int hFastMA = INVALID_HANDLE;
int hSlowMA = INVALID_HANDLE;
datetime gLastSignalBar = 0;

bool IsSymbolAllowed()
{
   if(StringLen(InpAllowedSymbols) == 0)
      return true;

   string parts[];
   int count = StringSplit(InpAllowedSymbols, ',', parts);
   for(int i = 0; i < count; i++)
   {
      string s = parts[i];
      StringTrimLeft(s);
      StringTrimRight(s);
      if(StringCompare(s, _Symbol, false) == 0)
         return true;
   }

   return false;
}

bool HasOpenPosition()
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;

      if(!PositionSelectByTicket(ticket))
         continue;

      string symbol = PositionGetString(POSITION_SYMBOL);
      long magic = PositionGetInteger(POSITION_MAGIC);
      if(symbol == _Symbol && magic == InpMagicNumber)
         return true;
   }
   return false;
}

bool IsNewSignalBar()
{
   datetime currentBar = iTime(_Symbol, InpSignalTimeframe, 0);
   if(currentBar == 0)
      return false;

   if(currentBar == gLastSignalBar)
      return false;

   gLastSignalBar = currentBar;
   return true;
}

bool GetSignal(bool &buySignal, bool &sellSignal)
{
   buySignal = false;
   sellSignal = false;

   double fast[3], slow[3];
   ResetLastError();
   if(CopyBuffer(hFastMA, 0, 0, 3, fast) < 3)
   {
      Print("Fast MA CopyBuffer failed. Error: ", GetLastError());
      return false;
   }
   ResetLastError();
   if(CopyBuffer(hSlowMA, 0, 0, 3, slow) < 3)
   {
      Print("Slow MA CopyBuffer failed. Error: ", GetLastError());
      return false;
   }

   bool crossedUp = (fast[2] < slow[2] && fast[1] > slow[1]);
   bool crossedDown = (fast[2] > slow[2] && fast[1] < slow[1]);

   buySignal = crossedUp;
   sellSignal = crossedDown;

   return true;
}

void SubmitOrder(ENUM_ORDER_TYPE orderType)
{
   MqlTradeRequest req;
   MqlTradeResult res;
   ZeroMemory(req);
   ZeroMemory(res);

   double price = (orderType == ORDER_TYPE_BUY)
      ? SymbolInfoDouble(_Symbol, SYMBOL_ASK)
      : SymbolInfoDouble(_Symbol, SYMBOL_BID);

   req.action = TRADE_ACTION_DEAL;
   req.symbol = _Symbol;
   req.volume = InpLotSize;
   req.magic = InpMagicNumber;
   req.type = orderType;
   req.price = price;
   req.deviation = InpDeviationPoints;

   if(InpStopLossPoints > 0)
      req.sl = (orderType == ORDER_TYPE_BUY)
         ? price - InpStopLossPoints * _Point
         : price + InpStopLossPoints * _Point;

   if(InpTakeProfitPoints > 0)
      req.tp = (orderType == ORDER_TYPE_BUY)
         ? price + InpTakeProfitPoints * _Point
         : price - InpTakeProfitPoints * _Point;

   if(!OrderSend(req, res))
      Print("OrderSend failed. Error: ", GetLastError());
}

int OnInit()
{
   hFastMA = iMA(_Symbol, InpSignalTimeframe, InpFastMAPeriod, 0, MODE_EMA, PRICE_CLOSE);
   hSlowMA = iMA(_Symbol, InpSignalTimeframe, InpSlowMAPeriod, 0, MODE_EMA, PRICE_CLOSE);

   if(hFastMA == INVALID_HANDLE || hSlowMA == INVALID_HANDLE)
      return INIT_FAILED;

   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   if(hFastMA != INVALID_HANDLE)
      IndicatorRelease(hFastMA);
   if(hSlowMA != INVALID_HANDLE)
      IndicatorRelease(hSlowMA);
}

void OnTick()
{
   if(!IsSymbolAllowed())
      return;

   if(!IsNewSignalBar())
      return;

   if(HasOpenPosition())
      return;

   bool buySignal = false;
   bool sellSignal = false;
   if(!GetSignal(buySignal, sellSignal))
      return;

   if(buySignal)
      SubmitOrder(ORDER_TYPE_BUY);
   else if(sellSignal)
      SubmitOrder(ORDER_TYPE_SELL);
}
