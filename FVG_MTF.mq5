//+------------------------------------------------------------------+
//|                                                      FVG_MTF.mq5 |
//|   Multi-timeframe Fair Value Gap tool                            |
//|   - Trend per timeframe (EMA + swing structure)                  |
//|   - FVG zones on the FVG timeframe (state: untouched/half/filled)|
//|   - Rule-based entry trigger on the entry timeframe              |
//|     (FVG or CHoCH after price taps an aligned FVG)               |
//|   - Candle timers, status panel, alerts                          |
//|   Shows conditions only. It never opens or closes trades.        |
//+------------------------------------------------------------------+
#property copyright   "FVG MTF"
#property version     "1.00"
#property description "FVG zones (HTF), trend per timeframe, rule-based entry triggers (LTF), candle timers and alerts."
#property description "Shows conditions only - it does not trade. Decisions and risk are yours."
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

#define PFX           "FVGMTF_"
#define TREND_UNKNOWN 99

enum ENUM_LANG
  {
   LANG_FA = 0, // Persian
   LANG_EN = 1  // English
  };

input group "Timeframes"
input ENUM_TIMEFRAMES InpTrendTF = PERIOD_H1;   // Trend timeframe (direction)
input ENUM_TIMEFRAMES InpFvgTF   = PERIOD_H1;   // FVG timeframe (zones)
input ENUM_TIMEFRAMES InpMidTF   = PERIOD_M15;  // Middle timeframe (panel only)
input ENUM_TIMEFRAMES InpHigherTF = PERIOD_H4;   // Higher timeframe (panel only)
input ENUM_TIMEFRAMES InpEntryTF = PERIOD_M5;   // Entry timeframe (trigger)

input group "Trend"
input int    InpEMAPeriod   = 200;    // EMA period
input int    InpSwingLen    = 3;      // Swing strength for structure (bars each side)
input bool   InpStrictTrend = false;  // Strict: EMA and structure must both agree

input group "FVG"
input int    InpFvgLookback = 300;    // Bars to scan on FVG timeframe
input double InpMinGapATR   = 0.20;   // Minimum gap size as fraction of ATR (0 = off)
input int    InpATRPeriod   = 14;     // ATR period
input int    InpMaxFvg      = 15;     // Max unfilled FVGs to draw
input bool   InpOnlyAligned = true;   // Only FVGs in trend direction are active
input bool   InpShowFilled  = false;  // Draw filled FVGs (faded)
input bool   InpShowCE      = true;   // Draw 50% (CE) line
input bool   InpShowIdm     = true;   // Mark inducement (IDM) swings: unfilled FVG just beyond a swing
input int    InpIdmBars     = 30;     // FVG must have formed within N bars before the swing
input color  InpIdmColor    = clrDarkOrange; // IDM label color

input group "Higher-timeframe FVG"
input bool   InpShowHtfFvg  = true;        // Draw higher-timeframe FVGs (toggle with on-chart button)
input ENUM_TIMEFRAMES InpHtfFvgTF = PERIOD_H4; // Higher FVG timeframe
input int    InpHtfLookback = 200;         // Bars to scan on higher FVG timeframe
input int    InpHtfMax      = 4;           // Max unfilled higher FVGs to draw
input color  InpHtfBullColor = clrSeaGreen;  // Higher bullish FVG color
input color  InpHtfBearColor = clrIndianRed; // Higher bearish FVG color
input bool   InpRequireHtfConf = false;    // Entry only from FVGs inside a same-direction higher FVG

input group "Entry"
input bool   InpConfFVG         = true;  // Confirm: FVG on entry timeframe
input bool   InpConfCHoCH       = true;  // Confirm: CHoCH (close beyond last swing)
input bool   InpConfEngulf      = true;  // Confirm: engulfing candle
input bool   InpConfHammer      = true;  // Confirm: hammer/shooting star + close beyond it
input double InpHammerRatio     = 2.0;   // Hammer: min wick / body ratio
input int    InpEntrySwing      = 2;     // Swing strength for CHoCH on entry timeframe
input int    InpEntryBars       = 6000;  // Bars to load on entry timeframe
input double InpRR              = 2.0;   // Reward:Risk for TP
input int    InpSLBufferPts     = 30;    // SL buffer beyond the FVG (points)
input int    InpSignalExtend    = 24;    // Entry/SL/TP line length (entry bars)
input int    InpMaxSignals      = 3;     // Signals to draw (latest N, 0 = none)
input bool   InpPartial         = true;  // Close half at TP1 and move SL to entry
input double InpTP1R            = 1.0;   // TP1 distance in R

input group "Strategy filters"
input bool   InpUseSession  = true;      // Session filter (server time hours)
input int    InpSessStart   = 9;         // Session start hour (server time)
input int    InpSessEnd     = 21;        // Session end hour (server time)
input bool   InpUseNews     = true;      // Skip signals near high-impact news
input int    InpNewsMins    = 30;        // Minutes before/after news
input string InpNewsCurrency = "USD";    // News currency
input bool   InpUsePD       = true;      // Buy in discount / sell in premium
input int    InpPDBars      = 50;        // Range bars for discount/premium (FVG timeframe)
input bool   InpRequireCE   = false;     // Price must reach the FVG 50% line first
input bool   InpRequireSweep = false;    // Price must sweep a prior entry-TF swing (liquidity) before confirming
input int    InpSweepLookback = 40;      // Bars before the tap to look for that swing
input bool   InpEntryOnRetest = false;   // Enter on a pullback into the confirmation leg, not at its close
input double InpRetestLevel = 0.5;       // Retest depth into the leg (0.5 = 50%)
input int    InpRetestBars  = 24;        // Entry-TF bars to wait for the retest
input int    InpMaxSLPts    = 0;         // Max SL distance in points (0 = off)

input group "Alerts"
input bool   InpAlertPopup = true;   // Popup alert
input bool   InpAlertSound = true;   // Sound (when popup is off)
input bool   InpAlertPush  = false;  // Push notification to phone
input bool   InpAlertTouch = true;   // Alert when price enters an active FVG

input group "Display"
input bool   InpPanelTrendOnly = true;  // Panel shows trends only
input bool   InpRememberPos = true;     // Remember dragged panel positions
input bool   InpShowTrendBox = true;    // Show trend panel (toggle with on-chart button)
input bool   InpShowButtons = true;     // On-chart button to show/hide the trend panel
input bool   InpCandleTimer = true;     // Candle timer next to the live candle
input color  InpTimerColor  = clrDodgerBlue; // Candle timer color
input int    InpTimerFontSize = 11;     // Candle timer font size
input string InpTimerFont   = "Vazirmatn"; // Candle timer font
input ENUM_LANG InpLang     = LANG_EN;  // Panel language
input string InpFont        = "Vazirmatn"; // Font
input int    InpFontSize    = 10;       // Font size
input int    InpPanelX      = 10;       // Panel X
input int    InpPanelY      = 25;       // Panel Y
input color  InpBullColor   = C'38,166,154';  // Bullish color
input color  InpBearColor   = C'239,83,80';   // Bearish color
input color  InpFilledColor = C'160,160,160'; // Filled FVG color
input color  InpPanelBg     = C'25,25,35';    // Panel background
input color  InpPanelText   = clrWhite;       // Panel text

//--- types
struct FVG
  {
   int               dir;      // +1 bullish, -1 bearish
   double            top;
   double            bottom;
   datetime          t0;       // middle candle time (box start)
   datetime          formed;   // close time of the 3rd candle
   int               state;    // 0 untouched, 1 touched, 2 half, 3 filled
   datetime          tFill;
   bool              aligned;  // FVG direction matched the trend when it formed
   bool              live;     // FVG direction matches the current trend
   bool              htfConf;  // lies inside a same-direction higher-timeframe FVG
   bool              hasSig;
   int               sigType;  // main confirmation type (CF_*)
   int               sigMask;  // all confirmation types that fired on the signal bar
   datetime          sigTime;
   datetime          tapTime;
   double            entry;
   double            sl;
   double            tp;
  };

//--- globals
FVG             g_fvg[];
int             g_nFvg = 0;
MqlRates        g_e[];
int             g_en = 0;
ENUM_TIMEFRAMES g_tfs[4];   // 0 trend, 1 middle, 2 entry, 3 higher (panel only)
ENUM_TIMEFRAMES g_fvgTF;
int             g_hEMA[4];
int             g_hATR = INVALID_HANDLE;
int             g_hATRh = INVALID_HANDLE;   // ATR on the higher FVG timeframe
ENUM_TIMEFRAMES g_htfFvgTF;

struct HFVG
  {
   int      dir;
   double   top;
   double   bottom;
   datetime t0;
   datetime formed;
   int      state;      // 0 untouched, 1 touched, 2 half, 3 filled
   datetime tFill;
  };
HFVG            g_hf[];
int             g_nh = 0;
int             g_score[4];
int             g_htfDir = 0;
datetime        g_lastEntryBar = 0;
datetime        g_lastFvgBar = 0;
ulong           g_lastFull = 0;
bool            g_ready = false;
bool            g_alertInit = false;
datetime        g_lastSigAlert = 0;
string          g_lastTouchKey = "";
bool            g_touchInit = false;

