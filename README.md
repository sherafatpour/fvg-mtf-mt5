# FVG MTF — Multi-timeframe Fair Value Gap indicator for MetaTrader 5

[فارسی](README.fa.md)

FVG MTF is a MetaTrader 5 indicator. It finds Fair Value Gaps (FVGs) on a higher timeframe and reads the trend on several timeframes. When price returns to an FVG, it looks for a rule-based confirmation on a lower timeframe. It also shows statistics for each confirmation type, measured on the chart's own history.

> **It shows conditions only. It never opens, modifies or closes trades.** It is not financial advice, and the statistics are not a guarantee. Test it on a demo account before you rely on it.

## Features

- **Trend per timeframe:** uses EMA 200 plus swing structure (HH/HL or LH/LL), on the trend, middle and entry timeframes.
- **FVG zones:** drawn on the FVG timeframe, with the 50% (CE) line and a state for each zone (untouched, touched, half filled, filled). There is a minimum gap size (ATR based), and gaps against the trend are faded.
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
- **Statistics box:** shows results for each confirmation type, for the full strategy with filters, and for the strategy without filters. It counts wins, losses, breakevens, net R and average R. Spread cost is included.
- **Signal box:** appears when a confirmation fires. It shows which confirmation, BUY or SELL, Entry, SL, TP, the zone, and spread as a percent of risk.
- **Other display features:**
  - a candle countdown timer next to the live candle, with its own color, font and size
  - draggable panels that remember their position for each chart
  - **Trend** and **Signal/Stats** buttons in the bottom-left corner to show or hide each panel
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
| Trend | EMA period, swing strength, strict | 200, 3, false | Trend score |
| FVG | Lookback, min gap (×ATR), max drawn | 300, 0.2, 15 | Zone detection |
| Entry | Confirm FVG / CHoCH / Engulfing / Hammer | all on | Which confirmations count |
| Entry | R:R, SL buffer, TP1 partial, TP1 R | 2.0, 30 pts, on, 1.0 | Trade levels |
| Entry | Spread cost in stats | −1 (broker spread) | Spread subtracted from each trade, in R |
| Strategy filters | Session hours (server time) | 9–21 | Signals only inside these hours |
| Strategy filters | News filter, minutes, currency | on, 30, USD | Skip signals near high-impact news |
| Strategy filters | Discount/premium, range bars | on, 50 | Buy in the lower half of the range, sell in the upper half |
| Strategy filters | Require CE 50% | off | Price must reach the FVG midline first |
| Strategy filters | Max SL points | 0 (off) | Skip trades with a stop that is too wide |
| Display | Trend-only panel, signal box, stats, language | on, on, on, English | What is shown |

## Strategy (version 1)

1. Trade only in the direction of the H1 trend. If the trend is neutral, no trade.
2. Look for an untouched H1 FVG in the trend direction, formed by a strong displacement candle.
3. Price returns into the FVG, ideally into the discount or premium half of the range.
4. Wait for a confirmation on M5, such as engulfing or CHoCH, on a closed candle. Entry is at that candle's close.
5. Place the SL beyond the far edge of the FVG. Close half at 1R and move the stop to entry. TP is at 2R.
6. Risk 0.5–1% per trade. Stop for the day after two losses.
7. Invalidation: an M5 candle closes through the FVG, or the H1 trend flips.

## Notes on the statistics

- They use only the history that is loaded. Raise **Bars to load on entry timeframe** and **FVG lookback** for a larger sample.
- When SL and TP are both hit inside one bar, the SL is counted first.
- Spread is included. Slippage and commission are not.
- A small sample proves nothing. Treat the numbers as a way to compare settings, not as a forecast.

## Language

The panel language is set with **Panel language** (Persian / English).

## License

[MIT](LICENSE)
