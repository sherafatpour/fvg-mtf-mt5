# FVG MTF — Multi-timeframe Fair Value Gap indicator for MetaTrader 5

[فارسی](README.fa.md)

FVG MTF is a MetaTrader 5 indicator. It finds Fair Value Gaps (FVGs) on a higher timeframe and reads the trend on several timeframes. When price returns to an FVG, it looks for a rule-based confirmation on a lower timeframe.

> **It shows conditions only. It never opens, modifies or closes trades.** It is not financial advice and does not guarantee results. Test it on a demo account before you rely on it.

## Features

- **Trend per timeframe:** uses EMA 200 plus swing structure (HH/HL or LH/LL), on a higher timeframe (H4, panel only) and on the trend, middle and entry timeframes.
- **FVG zones:** drawn on the FVG timeframe, with the 50% (CE) line and a state for each zone (untouched, touched, half filled, filled). There is a minimum gap size (ATR based), and gaps against the trend are faded.
- **Higher-timeframe FVGs (H4):** drawn as dotted outlines with no fill, limited to the latest unfilled ones. An H1 FVG that lies inside a same-direction H4 FVG gets a `+H4` tag. An optional filter allows entries only from those zones.
- **Entry confirmations:** checked on the entry timeframe after price taps an aligned FVG, on closed candles only. Each type can be switched on or off:
  - **FVG:** a 3-candle gap on the entry timeframe.
  - **CHoCH:** a close beyond the last swing high or low.
  - **Engulfing:** the candle body engulfs the previous opposite candle.
  - **Hammer + confirm:** a hammer or shooting star, then a close beyond it.
- **Entry, SL, TP and TP1 lines:** SL sits beyond the FVG plus a buffer. TP is set by R:R. Optionally, half the position closes at TP1 and the stop moves to breakeven.
- **Strategy filters:**
  - trend at the time the FVG formed (no hindsight)
  - session hours (server time)
  - high-impact news (MT5 economic calendar)
  - discount/premium
  - price must reach the 50% line (CE)
  - maximum SL size
  - liquidity sweep: price must take out the last entry-timeframe swing before a confirmation counts (optional)
- **Entry on retest (optional):** after a confirmation, a limit entry waits for a pullback into the confirmation leg (default 50%) instead of entering at the candle close.
- **Inducement (IDM) marks:** a swing low with an unfilled bullish FVG below it, or a swing high with a bearish FVG above it, is labelled `IDM` (`IDM ✓` once swept). In SMC these weak swings hold liquidity.
- **Other display features:**
  - a candle countdown timer next to the live candle, with its own color, font and size
  - a trend panel in the top-right corner that can be dragged and remembers its position for each chart
  - **Trend** and **H4 FVG** buttons in the bottom-left corner to show or hide the trend panel and the H4 zones
  - Persian or English panel text. Persian letters are shaped by the indicator itself, so they display correctly under Wine.
- **Alerts:** popup, sound and push notifications when price enters an active FVG and when a confirmation fires.

## Installation

1. Copy `FVG_MTF.mq5` to `MQL5/Indicators/` in your MetaTrader 5 data folder (File → Open Data Folder).
2. Open it in MetaEditor and compile it (F7), or right-click **Indicators** in the Navigator and choose **Refresh**.
3. Drag **FVG_MTF** onto a chart. The defaults are XAUUSD with H1 trend, H1 FVG and M5 entry.

For Persian text, install the [Vazirmatn](https://github.com/rastikerdar/vazirmatn) font, or set **Font** to another font with Persian glyphs.

## Main inputs

| Group | Input | Default | Meaning |
|---|---|---|---|
| Timeframes | Trend / FVG / Middle / Entry timeframe | H1 / H1 / M15 / M5 | Where trend, zones and confirmations are read |
| Higher-timeframe FVG | Show, timeframe, lookback, max drawn | on, H4, 200, 4 | Dotted H4 zones on the chart |
| Higher-timeframe FVG | Entry only with H4 confluence | off | Signals only from H1 FVGs inside a same-direction H4 FVG |
| Timeframes | Higher timeframe | H4 | Extra trend line in the panel only; it does not change the entry rules |
| Trend | EMA period, swing strength, strict | 200, 3, false | Trend score |
| FVG | Lookback, min gap (×ATR), max drawn | 300, 0.2, 15 | Zone detection |
| Entry | Confirm FVG / CHoCH / Engulfing / Hammer | all on | Which confirmations count |
| Entry | R:R, SL buffer, TP1 partial, TP1 R | 2.0, 30 pts, on, 1.0 | Trade levels |
| Strategy filters | Session hours (server time) | 9–21 | Signals only inside these hours |
| Strategy filters | News filter, minutes, currency | on, 30, USD | Skip signals near high-impact news |
| Strategy filters | Discount/premium, range bars | on, 50 | Buy in the lower half of the range, sell in the upper half |
| Strategy filters | Require CE 50% | off | Price must reach the FVG midline first |
| Strategy filters | Max SL points | 0 (off) | Skip trades with a stop that is too wide |
| Strategy filters | Require liquidity sweep, lookback | off, 40 | A prior entry-TF swing must be taken out first |
| Strategy filters | Entry on retest, depth, wait bars | off, 0.5, 24 | Limit entry inside the confirmation leg |
| FVG | Show IDM, IDM bars, color | on, 30, orange | Mark inducement swings |
| Display | Show trend panel, on-chart button, language | on, on, English | What is shown |

## Strategy (version 1)

1. Trade only in the direction of the H1 trend. If the trend is neutral, no trade.
2. Look for an untouched H1 FVG in the trend direction, formed by a strong displacement candle.
3. Price returns into the FVG, ideally into the discount or premium half of the range.
4. Wait for a confirmation on M5, such as engulfing or CHoCH, on a closed candle. Entry is at that candle's close.
5. Place the SL beyond the far edge of the FVG. Close half at 1R and move the stop to entry. TP is at 2R.
6. Risk 0.5–1% per trade. Stop for the day after two losses.
7. Invalidation: an M5 candle closes through the FVG, or the H1 trend flips.

## Language

The panel language is set with **Panel language** (Persian / English).

## License

[MIT](LICENSE)