//+------------------------------------------------------------------+
//--- Persian shaping: MetaTrader under Wine does not join Arabic-script letters,
//--- so letters are converted to their contextual presentation forms here.
//--- columns: base, isolated, final, initial, medial (0 = right-joining only)
ushort g_shape[][5] =
  {
     {0x0621, 0xFE80, 0xFE80, 0,      0},
     {0x0622, 0xFE81, 0xFE82, 0,      0},
     {0x0623, 0xFE83, 0xFE84, 0,      0},
     {0x0624, 0xFE85, 0xFE86, 0,      0},
     {0x0625, 0xFE87, 0xFE88, 0,      0},
     {0x0626, 0xFE89, 0xFE8A, 0xFE8B, 0xFE8C},
     {0x0627, 0xFE8D, 0xFE8E, 0,      0},
     {0x0628, 0xFE8F, 0xFE90, 0xFE91, 0xFE92},
     {0x067E, 0xFB56, 0xFB57, 0xFB58, 0xFB59},
     {0x062A, 0xFE95, 0xFE96, 0xFE97, 0xFE98},
     {0x062B, 0xFE99, 0xFE9A, 0xFE9B, 0xFE9C},
     {0x062C, 0xFE9D, 0xFE9E, 0xFE9F, 0xFEA0},
     {0x0686, 0xFB7A, 0xFB7B, 0xFB7C, 0xFB7D},
     {0x062D, 0xFEA1, 0xFEA2, 0xFEA3, 0xFEA4},
     {0x062E, 0xFEA5, 0xFEA6, 0xFEA7, 0xFEA8},
     {0x062F, 0xFEA9, 0xFEAA, 0,      0},
     {0x0630, 0xFEAB, 0xFEAC, 0,      0},
     {0x0631, 0xFEAD, 0xFEAE, 0,      0},
     {0x0632, 0xFEAF, 0xFEB0, 0,      0},
     {0x0698, 0xFB8A, 0xFB8B, 0,      0},
     {0x0633, 0xFEB1, 0xFEB2, 0xFEB3, 0xFEB4},
     {0x0634, 0xFEB5, 0xFEB6, 0xFEB7, 0xFEB8},
     {0x0635, 0xFEB9, 0xFEBA, 0xFEBB, 0xFEBC},
     {0x0636, 0xFEBD, 0xFEBE, 0xFEBF, 0xFEC0},
     {0x0637, 0xFEC1, 0xFEC2, 0xFEC3, 0xFEC4},
     {0x0638, 0xFEC5, 0xFEC6, 0xFEC7, 0xFEC8},
     {0x0639, 0xFEC9, 0xFECA, 0xFECB, 0xFECC},
     {0x063A, 0xFECD, 0xFECE, 0xFECF, 0xFED0},
     {0x0641, 0xFED1, 0xFED2, 0xFED3, 0xFED4},
     {0x0642, 0xFED5, 0xFED6, 0xFED7, 0xFED8},
     {0x06A9, 0xFB8E, 0xFB8F, 0xFB90, 0xFB91},
     {0x0643, 0xFED9, 0xFEDA, 0xFEDB, 0xFEDC},
     {0x06AF, 0xFB92, 0xFB93, 0xFB94, 0xFB95},
     {0x0644, 0xFEDD, 0xFEDE, 0xFEDF, 0xFEE0},
     {0x0645, 0xFEE1, 0xFEE2, 0xFEE3, 0xFEE4},
     {0x0646, 0xFEE5, 0xFEE6, 0xFEE7, 0xFEE8},
     {0x0647, 0xFEE9, 0xFEEA, 0xFEEB, 0xFEEC},
     {0x0648, 0xFEED, 0xFEEE, 0,      0},
     {0x06CC, 0xFBFC, 0xFBFD, 0xFBFE, 0xFBFF},
     {0x064A, 0xFEF1, 0xFEF2, 0xFEF3, 0xFEF4}
  };

int ShapeRow(const ushort c)
  {
   for(int i = 0; i < ArrayRange(g_shape, 0); i++)
      if(g_shape[i][0] == c)
         return i;
   return -1;
  }

bool JoinsNext(const ushort c)   // letter can connect to the following letter
  {
   int r = ShapeRow(c);
   return r >= 0 && g_shape[r][3] != 0;
  }

bool JoinsPrev(const ushort c)   // letter can connect to the preceding letter
  {
   int r = ShapeRow(c);
   return r >= 0 && c != 0x0621;
  }

string Shape(const string s)
  {
   int n = StringLen(s);
   string out = "";
   for(int i = 0; i < n; i++)
     {
      ushort c = StringGetCharacter(s, i);
      if(c == 0x200C)                    // ZWNJ: breaks the join, not printed
         continue;
      int r = ShapeRow(c);
      if(r < 0)
        {
         out += ShortToString(c);
         continue;
        }
      ushort prev = i > 0 ? StringGetCharacter(s, i - 1) : 0;
      ushort next = i + 1 < n ? StringGetCharacter(s, i + 1) : 0;
      bool p = JoinsNext(prev);

      // lam + alef ligatures
      if(c == 0x0644 && (next == 0x0627 || next == 0x0622))
        {
         ushort lig;
         if(next == 0x0627)
            lig = p ? (ushort)0xFEFC : (ushort)0xFEFB;
         else
            lig = p ? (ushort)0xFEF6 : (ushort)0xFEF5;
         out += ShortToString(lig);
         i++;
         continue;
        }

      bool dual = g_shape[r][3] != 0;
      bool nx = dual && JoinsPrev(next);
      ushort form;
      if(p && nx)
         form = g_shape[r][4];
      else
         if(p)
            form = g_shape[r][2];
         else
            if(nx)
               form = g_shape[r][3];
            else
               form = g_shape[r][1];
      out += ShortToString(form);
     }
   return out;
  }

string T(const string fa, const string en) { return (InpLang == LANG_FA) ? Shape(fa) : en; }

ENUM_TIMEFRAMES Tf(const ENUM_TIMEFRAMES tf) { return (tf == PERIOD_CURRENT) ? (ENUM_TIMEFRAMES)_Period : tf; }

string TfName(const ENUM_TIMEFRAMES tf) { return StringSubstr(EnumToString(Tf(tf)), 7); }

string Px(const double p) { return DoubleToString(p, _Digits); }

color Blend(const color c, const double k)
  {
   int r = (int)(c & 0xFF), g = (int)((c >> 8) & 0xFF), b = (int)((c >> 16) & 0xFF);
   r = (int)(r + (255 - r) * k);
   g = (int)(g + (255 - g) * k);
   b = (int)(b + (255 - b) * k);
   return (color)(r | (g << 8) | (b << 16));
  }

//+------------------------------------------------------------------+
int OnInit()
  {
   g_tfs[0] = Tf(InpTrendTF);
   g_tfs[1] = Tf(InpMidTF);
   g_tfs[2] = Tf(InpEntryTF);
   g_tfs[3] = Tf(InpHigherTF);
   g_fvgTF  = Tf(InpFvgTF);

   for(int i = 0; i < 4; i++)
     {
      g_score[i] = TREND_UNKNOWN;
      g_hEMA[i]  = iMA(_Symbol, g_tfs[i], InpEMAPeriod, 0, MODE_EMA, PRICE_CLOSE);
      if(g_hEMA[i] == INVALID_HANDLE)
        {
         Print("FVG MTF: cannot create EMA handle for ", TfName(g_tfs[i]));
         return INIT_FAILED;
        }
     }
   g_hATR = iATR(_Symbol, g_fvgTF, InpATRPeriod);
   g_htfFvgTF = Tf(InpHtfFvgTF);
   g_hATRh = iATR(_Symbol, g_htfFvgTF, InpATRPeriod);
   if(g_hATR == INVALID_HANDLE)
     {
      Print("FVG MTF: cannot create ATR handle");
      return INIT_FAILED;
     }
   if(PeriodSeconds(g_tfs[2]) >= PeriodSeconds(g_fvgTF))
      Print("FVG MTF: entry timeframe should be lower than the FVG timeframe");

   IndicatorSetString(INDICATOR_SHORTNAME, "FVG MTF");
   LoadPositions();
   LoadShowState();
   ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);
   EventSetTimer(1);
   return INIT_SUCCEEDED;
  }

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   EventKillTimer();
   ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
   ObjectsDeleteAll(0, PFX);
   for(int i = 0; i < 4; i++)
      if(g_hEMA[i] != INVALID_HANDLE)
         IndicatorRelease(g_hEMA[i]);
   if(g_hATR != INVALID_HANDLE)
      IndicatorRelease(g_hATR);
   if(g_hATRh != INVALID_HANDLE)
      IndicatorRelease(g_hATRh);
   ChartRedraw();
  }

//+------------------------------------------------------------------+
int OnCalculate(const int rates_total, const int prev_calculated,
                const datetime &time[], const double &open[], const double &high[],
                const double &low[], const double &close[], const long &tick_volume[],
                const long &volume[], const int &spread[])
  {
   Tick();
   return rates_total;
  }

void OnTimer() { Tick(); }

//+------------------------------------------------------------------+
void Tick()
  {
   datetime eb  = iTime(_Symbol, g_tfs[2], 0);
   datetime fb  = iTime(_Symbol, g_fvgTF, 0);
   ulong    now = GetTickCount64();
   bool need = !g_ready || eb != g_lastEntryBar || fb != g_lastFvgBar || now - g_lastFull >= 15000;
   if(need && FullUpdate())
     {
      g_lastEntryBar = eb;
      g_lastFvgBar   = fb;
      g_lastFull     = now;
      g_ready        = true;
     }
   if(g_ready)
      CheckTouch();
   DrawCandleTimer();
   DrawPanel();
   ChartRedraw();
  }

//+------------------------------------------------------------------+
//| Trend                                                            |
//+------------------------------------------------------------------+
bool IsSwingHigh(const MqlRates &r[], const int j, const int L, const int n)
  {
   if(j - L < 0 || j + L >= n)
      return false;
   for(int m = 1; m <= L; m++)
     {
      if(r[j - m].high >= r[j].high)
         return false;   // newer bars
      if(r[j + m].high > r[j].high)
         return false;   // older bars
     }
   return true;
  }

bool IsSwingLow(const MqlRates &r[], const int j, const int L, const int n)
  {
   if(j - L < 0 || j + L >= n)
      return false;
   for(int m = 1; m <= L; m++)
     {
      if(r[j - m].low <= r[j].low)
         return false;
      if(r[j + m].low < r[j].low)
         return false;
     }
   return true;
  }

// -2 strong bear .. +2 strong bull, TREND_UNKNOWN if no data
int TrendScore(const ENUM_TIMEFRAMES tf, const int hEma)
  {
   MqlRates r[];
   ArraySetAsSeries(r, true);
   int need = MathMax(InpSwingLen * 2 + 60, 200);
   int n = CopyRates(_Symbol, tf, 0, need, r);
   if(n < InpSwingLen * 2 + 10)
      return TREND_UNKNOWN;
   double ema[];
   ArraySetAsSeries(ema, true);
   if(CopyBuffer(hEma, 0, 1, 1, ema) != 1)
      return TREND_UNKNOWN;

   int s = (r[1].close > ema[0]) ? 1 : -1;

   double sh[2], sl[2];
   int nh = 0, nl = 0;
   for(int j = InpSwingLen + 1; j < n - InpSwingLen && (nh < 2 || nl < 2); j++)
     {
      if(nh < 2 && IsSwingHigh(r, j, InpSwingLen, n))
         sh[nh++] = r[j].high;
      if(nl < 2 && IsSwingLow(r, j, InpSwingLen, n))
         sl[nl++] = r[j].low;
     }
   int st = 0;
   if(nh == 2 && nl == 2)
     {
      if(sh[0] > sh[1] && sl[0] > sl[1])
         st = 1;            // HH + HL
      else
         if(sh[0] < sh[1] && sl[0] < sl[1])
            st = -1;        // LH + LL
     }
   return s + st;
  }

int ScoreDir(const int score)
  {
   if(score == TREND_UNKNOWN)
      return 0;
   if(InpStrictTrend)
      return (score == 2) ? 1 : (score == -2 ? -1 : 0);
   return (score > 0) ? 1 : (score < 0 ? -1 : 0);
  }

string TrendName(const int score)
  {
   switch(score)
     {
      case  2: return T("صعودی قوی", "Strong bullish");
      case  1: return T("صعودی ضعیف", "Weak bullish");
      case  0: return T("خنثی / متناقض", "Neutral / mixed");
      case -1: return T("نزولی ضعیف", "Weak bearish");
      case -2: return T("نزولی قوی", "Strong bearish");
     }
   return T("در حال بارگذاری داده...", "Loading data...");
  }

color TrendColor(const int score)
  {
   int d = ScoreDir(score);
   if(score == TREND_UNKNOWN || d == 0)
      return clrSilver;
   return d > 0 ? InpBullColor : InpBearColor;
  }

string DirName(const int dir) { return dir > 0 ? T("صعودی", "bullish") : T("نزولی", "bearish"); }

string StateName(const int st)
  {
   switch(st)
     {
      case 0: return T("دست‌نخورده", "untouched");
      case 1: return T("لمس‌شده", "touched");
      case 2: return T("نصفه‌پر (50٪)", "half filled");
     }
   return T("پرشده", "filled");
  }

//+------------------------------------------------------------------+
//| FVG scan on FVG timeframe                                        |
//+------------------------------------------------------------------+
// higher-timeframe FVGs (kept with fill time so past confluence can be checked)
void ScanHtfFVG()
  {
   g_nh = 0;
   ArrayResize(g_hf, 0);
   MqlRates r[];
   ArraySetAsSeries(r, true);
   int n = CopyRates(_Symbol, g_htfFvgTF, 0, InpHtfLookback + 3, r);
   if(n < 5)
      return;
   double atr[];
   ArraySetAsSeries(atr, true);
   bool hasAtr = (g_hATRh != INVALID_HANDLE && CopyBuffer(g_hATRh, 0, 0, n, atr) == n);
   int per = PeriodSeconds(g_htfFvgTF);
   for(int i = 1; i + 2 < n; i++)
     {
      double minGap = (InpMinGapATR > 0 && hasAtr) ? atr[i + 1] * InpMinGapATR : 0.0;
      int dir = 0;
      double top = 0, bot = 0;
      if(r[i].low > r[i + 2].high && r[i].low - r[i + 2].high >= minGap)
        { dir = 1;  top = r[i].low;      bot = r[i + 2].high; }
      else
         if(r[i].high < r[i + 2].low && r[i + 2].low - r[i].high >= minGap)
           { dir = -1; top = r[i + 2].low; bot = r[i].high; }
      if(dir == 0)
         continue;
      HFVG h;
      ZeroMemory(h);
      h.dir = dir; h.top = top; h.bottom = bot;
      h.t0 = r[i + 1].time; h.formed = r[i].time + per;
      double mid = (top + bot) / 2.0;
      for(int j = i - 1; j >= 0; j--)
        {
         if(dir == 1)
           {
            if(r[j].low <= bot) { h.state = 3; h.tFill = r[j].time; break; }
            if(r[j].low <= mid) h.state = MathMax(h.state, 2);
            else if(r[j].low <= top) h.state = MathMax(h.state, 1);
           }
         else
           {
            if(r[j].high >= top) { h.state = 3; h.tFill = r[j].time; break; }
            if(r[j].high >= mid) h.state = MathMax(h.state, 2);
            else if(r[j].high >= bot) h.state = MathMax(h.state, 1);
           }
        }
      ArrayResize(g_hf, g_nh + 1, 32);
      g_hf[g_nh++] = h;                     // newest first
     }
  }

// FVG lies (at least partly) inside a same-direction higher FVG that existed and was unfilled when it formed
bool HtfConfluence(const int dir, const double top, const double bottom, const datetime formed)
  {
   for(int i = 0; i < g_nh; i++)
     {
      if(g_hf[i].dir != dir || g_hf[i].formed > formed)
         continue;
      if(g_hf[i].tFill != 0 && g_hf[i].tFill <= formed)
         continue;
      if(bottom <= g_hf[i].top && top >= g_hf[i].bottom)
         return true;
     }
   return false;
  }

bool ScanFVG()
  {
   g_nFvg = 0;
   ArrayResize(g_fvg, 0);

   MqlRates r[];
   ArraySetAsSeries(r, true);
   int n = CopyRates(_Symbol, g_fvgTF, 0, InpFvgLookback + 3, r);
   if(n < 5)
      return false;
   ArraySetAsSeries(g_fr, true);
   ArrayCopy(g_fr, r);
   g_fn = n;

   double atr[];
   ArraySetAsSeries(atr, true);
   bool hasAtr = (CopyBuffer(g_hATR, 0, 0, n, atr) == n);
   int per = PeriodSeconds(g_fvgTF);

   for(int i = 1; i + 2 < n; i++)          // i = 3rd candle (closed), i+2 = 1st candle
     {
      double minGap = (InpMinGapATR > 0 && hasAtr) ? atr[i + 1] * InpMinGapATR : 0.0;
      int dir = 0;
      double top = 0, bot = 0;
      if(r[i].low > r[i + 2].high && r[i].low - r[i + 2].high >= minGap)
        { dir = 1;  top = r[i].low;      bot = r[i + 2].high; }
      else
         if(r[i].high < r[i + 2].low && r[i + 2].low - r[i].high >= minGap)
           { dir = -1; top = r[i + 2].low; bot = r[i].high; }
      if(dir == 0)
         continue;

      FVG f;
      ZeroMemory(f);
      f.dir    = dir;
      f.top    = top;
      f.bottom = bot;
      f.t0     = r[i + 1].time;
      f.formed = r[i].time + per;
      f.state  = 0;
      double mid = (top + bot) / 2.0;

      for(int j = i - 1; j >= 0; j--)      // newer bars, including the live one
        {
         if(dir == 1)
           {
            if(r[j].low <= bot) { f.state = 3; f.tFill = r[j].time; break; }
            if(r[j].low <= mid) f.state = MathMax(f.state, 2);
            else if(r[j].low <= top) f.state = MathMax(f.state, 1);
           }
         else
           {
            if(r[j].high >= top) { f.state = 3; f.tFill = r[j].time; break; }
            if(r[j].high >= mid) f.state = MathMax(f.state, 2);
            else if(r[j].high >= bot) f.state = MathMax(f.state, 1);
           }
        }
      f.aligned = !InpOnlyAligned || dir == ScoreDir(TrendScoreAt(f.formed));
      f.live    = !InpOnlyAligned || dir == g_htfDir;
      f.htfConf = HtfConfluence(dir, top, bot, f.formed);

      ArrayResize(g_fvg, g_nFvg + 1, 64);
      g_fvg[g_nFvg++] = f;                 // newest first
     }
   return true;
  }

//+------------------------------------------------------------------+
//| Entry timeframe helpers (g_e is series: 0 = live bar)            |
//+------------------------------------------------------------------+
// largest index whose bar time >= t; -1 if data does not cover t
int FirstAtOrAfter(const datetime t)
  {
   if(g_en < 2 || g_e[0].time < t)
      return -1;
   if(g_e[g_en - 1].time >= t)
      return -1;               // history does not reach back far enough
   int lo = 0, hi = g_en - 1;  // g_e[lo].time >= t > g_e[hi].time
   while(hi - lo > 1)
     {
      int m = (lo + hi) / 2;
      if(g_e[m].time >= t)
         lo = m;
      else
         hi = m;
     }
   return lo;
  }

bool IsSwingHighE(const int j, const int L) { return IsSwingHigh(g_e, j, L, g_en); }
bool IsSwingLowE(const int j, const int L)  { return IsSwingLow(g_e, j, L, g_en); }

bool IsEntryFVG(const int k, const int dir)
  {
   if(k + 2 >= g_en)
      return false;
   if(dir == 1)
      return g_e[k].low > g_e[k + 2].high;
   return g_e[k].high < g_e[k + 2].low;
  }

// close of bar k is the first close beyond the most recent swing point
bool IsChoch(const int k, const int dir, const int tap)
  {
   int L = InpEntrySwing;
   int jmax = MathMin(tap + 20, g_en - L - 1);
   for(int j = k + 1 + L; j <= jmax; j++)
     {
      if(dir == 1 && IsSwingHighE(j, L))
        {
         double lvl = g_e[j].high;
         if(g_e[k].close <= lvl)
            return false;
         for(int m = j - 1; m > k; m--)
            if(g_e[m].close > lvl)
               return false;
         return true;
        }
      if(dir == -1 && IsSwingLowE(j, L))
        {
         double lvl = g_e[j].low;
         if(g_e[k].close >= lvl)
            return false;
         for(int m = j - 1; m > k; m--)
            if(g_e[m].close < lvl)
               return false;
         return true;
        }
     }
   return false;
  }

//--- confirmation types (bit index)
#define CF_FVG    0
#define CF_CHOCH  1
#define CF_ENGULF 2
#define CF_HAMMER 3
#define CF_COUNT  4

string TypeName(const int t)
  {
   switch(t)
     {
      case CF_FVG:    return "FVG";
      case CF_CHOCH:  return "CHoCH";
      case CF_ENGULF: return T("انگالفینگ", "Engulfing");
      case CF_HAMMER: return T("همر + تأیید", "Hammer + confirm");
     }
   return "?";
  }

string MaskNames(const int mask)
  {
   string s = "";
   for(int t = 0; t < CF_COUNT; t++)
      if(((mask >> t) & 1) != 0)
         s += (s == "" ? "" : " + ") + TypeName(t);
   return s;
  }

int EnabledMask()
  {
   int m = 0;
   if(InpConfFVG)    m |= 1 << CF_FVG;
   if(InpConfCHoCH)  m |= 1 << CF_CHOCH;
   if(InpConfEngulf) m |= 1 << CF_ENGULF;
   if(InpConfHammer) m |= 1 << CF_HAMMER;
   return m;
  }

// bar k engulfs the opposite-colored bar k+1
bool IsEngulf(const int k, const int dir)
  {
   if(k + 1 >= g_en)
      return false;
   MqlRates a = g_e[k + 1], b = g_e[k];
   if(dir == 1)
      return a.close < a.open && b.close > b.open && b.close >= a.open && b.open <= a.close;
   return a.close > a.open && b.close < b.open && b.close <= a.open && b.open >= a.close;
  }

// bar h is a hammer (dir 1) or shooting star (dir -1)
bool IsHammerBar(const int h, const int dir)
  {
   if(h >= g_en)
      return false;
   MqlRates c = g_e[h];
   double range = c.high - c.low;
   if(range <= 0)
      return false;
   double body  = MathMax(MathAbs(c.close - c.open), _Point);
   double lower = MathMin(c.open, c.close) - c.low;
   double upper = c.high - MathMax(c.open, c.close);
   if(dir == 1)
      return lower >= InpHammerRatio * body && lower >= 0.5 * range && upper <= 0.3 * range;
   return upper >= InpHammerRatio * body && upper >= 0.5 * range && lower <= 0.3 * range;
  }

// bar k closes beyond a hammer at k+1
bool IsHammerConf(const int k, const int dir)
  {
   if(!IsHammerBar(k + 1, dir))
      return false;
   if(dir == 1)
      return g_e[k].close > g_e[k + 1].high;
   return g_e[k].close < g_e[k + 1].low;
  }

//+------------------------------------------------------------------+
//| Strategy filters                                                 |
//+------------------------------------------------------------------+
MqlRates g_fr[];          // FVG timeframe rates (series)
int      g_fn = 0;
MqlRates g_tr[];          // trend timeframe rates (series)
double   g_trE[];         // trend EMA (series, aligned with g_tr)
int      g_tn = 0;
datetime g_news[];        // high-impact news times (server time)
int      g_nn = 0;
datetime g_newsLoaded = 0;
bool     g_newsOk = false;

// smallest index whose bar time <= t (bar containing t); -1 if none
int BarAt(const MqlRates &r[], const int n, const datetime t)
  {
   if(n == 0 || r[n - 1].time > t)
      return -1;
   int lo = 0, hi = n - 1;               // r[hi].time <= t
   if(r[0].time <= t)
      return 0;
   while(hi - lo > 1)
     {
      int m = (lo + hi) / 2;
      if(r[m].time <= t)
         hi = m;
      else
         lo = m;
     }
   return hi;
  }

bool LoadTrendHistory()
  {
   int need = (int)((long)InpFvgLookback * PeriodSeconds(g_fvgTF) / MathMax(1, PeriodSeconds(g_tfs[0]))) + InpEMAPeriod + 100;
   need = MathMax(need, 300);
   ArraySetAsSeries(g_tr, true);
   ArraySetAsSeries(g_trE, true);
   g_tn = CopyRates(_Symbol, g_tfs[0], 0, need, g_tr);
   if(g_tn <= 0)
      return false;
   int ne = CopyBuffer(g_hEMA[0], 0, 0, g_tn, g_trE);
   if(ne != g_tn)
     {
      g_tn = MathMin(g_tn, MathMax(ne, 0));
      return g_tn > InpSwingLen * 2 + 10;
     }
   return true;
  }

// trend score on the trend timeframe using only bars closed before time t
int TrendScoreAt(const datetime t)
  {
   int k = BarAt(g_tr, g_tn, t);
   if(k < 0)
      return TREND_UNKNOWN;
   k++;                                  // last closed bar before t
   int L = InpSwingLen;
   if(k + 2 * L + 5 >= g_tn)
      return TREND_UNKNOWN;
   int s = (g_tr[k].close > g_trE[k]) ? 1 : -1;
   double sh[2], sl[2];
   int nh = 0, nl = 0;
   for(int j = k + L; j < g_tn - L && j < k + 200 && (nh < 2 || nl < 2); j++)
     {
      if(nh < 2 && IsSwingHigh(g_tr, j, L, g_tn)) sh[nh++] = g_tr[j].high;
      if(nl < 2 && IsSwingLow(g_tr, j, L, g_tn))  sl[nl++] = g_tr[j].low;
     }
   int st = 0;
   if(nh == 2 && nl == 2)
     {
      if(sh[0] > sh[1] && sl[0] > sl[1]) st = 1;
      else if(sh[0] < sh[1] && sl[0] < sl[1]) st = -1;
     }
   return s + st;
  }

void LoadNews()
  {
   if(!InpUseNews)
      return;
   datetime now = TimeTradeServer();
   if(g_newsLoaded != 0 && now - g_newsLoaded < 3600)
      return;
   g_newsLoaded = now;
   g_nn = 0;
   ArrayResize(g_news, 0);
   datetime from = g_en > 0 ? g_e[g_en - 1].time : now - 86400 * 60;
   MqlCalendarValue vals[];
   int nv = CalendarValueHistory(vals, from, now + 86400 * 7, NULL, InpNewsCurrency);
   g_newsOk = nv >= 0;
   for(int i = 0; i < nv; i++)
     {
      MqlCalendarEvent ev;
      if(!CalendarEventById(vals[i].event_id, ev))
         continue;
      if(ev.importance != CALENDAR_IMPORTANCE_HIGH)
         continue;
      ArrayResize(g_news, g_nn + 1, 64);
      g_news[g_nn++] = vals[i].time;
     }
  }

bool NearNews(const datetime t)
  {
   long w = (long)InpNewsMins * 60;
   for(int i = 0; i < g_nn; i++)
      if(MathAbs((long)t - (long)g_news[i]) <= w)
         return true;
   return false;
  }

bool InSession(const datetime t)
  {
   MqlDateTime d;
   TimeToStruct(t, d);
   if(InpSessStart <= InpSessEnd)
      return d.hour >= InpSessStart && d.hour < InpSessEnd;
   return d.hour >= InpSessStart || d.hour < InpSessEnd;    // overnight window
  }

// buy only in the lower half (discount), sell only in the upper half (premium)
// of the range of the last InpPDBars closed bars on the FVG timeframe
bool InDiscountPremium(const int dir, const double price, const datetime t)
  {
   int k = BarAt(g_fr, g_fn, t);
   if(k < 0)
      return true;
   double hi = -DBL_MAX, lo = DBL_MAX;
   for(int j = k + 1; j <= k + InpPDBars && j < g_fn; j++)
     {
      hi = MathMax(hi, g_fr[j].high);
      lo = MathMin(lo, g_fr[j].low);
     }
   if(hi <= lo)
      return true;
   double mid = (hi + lo) / 2.0;
   return dir == 1 ? price <= mid : price >= mid;
  }

// which filter rejected a signal at time t (empty = passed)
string FilterReject(const FVG &f, const datetime t, const double e, const double s)
  {
   if(InpUseSession && !InSession(t))                 return "session";
   if(InpUseNews && NearNews(t))                      return "news";
   if(InpUsePD && !InDiscountPremium(f.dir, e, t))    return "pd";
   if(InpMaxSLPts > 0 && MathAbs(e - s) / _Point > InpMaxSLPts) return "sl";
   return "";
  }

// first confirmation (of the types in mask) after price taps the FVG
bool FindSignal(const FVG &f, const int mask, const bool useFilters, int &fired, datetime &sigTime,
                double &entry, double &sl, double &tp, datetime &tapTime)
  {
   fired = 0;
   tapTime = 0;
   if(mask == 0)
      return false;
   if(useFilters && InpRequireHtfConf && !f.htfConf)
      return false;
   int start = FirstAtOrAfter(f.formed);
   if(start < 1)
      return false;

   int tap = -1;
   for(int k = start; k >= 0; k--)
      if((f.dir == 1 && g_e[k].low <= f.top) || (f.dir == -1 && g_e[k].high >= f.bottom))
        { tap = k; break; }
   if(tap < 0)
      return false;
   tapTime = g_e[tap].time;

   double buf = InpSLBufferPts * _Point;
   double mid = (f.top + f.bottom) / 2.0;
   double ext = (f.dir == 1) ? g_e[tap].low : g_e[tap].high;

   // liquidity: the most recent entry-TF swing low (buy) / high (sell) before the tap
   double sweepLvl = 0;
   bool   needSweep = useFilters && InpRequireSweep;
   if(needSweep)
     {
      int L = InpEntrySwing;
      for(int j = tap + L + 1; j <= tap + InpSweepLookback && j < g_en - L; j++)
        {
         if(f.dir == 1 && IsSwingLowE(j, L))   { sweepLvl = g_e[j].low;  break; }
         if(f.dir == -1 && IsSwingHighE(j, L)) { sweepLvl = g_e[j].high; break; }
        }
      if(sweepLvl == 0)
         return false;                     // no liquidity level to sweep
     }
   for(int k = tap; k >= 1; k--)           // closed bars only
     {
      if(f.dir == 1)
        {
         ext = MathMin(ext, g_e[k].low);
         if(g_e[k].close < f.bottom)
            return false;                  // closed through the FVG: invalid
        }
      else
        {
         ext = MathMax(ext, g_e[k].high);
         if(g_e[k].close > f.top)
            return false;
        }
      if(useFilters && InpRequireCE && ((f.dir == 1 && ext > mid) || (f.dir == -1 && ext < mid)))
         continue;                         // price has not reached the 50% line yet
      if(needSweep && ((f.dir == 1 && ext >= sweepLvl) || (f.dir == -1 && ext <= sweepLvl)))
         continue;                         // liquidity not taken yet

      int m = 0;
      if((((mask >> CF_FVG) & 1) != 0)    && k + 2 <= tap && IsEntryFVG(k, f.dir))   m |= 1 << CF_FVG;
      if((((mask >> CF_CHOCH) & 1) != 0)  && IsChoch(k, f.dir, tap))                 m |= 1 << CF_CHOCH;
      if((((mask >> CF_ENGULF) & 1) != 0) && k + 1 <= tap && IsEngulf(k, f.dir))     m |= 1 << CF_ENGULF;
      if((((mask >> CF_HAMMER) & 1) != 0) && k + 1 <= tap && IsHammerConf(k, f.dir)) m |= 1 << CF_HAMMER;
      if(m == 0)
         continue;

      double e = g_e[k].close, s, t;
      int    fillBar = k;
      if(InpEntryOnRetest)
        {
         // limit order inside the confirmation leg (from the extreme to this bar's high/low)
         double legEnd = (f.dir == 1) ? g_e[k].high : g_e[k].low;
         double lim = legEnd - f.dir * InpRetestLevel * MathAbs(legEnd - ext);
         fillBar = -1;
         for(int j = k - 1; j >= 1 && j >= k - InpRetestBars; j--)
            if((f.dir == 1 && g_e[j].low <= lim) || (f.dir == -1 && g_e[j].high >= lim))
              { fillBar = j; break; }
         if(fillBar < 0)
            continue;                      // no retest in time: setup skipped
         e = lim;
        }
      if(f.dir == 1)
        {
         s = MathMin(ext, f.bottom) - buf;
         if(s >= e) continue;
         t = e + InpRR * (e - s);
        }
      else
        {
         s = MathMax(ext, f.top) + buf;
         if(s <= e) continue;
         t = e - InpRR * (s - e);
        }
      if(useFilters && FilterReject(f, g_e[fillBar].time, e, s) != "")
         continue;
      fired = m;
      sigTime = g_e[fillBar].time;
      entry = e;
      sl = s;
      tp = t;
      return true;
     }
   return false;
  }

void FindEntry(FVG &f)
  {
   int fired;
   datetime st, tt;
   double e, s, t;
   f.hasSig = FindSignal(f, EnabledMask(), true, fired, st, e, s, t, tt);
   f.tapTime = tt;
   if(!f.hasSig)
      return;
   f.sigMask = fired;
   for(int i = 0; i < CF_COUNT; i++)
      if(((fired >> i) & 1) != 0) { f.sigType = i; break; }
   f.sigTime = st;
   f.entry = e;
   f.sl = s;
   f.tp = t;
  }

// trade result in R. Returns 1 = TP, -1 = SL, 2 = breakeven after TP1, 0 = still open.
// With partial: half closes at TP1 and the stop moves to entry. SL is assumed first inside a bar.
int OutcomeR(const int dir, const datetime sigTime, const double entry, const double sl, const double tp,
             double &R, int &barsSince)
  {
   R = 0;
   barsSince = 0;
   int k = FirstAtOrAfter(sigTime);
   if(k < 0)
      return 0;
   barsSince = k;
   double risk = MathAbs(entry - sl);
   if(risk <= 0)
      return 0;
   double tp1 = entry + dir * InpTP1R * risk;
   bool half = false;
   for(int j = k - 1; j >= 0; j--)
     {
      double hi = g_e[j].high, lo = g_e[j].low;
      bool hitSL  = dir == 1 ? lo <= (half ? entry : sl) : hi >= (half ? entry : sl);
      bool hitTP  = dir == 1 ? hi >= tp : lo <= tp;
      bool hitTP1 = dir == 1 ? hi >= tp1 : lo <= tp1;
      if(!half)
        {
         if(hitSL) { R = -1; return -1; }
         if(hitTP) { R = InpPartial ? 0.5 * InpTP1R + 0.5 * InpRR : InpRR; return 1; }
         if(InpPartial && hitTP1) half = true;
        }
      else
        {
         if(hitSL) { R = 0.5 * InpTP1R; return 2; }
         if(hitTP) { R = 0.5 * InpTP1R + 0.5 * InpRR; return 1; }
        }
     }
   if(half)
      R = 0.5 * InpTP1R;                   // open, TP1 already banked
   return 0;
  }

int SigOutcome(const FVG &f, int &barsSince)
  {
   double R;
   return OutcomeR(f.dir, f.sigTime, f.entry, f.sl, f.tp, R, barsSince);
  }

int LatestSignal()
  {
   int best = -1;
   for(int i = 0; i < g_nFvg; i++)
      if(g_fvg[i].hasSig && (best < 0 || g_fvg[i].sigTime > g_fvg[best].sigTime))
         best = i;
   return best;
  }

bool FullUpdate()
  {
   for(int i = 0; i < 4; i++)
      g_score[i] = TrendScore(g_tfs[i], g_hEMA[i]);
   if(g_score[0] == TREND_UNKNOWN)
      return false;
   g_htfDir = ScoreDir(g_score[0]);

   ArraySetAsSeries(g_e, true);
   g_en = CopyRates(_Symbol, g_tfs[2], 0, InpEntryBars, g_e);
   if(g_en < 50)
      return false;
   if(!LoadTrendHistory())
      return false;
   LoadNews();
   ScanHtfFVG();
   if(!ScanFVG())
      return false;

   for(int i = 0; i < g_nFvg; i++)
      if(g_fvg[i].aligned)
         FindEntry(g_fvg[i]);


   DrawZones();
   CheckSignalAlert();
   return true;
  }

//+------------------------------------------------------------------+
//| Alerts                                                           |
//+------------------------------------------------------------------+
void Notify(const string msg)
  {
   string m = "FVG MTF " + _Symbol + ": " + msg;
   if(InpAlertPopup)
      Alert(m);
   else
      if(InpAlertSound)
         PlaySound("alert.wav");
   if(InpAlertPush)
      SendNotification(m);
  }

string SignalText(const FVG &f)
  {
   string side = f.dir == 1 ? "BUY" : "SELL";
   string how  = MaskNames(f.sigMask) + " " + TfName(g_tfs[2]);
   return T("شرایط قوانین برقرار شد: ", "Rule conditions met: ") + side + " (" + how + ")"
          + " | Entry " + Px(f.entry) + " | SL " + Px(f.sl) + " | TP " + Px(f.tp);
  }

void CheckSignalAlert()
  {
   int li = LatestSignal();
   datetime st = li >= 0 ? g_fvg[li].sigTime : 0;
   if(!g_alertInit)
     {
      g_lastSigAlert = st;                 // do not alert on history
      g_alertInit = true;
      return;
     }
   if(li >= 0 && st > g_lastSigAlert)
     {
      g_lastSigAlert = st;
      Notify(SignalText(g_fvg[li]));
     }
  }

int InsideIndex()
  {
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   for(int i = 0; i < g_nFvg; i++)
     {
      FVG f = g_fvg[i];
      if(!f.live || f.state == 3)
         continue;
      if(bid <= f.top && bid >= f.bottom)
         return i;
     }
   return -1;
  }

void CheckTouch()
  {
   int idx = InsideIndex();
   if(idx < 0)
      return;
   string key = IntegerToString((long)g_fvg[idx].t0) + "_" + IntegerToString(g_fvg[idx].dir);
   if(!g_touchInit)
     {
      g_lastTouchKey = key;
      g_touchInit = true;
      return;
     }
   if(key != g_lastTouchKey)
     {
      g_lastTouchKey = key;
      if(InpAlertTouch)
         Notify(T("قیمت وارد FVG ", "Price entered ") + DirName(g_fvg[idx].dir) + " "
                + TfName(g_fvgTF) + T(" شد. منتظر تأیید در ", " FVG. Wait for confirmation on ")
                + TfName(g_tfs[2]));
     }
  }

//+------------------------------------------------------------------+
//| Drawing                                                          |
//+------------------------------------------------------------------+
void ObjCommon(const string n)
  {
   ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, n, OBJPROP_HIDDEN, true);
  }

void DrawRect(const string n, datetime t1, double p1, datetime t2, double p2, color c, const string tip)
  {
   ObjectCreate(0, n, OBJ_RECTANGLE, 0, t1, p1, t2, p2);
   ObjectSetInteger(0, n, OBJPROP_COLOR, c);
   ObjectSetInteger(0, n, OBJPROP_FILL, true);
   ObjectSetInteger(0, n, OBJPROP_BACK, true);
   ObjectSetString(0, n, OBJPROP_TOOLTIP, tip);
   ObjCommon(n);
  }

void DrawSeg(const string n, datetime t1, double p, datetime t2, color c, int style, int width, const string tip)
  {
   ObjectCreate(0, n, OBJ_TREND, 0, t1, p, t2, p);
   ObjectSetInteger(0, n, OBJPROP_COLOR, c);
   ObjectSetInteger(0, n, OBJPROP_STYLE, style);
   ObjectSetInteger(0, n, OBJPROP_WIDTH, width);
   ObjectSetInteger(0, n, OBJPROP_RAY_RIGHT, false);
   ObjectSetInteger(0, n, OBJPROP_BACK, false);
   ObjectSetString(0, n, OBJPROP_TOOLTIP, tip);
   ObjCommon(n);
  }

void DrawTxt(const string n, datetime t, double p, const string txt, color c, ENUM_ANCHOR_POINT anchor)
  {
   ObjectCreate(0, n, OBJ_TEXT, 0, t, p);
   ObjectSetString(0, n, OBJPROP_TEXT, txt);
   ObjectSetString(0, n, OBJPROP_FONT, InpFont);
   ObjectSetInteger(0, n, OBJPROP_FONTSIZE, InpFontSize - 2);
   ObjectSetInteger(0, n, OBJPROP_COLOR, c);
   ObjectSetInteger(0, n, OBJPROP_ANCHOR, anchor);
   ObjCommon(n);
  }

void DrawSignal(const int i, const FVG &f)
  {
   string id = IntegerToString(i);
   datetime t2 = f.sigTime + PeriodSeconds(g_tfs[2]) * InpSignalExtend;
   string side = f.dir == 1 ? "BUY" : "SELL";
   string how  = MaskNames(f.sigMask) + " " + TfName(g_tfs[2]);
   string tip  = side + " | " + how + " | Entry " + Px(f.entry) + " SL " + Px(f.sl) + " TP " + Px(f.tp);

   string an = PFX + "Z_A" + id;
   ObjectCreate(0, an, f.dir == 1 ? OBJ_ARROW_BUY : OBJ_ARROW_SELL, 0, f.sigTime, f.entry);
   ObjectSetInteger(0, an, OBJPROP_COLOR, f.dir == 1 ? InpBullColor : InpBearColor);
   ObjectSetInteger(0, an, OBJPROP_WIDTH, 2);
   ObjectSetString(0, an, OBJPROP_TOOLTIP, tip);
   ObjCommon(an);

   DrawSeg(PFX + "Z_E" + id, f.sigTime, f.entry, t2, clrDodgerBlue, STYLE_SOLID, 2, tip);
   DrawSeg(PFX + "Z_S" + id, f.sigTime, f.sl,    t2, clrRed,        STYLE_DASH,  1, tip);
   DrawSeg(PFX + "Z_P" + id, f.sigTime, f.tp,    t2, clrGreen,      STYLE_DASH,  1, tip);
   if(InpPartial)
     {
      double tp1 = f.entry + f.dir * InpTP1R * MathAbs(f.entry - f.sl);
      DrawSeg(PFX + "Z_Q" + id, f.sigTime, tp1, t2, clrMediumSeaGreen, STYLE_DOT, 1, tip);
      DrawTxt(PFX + "Z_QL" + id, t2, tp1, " TP1 " + Px(tp1) + " (" + DoubleToString(InpTP1R, 1) + "R, BE)", clrMediumSeaGreen, ANCHOR_LEFT);
     }
   DrawTxt(PFX + "Z_EL" + id, t2, f.entry, " " + side + " " + Px(f.entry) + " (" + how + ")", clrDodgerBlue, ANCHOR_LEFT);
   DrawTxt(PFX + "Z_SL" + id, t2, f.sl,    " SL " + Px(f.sl), clrRed, ANCHOR_LEFT);
   DrawTxt(PFX + "Z_PL" + id, t2, f.tp,    " TP " + Px(f.tp) + " (1:" + DoubleToString(InpRR, 1) + ")", clrGreen, ANCHOR_LEFT);
  }

// higher-timeframe FVGs: dotted outline only, so they do not cover the chart
void DrawHtfZones(const datetime now)
  {
   if(!g_showH)
      return;
   string hn = TfName(g_htfFvgTF);
   int perH = PeriodSeconds(g_htfFvgTF);
   int drawn = 0;
   for(int i = 0; i < g_nh && drawn < InpHtfMax; i++)
     {
      HFVG h = g_hf[i];
      if(h.state == 3)
         continue;
      drawn++;
      string id = IntegerToString(i);
      color c = h.dir == 1 ? InpHtfBullColor : InpHtfBearColor;
      datetime t2 = now + perH * 2;
      string nm = PFX + "Z_H" + id;
      ObjectCreate(0, nm, OBJ_RECTANGLE, 0, h.t0, h.top, t2, h.bottom);
      ObjectSetInteger(0, nm, OBJPROP_COLOR, c);
      ObjectSetInteger(0, nm, OBJPROP_FILL, false);
      ObjectSetInteger(0, nm, OBJPROP_BACK, false);
      ObjectSetInteger(0, nm, OBJPROP_STYLE, STYLE_DOT);
      ObjectSetInteger(0, nm, OBJPROP_WIDTH, 1);
      ObjectSetString(0, nm, OBJPROP_TOOLTIP, hn + " FVG " + DirName(h.dir) + " | " + Px(h.bottom) + " - " + Px(h.top) + " | " + StateName(h.state));
      ObjCommon(nm);
      DrawTxt(PFX + "Z_HT" + id, t2, h.dir == 1 ? h.top : h.bottom,
              " " + hn + " FVG" + (h.dir == 1 ? " ▲" : " ▼"), c, h.dir == 1 ? ANCHOR_LEFT_LOWER : ANCHOR_LEFT_UPPER);
     }
  }

// Inducement (SMC): a swing low with an unfilled bullish FVG below it (or a swing high with a
// bearish FVG above it) is a weak swing; its stops are liquidity that price tends to take.
void DrawIdm()
  {
   if(!InpShowIdm || g_fn < 10)
      return;
   int L = InpSwingLen;
   int per = PeriodSeconds(g_fvgTF);
   int marks = 0;
   for(int j = L + 1; j < g_fn - L && j < 200 && marks < 15; j++)
     {
      int side = 0;
      if(IsSwingLow(g_fr, j, L, g_fn))       side = 1;
      else if(IsSwingHigh(g_fr, j, L, g_fn)) side = -1;
      if(side == 0)
         continue;
      double lvl = side == 1 ? g_fr[j].low : g_fr[j].high;
      datetime ts = g_fr[j].time;
      bool idm = false;
      for(int i = 0; i < g_nFvg && !idm; i++)
        {
         FVG v = g_fvg[i];
         if(v.dir != side || v.formed > ts || v.formed < ts - (long)InpIdmBars * per)
            continue;
         if(v.tFill != 0 && v.tFill <= ts)
            continue;
         if((side == 1 && v.top < lvl) || (side == -1 && v.bottom > lvl))
            idm = true;
        }
      if(!idm)
         continue;
      bool swept = false;
      for(int k = j - 1; k >= 0 && !swept; k--)
         swept = side == 1 ? g_fr[k].low < lvl : g_fr[k].high > lvl;
      marks++;
      string nm = PFX + "Z_I" + IntegerToString(j);
      DrawTxt(nm, ts, lvl, swept ? "IDM ✓" : "IDM", swept ? Blend(InpIdmColor, 0.5) : InpIdmColor,
              side == 1 ? ANCHOR_UPPER : ANCHOR_LOWER);
      ObjectSetString(0, nm, OBJPROP_TOOLTIP, T("القا (Inducement): زیر/بالای این سوینگ FVG پرنشده است؛ حد ضررهای آن نقدینگی است",
                      "Inducement: unfilled FVG beyond this swing; its stops are liquidity")
                      + (swept ? T(" | هانت شده", " | swept") : ""));
     }
  }

void DrawZones()
  {
   ObjectsDeleteAll(0, PFX + "Z_");
   datetime now = TimeTradeServer();
   int per = PeriodSeconds(g_fvgTF);
   DrawHtfZones(now);
   int unf = 0;
   string tfn = TfName(g_fvgTF);

   //--- time of the N-th latest signal: older ones are not drawn
   datetime sigCut = D'3000.01.01';
   if(InpMaxSignals > 0)
     {
      datetime st[];
      int ns = 0;
      for(int i = 0; i < g_nFvg; i++)
         if(g_fvg[i].hasSig)
           {
            ArrayResize(st, ns + 1);
            st[ns++] = g_fvg[i].sigTime;
           }
      if(ns > 0)
        {
         ArraySort(st);                       // ascending
         sigCut = st[MathMax(0, ns - InpMaxSignals)];
        }
     }

   for(int i = 0; i < g_nFvg; i++)
     {
      FVG f = g_fvg[i];
      bool filled = (f.state == 3);
      bool draw = filled ? InpShowFilled : (unf < InpMaxFvg);
      if(draw)
        {
         if(!filled)
            unf++;
         string id = IntegerToString(i);
         datetime t2 = filled ? f.tFill : now + per * 3;
         color base = f.dir == 1 ? InpBullColor : InpBearColor;
         color c = filled ? Blend(InpFilledColor, 0.5) : (f.live ? Blend(base, 0.6) : Blend(base, 0.85));
         string tip = tfn + " FVG " + DirName(f.dir) + " | " + Px(f.bottom) + " - " + Px(f.top)
                      + " | " + StateName(f.state)
                      + (f.live ? "" : T(" | خلاف روند (غیرفعال)", " | against trend (inactive)"));
         DrawRect(PFX + "Z_B" + id, f.t0, f.top, t2, f.bottom, c, tip);
         if(InpShowCE && !filled)
            DrawSeg(PFX + "Z_C" + id, f.t0, (f.top + f.bottom) / 2.0, t2, base, STYLE_DOT, 1, "CE 50% " + Px((f.top + f.bottom) / 2.0));
         DrawTxt(PFX + "Z_T" + id, f.t0, f.dir == 1 ? f.bottom : f.top,
                 tfn + " FVG" + (f.dir == 1 ? " ▲" : " ▼") + (f.htfConf ? " +" + TfName(g_htfFvgTF) : ""), base,
                 f.dir == 1 ? ANCHOR_LEFT_UPPER : ANCHOR_LEFT_LOWER);
        }
      if(f.hasSig && f.sigTime >= sigCut)
         DrawSignal(i, f);
     }
   DrawIdm();
   //--- recreate the panel afterwards so it is drawn on top of chart objects
   ObjectsDeleteAll(0, PFX + "PNL_");
  }

//+------------------------------------------------------------------+
//| Panel                                                            |
//+------------------------------------------------------------------+
string Rem(const ENUM_TIMEFRAMES tf)
  {
   datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 == 0)
      return "--:--";
   long left = (long)t0 + PeriodSeconds(tf) - (long)TimeTradeServer();
   if(left < 0)
      return T("بسته", "closed");
   int h = (int)(left / 3600), m = (int)((left % 3600) / 60), s = (int)(left % 60);
   return h > 0 ? StringFormat("%d:%02d:%02d", h, m, s) : StringFormat("%02d:%02d", m, s);
  }

void PushLine(string &lines[], color &cols[], int &n, const string txt, const color c)
  {
   ArrayResize(lines, n + 1);
   ArrayResize(cols, n + 1);
   lines[n] = txt;
   cols[n]  = c;
   n++;
  }

// MetaTrader shows at most 63 characters per label, so long lines are wrapped on spaces
// remaining time of the chart's own timeframe, drawn right of the live candle
void DrawCandleTimer()
  {
   string nm = PFX + "TMR";
   if(!InpCandleTimer)
     {
      ObjectDelete(0, nm);
      return;
     }
   ENUM_TIMEFRAMES tf = (ENUM_TIMEFRAMES)_Period;
   datetime t0 = iTime(_Symbol, tf, 0);
   if(t0 == 0)
      return;
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   datetime tx = t0 + PeriodSeconds(tf) * 2;
   string txt = "<  " + TfName(tf) + "  " + Rem(tf);
   if(ObjectFind(0, nm) < 0)
     {
      ObjectCreate(0, nm, OBJ_TEXT, 0, tx, bid);
      ObjectSetInteger(0, nm, OBJPROP_ANCHOR, ANCHOR_LEFT);
      ObjCommon(nm);
     }
   ObjectMove(0, nm, 0, tx, bid);
   ObjectSetString(0, nm, OBJPROP_TEXT, txt);
   ObjectSetString(0, nm, OBJPROP_FONT, InpTimerFont);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, InpTimerFontSize);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, InpTimerColor);
  }

void AddLine(string &lines[], color &cols[], int &n, const string txt, const color c)
  {
   const int maxLen = 58;
   if(StringLen(txt) <= maxLen)
     {
      PushLine(lines, cols, n, txt, c);
      return;
     }
   string words[];
   int nw = StringSplit(txt, ' ', words);
   string cur = "";
   bool first = true;
   for(int i = 0; i < nw; i++)
     {
      string w = words[i];
      string indent = first ? "" : "    ";
      string cand = (cur == "") ? indent + w : cur + " " + w;
      if(StringLen(cand) > maxLen && cur != "")
        {
         PushLine(lines, cols, n, cur, c);
         first = false;
         cur = "    " + w;
        }
      else
         cur = cand;
     }
   if(cur != "")
      PushLine(lines, cols, n, cur, c);
  }

void DrawPanel()
  {
   string lines[];
   color  cols[];
   int    n = 0;
   string eName = TfName(g_tfs[2]);
   string fName = TfName(g_fvgTF);
   string hName = TfName(g_tfs[0]);
   double bid   = SymbolInfoDouble(_Symbol, SYMBOL_BID);

   if(InpPanelTrendOnly)
     {
      int ord[4] = {3, 0, 1, 2};          // highest timeframe first
      for(int o = 0; o < 4; o++)
        {
         int i = ord[o];
         AddLine(lines, cols, n, T("روند ", "Trend ") + TfName(g_tfs[i]) + ":  " + TrendName(g_score[i]),
                 TrendColor(g_score[i]));
        }
     }
   else
     {
   AddLine(lines, cols, n, "FVG MTF  |  " + _Symbol + "  |  " + T("فقط شرایط را نشان می‌دهد، معامله نمی‌کند", "Shows conditions only, never trades"), clrGold);

   //--- timers (unique timeframes)
   ENUM_TIMEFRAMES tl[4];
   int nt = 0;
   ENUM_TIMEFRAMES cand[4];
   cand[0] = (ENUM_TIMEFRAMES)_Period;
   cand[1] = g_tfs[2];
   cand[2] = g_tfs[1];
   cand[3] = g_fvgTF;
   for(int i = 0; i < 4; i++)
     {
      bool dup = false;
      for(int j = 0; j < nt; j++)
         if(tl[j] == cand[i])
            dup = true;
      if(!dup)
         tl[nt++] = cand[i];
     }
   string tmr = T("تایمر بسته شدن کندل", "Candle closes in") + ":  ";
   for(int i = 0; i < nt; i++)
      tmr += TfName(tl[i]) + " " + Rem(tl[i]) + (i < nt - 1 ? "   |   " : "");
   AddLine(lines, cols, n, tmr, InpPanelText);

   //--- trends
   int ordF[4] = {3, 0, 1, 2};
   for(int o = 0; o < 4; o++)
     {
      int i = ordF[o];
      AddLine(lines, cols, n, T("روند ", "Trend ") + TfName(g_tfs[i]) + ":  " + TrendName(g_score[i]),
              TrendColor(g_score[i]));
     }

   int eDir = ScoreDir(g_score[2]);
   if(g_htfDir == 0)
      AddLine(lines, cols, n, T("هم‌جهتی: روند ", "Alignment: ") + hName + T(" مشخص نیست", " trend unclear"), clrSilver);
   else
      if(eDir == g_htfDir)
         AddLine(lines, cols, n, T("هم‌جهتی: ", "Alignment: ") + eName + T(" با ", " agrees with ") + hName + T(" هم‌جهت است", ""), clrLimeGreen);
      else
         AddLine(lines, cols, n, T("هم‌جهتی: ", "Alignment: ") + eName + T(" خلاف ", " against ") + hName + T(" است (پولبک یا تغییر روند)", " (pullback or reversal)"), clrOrange);

   //--- nearest active FVG
   int near = -1;
   double best = DBL_MAX;
   for(int i = 0; i < g_nFvg; i++)
     {
      FVG f = g_fvg[i];
      if(!f.live || f.state == 3)
         continue;
      double d;
      if(bid <= f.top && bid >= f.bottom)
         d = 0;
      else
         d = (bid > f.top) ? bid - f.top : f.bottom - bid;
      if(d < best)
        { best = d; near = i; }
     }
   if(near >= 0)
     {
      FVG f = g_fvg[near];
      string dist = best == 0 ? T("قیمت داخل ناحیه است", "price is inside")
                              : T("فاصله ", "distance ") + DoubleToString(best / _Point, 0) + T(" پوینت", " pts");
      AddLine(lines, cols, n, T("نزدیک‌ترین FVG فعال ", "Nearest active FVG ") + fName + ":  " + DirName(f.dir) + "  "
              + Px(f.bottom) + " - " + Px(f.top) + "  |  " + dist + "  |  " + StateName(f.state),
              f.dir == 1 ? InpBullColor : InpBearColor);
     }
   else
      AddLine(lines, cols, n, T("FVG فعال هم‌جهت وجود ندارد", "No active aligned FVG"), clrSilver);

   //--- last signal
   int li = LatestSignal();
   int outcome = 0, since = 0;
   bool fresh = false;
   if(li >= 0)
     {
      FVG f = g_fvg[li];
      outcome = SigOutcome(f, since);
      fresh = (outcome == 0 && since <= InpSignalExtend);
      string res = outcome == 1 ? T("به TP رسید", "TP hit") : (outcome == -1 ? T("به SL خورد", "SL hit") : T("باز", "open"));
      AddLine(lines, cols, n, T("آخرین سیگنال: ", "Last signal: ") + (f.dir == 1 ? "BUY " : "SELL ") + Px(f.entry)
              + "  SL " + Px(f.sl) + "  TP " + Px(f.tp) + "  |  " + TimeToString(f.sigTime, TIME_DATE | TIME_MINUTES) + "  |  " + res,
              InpPanelText);
     }

   //--- status (what the rules say now)
   string st1, st2 = "";
   color  sc = clrYellow;
   int inside = InsideIndex();
   if(!g_ready)
     { st1 = T("در حال بارگذاری تاریخچه... چند ثانیه صبر کنید", "Loading history... please wait"); sc = clrSilver; }
   else
      if(g_htfDir == 0)
        {
         st1 = T("روند ", "Trend ") + hName + T(" خنثی/متناقض است.", " is neutral/mixed.");
         st2 = T("طبق قانون هم‌جهتی: وارد نشو، منتظر روشن شدن روند بمان.", "Alignment rule: stay out until direction is clear.");
         sc = clrSilver;
        }
      else
         if(fresh)
           {
            FVG f = g_fvg[li];
            st1 = SignalText(f);
            st2 = T("ورود فقط اگر با برنامه‌ات جور است. حجم را طوری بگذار که ضرر تا SL درصد کمی از حساب باشد.",
                    "Enter only if it fits your plan. Size so a stop-out is a small % of the account.");
            sc = f.dir == 1 ? InpBullColor : InpBearColor;
           }
         else
            if(inside >= 0)
              {
               FVG f = g_fvg[inside];
               string conf = MaskNames(EnabledMask());
               st1 = T("قیمت داخل FVG ", "Price is inside the ") + DirName(f.dir) + " " + fName + T(" است.", " FVG.");
               st2 = T("منتظر تأیید ", "Wait for a ") + conf + " " + DirName(f.dir) + T(" در ", " on ") + eName
                     + T(" روی کندل بسته‌شده. قبل از تأیید وارد نشو.", ", on a closed candle. No entry before confirmation.");
              }
            else
               if(near >= 0)
                 {
                  st1 = T("منتظر بازگشت قیمت به FVG ", "Wait for price to return to the ") + DirName(g_fvg[near].dir) + " " + fName
                        + T(" (", " FVG (") + DoubleToString(best / _Point, 0) + T(" پوینت فاصله).", " pts away).");
                  st2 = T("تا قیمت به ناحیه نرسیده، شرایط ورود برقرار نیست.", "No entry condition until price reaches the zone.");
                 }
               else
                 {
                  st1 = T("FVG هم‌جهت با روند ", "No FVG in the ") + hName + T(" وجود ندارد.", " trend direction.");
                  st2 = T("منتظر شکل‌گیری FVG جدید در ", "Wait for a new FVG on ") + fName + ".";
                  sc = clrSilver;
                 }
   AddLine(lines, cols, n, T("وضعیت: ", "Status: ") + st1, sc);
   if(st2 != "")
      AddLine(lines, cols, n, "        " + st2, sc);

   string conf = MaskNames(EnabledMask());
   string ar = InpLang == LANG_FA ? "  ←  " : "  →  ";
   AddLine(lines, cols, n, T("قانون: جهت ", "Rule: direction ") + hName + ar + "FVG " + fName + ar
           + T("تأیید ", "confirm ") + conf + " " + eName + ar + "SL " + T("پشت FVG", "beyond FVG")
           + ar + "TP 1:" + DoubleToString(InpRR, 1), clrSilver);
     }

   //--- layout
   DrawBox("L", 0, lines, cols, g_showL ? n : 0);
   DrawButtons();
   ObjectsDeleteAll(0, PFX + "PNL_R_");   // signal/stats box removed
  }

//--- draggable boxes: 0 = left (trends), 1 = right (signal + stats)
int  g_bx[2], g_by[2], g_bw[2], g_bh[2];
bool g_bvis[2], g_moved[2];
int  g_drag = -1, g_offX = 0, g_offY = 0;
bool g_prevDown = false;

string PosKey(const int b, const string xy)
  {
   return "FVGMTF_" + IntegerToString(ChartID()) + "_B" + IntegerToString(b) + "v2" + xy;
  }

bool g_showL = true, g_showR = true, g_showH = true;

string ShowKey(const int b) { return "FVGMTF_" + IntegerToString(ChartID()) + "_SHOW" + IntegerToString(b); }

void LoadShowState()
  {
   g_showL = InpShowTrendBox;
   g_showH = InpShowHtfFvg;
   if(!InpShowButtons)
      return;                              // without buttons the inputs decide
   if(GlobalVariableCheck(ShowKey(0))) g_showL = GlobalVariableGet(ShowKey(0)) != 0;
   if(GlobalVariableCheck(ShowKey(2))) g_showH = GlobalVariableGet(ShowKey(2)) != 0;
  }

void DrawButton(const string nm, const int x, const string txt, const bool on)
  {
   if(ObjectFind(0, nm) < 0)
     {
      ObjectCreate(0, nm, OBJ_BUTTON, 0, 0, 0);
      ObjectSetInteger(0, nm, OBJPROP_CORNER, CORNER_LEFT_LOWER);
      ObjectSetInteger(0, nm, OBJPROP_XSIZE, 70);
      ObjectSetInteger(0, nm, OBJPROP_YSIZE, 20);
      ObjectSetInteger(0, nm, OBJPROP_BORDER_COLOR, clrDimGray);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
     }
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, 40);
   ObjectSetString(0, nm, OBJPROP_TEXT, txt);
   ObjectSetString(0, nm, OBJPROP_FONT, InpFont);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, 8);
   ObjectSetInteger(0, nm, OBJPROP_STATE, on);
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR, on ? InpPanelBg : clrGainsboro);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, on ? clrWhite : clrDimGray);
  }

void DrawButtons()
  {
   if(!InpShowButtons)
     {
      ObjectsDeleteAll(0, PFX + "BTN_");
      return;
     }
   DrawButton(PFX + "BTN_L", 10, T("روند", "Trend"), g_showL);
   DrawButton(PFX + "BTN_H", 86, TfName(g_htfFvgTF) + " FVG", g_showH);
  }

void LoadPositions()
  {
   for(int b = 0; b < 2; b++)
     {
      g_moved[b] = false;
      g_bvis[b] = false;
      if(InpRememberPos && GlobalVariableCheck(PosKey(b, "X")) && GlobalVariableCheck(PosKey(b, "Y")))
        {
         g_bx[b] = (int)GlobalVariableGet(PosKey(b, "X"));
         g_by[b] = (int)GlobalVariableGet(PosKey(b, "Y"));
         g_moved[b] = true;
        }
     }
  }

void SavePosition(const int b)
  {
   if(!InpRememberPos)
      return;
   GlobalVariableSet(PosKey(b, "X"), g_bx[b]);
   GlobalVariableSet(PosKey(b, "Y"), g_by[b]);
  }

// draws text box b; position is the top-left pixel, dragged boxes keep their place
void DrawBox(const string id, const int b, string &lines[], color &cols[], const int n)
  {
   string pre = PFX + "PNL_" + id + "_";
   if(n == 0)
     {
      ObjectsDeleteAll(0, pre);
      g_bvis[b] = false;
      return;
     }
   TextSetFont(InpFont, -InpFontSize * 10);
   int maxw = 0, lh = 0;
   for(int i = 0; i < n; i++)
     {
      uint w, h;
      TextGetSize(lines[i], w, h);
      maxw = MathMax(maxw, (int)w);
      lh   = MathMax(lh, (int)h);
     }
   int lineH = MathMax(lh, (int)(InpFontSize * 1.6)) + 4;
   int pad = 8;
   int W = (int)(maxw * 1.15) + pad * 2;
   int H = n * lineH + pad * 2;

   int cw = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   int ch = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   int x, y;
   if(g_moved[b])
     { x = g_bx[b]; y = g_by[b]; }
   else
     { x = cw - W - InpPanelX; y = InpPanelY; }
   x = MathMax(0, MathMin(x, cw - W));
   y = MathMax(0, MathMin(y, ch - H));
   g_bx[b] = x; g_by[b] = y; g_bw[b] = W; g_bh[b] = H; g_bvis[b] = true;

   string bg = pre + "BG";
   if(ObjectFind(0, bg) < 0)
     {
      ObjectCreate(0, bg, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, bg, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      ObjectSetInteger(0, bg, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjCommon(bg);
     }
   ObjectSetInteger(0, bg, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, bg, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, bg, OBJPROP_XSIZE, W);
   ObjectSetInteger(0, bg, OBJPROP_YSIZE, H);
   ObjectSetInteger(0, bg, OBJPROP_BGCOLOR, InpPanelBg);
   ObjectSetInteger(0, bg, OBJPROP_COLOR, g_drag == b ? clrGold : clrDimGray);
   ObjectSetString(0, bg, OBJPROP_TOOLTIP, T("برای جابه‌جایی بکشید", "Drag to move"));

   bool rightAlign = (b == 1);
   for(int i = 0; i < n; i++)
     {
      string nm = pre + "L" + IntegerToString(i);
      if(ObjectFind(0, nm) < 0)
        {
         ObjectCreate(0, nm, OBJ_LABEL, 0, 0, 0);
         ObjectSetInteger(0, nm, OBJPROP_CORNER, CORNER_LEFT_UPPER);
         ObjCommon(nm);
        }
      ObjectSetInteger(0, nm, OBJPROP_ANCHOR, rightAlign ? ANCHOR_RIGHT_UPPER : ANCHOR_LEFT_UPPER);
      ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, rightAlign ? x + W - pad : x + pad);
      ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y + pad + i * lineH);
      ObjectSetString(0, nm, OBJPROP_TEXT, lines[i]);
      ObjectSetString(0, nm, OBJPROP_FONT, InpFont);
      ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, InpFontSize);
      ObjectSetInteger(0, nm, OBJPROP_COLOR, cols[i]);
     }
   for(int i = n; i < 40; i++)
      ObjectDelete(0, pre + "L" + IntegerToString(i));
  }

// mouse dragging of the boxes (press inside a box, move, release)
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id == CHARTEVENT_OBJECT_CLICK && sparam == PFX + "BTN_H")
     {
      g_showH = !g_showH;
      GlobalVariableSet(ShowKey(2), g_showH ? 1 : 0);
      if(g_ready)
         DrawZones();
      DrawPanel();
      ChartRedraw();
      return;
     }
   if(id == CHARTEVENT_OBJECT_CLICK && (sparam == PFX + "BTN_L" || sparam == PFX + "BTN_R"))
     {
      int b = (sparam == PFX + "BTN_L") ? 0 : 1;
      if(b == 0) g_showL = !g_showL; else g_showR = !g_showR;
      GlobalVariableSet(ShowKey(b), b == 0 ? (g_showL ? 1 : 0) : (g_showR ? 1 : 0));
      DrawPanel();
      ChartRedraw();
      return;
     }
   if(id == CHARTEVENT_CHART_CHANGE)
     {
      DrawPanel();
      ChartRedraw();
      return;
     }
   if(id != CHARTEVENT_MOUSE_MOVE)
      return;
   int mx = (int)lparam, my = (int)dparam;
   bool down = (((uint)StringToInteger(sparam)) & 1) != 0;

   if(down && !g_prevDown && g_drag < 0)
     {
      for(int b = 1; b >= 0; b--)
         if(g_bvis[b] && mx >= g_bx[b] && mx <= g_bx[b] + g_bw[b] && my >= g_by[b] && my <= g_by[b] + g_bh[b])
           {
            g_drag = b;
            g_offX = mx - g_bx[b];
            g_offY = my - g_by[b];
            ChartSetInteger(0, CHART_MOUSE_SCROLL, false);
            break;
           }
     }
   if(down && g_drag >= 0)
     {
      g_bx[g_drag] = mx - g_offX;
      g_by[g_drag] = my - g_offY;
      g_moved[g_drag] = true;
      DrawPanel();
      ChartRedraw();
     }
   if(!down && g_drag >= 0)
     {
      int b = g_drag;
      g_drag = -1;
      ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
      SavePosition(b);
      DrawPanel();
      ChartRedraw();
     }
   g_prevDown = down;
  }

//+------------------------------------------------------------------+
