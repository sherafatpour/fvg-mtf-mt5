# FVG MTF for MetaTrader 5

[فارسی](README.fa.md)

FVG MTF is a MetaTrader 5 indicator. It shows the trend on four timeframes, the Fair Value Gaps (FVGs) you can trade, and one clean signal when a confirmation fires.

> **It shows conditions only. It never opens, modifies or closes trades.** It is not financial advice and does not guarantee results. Test it on a demo account first.

## Modes

The first input, **Mode**, decides what you see.

| Mode | What it shows and uses |
|---|---|
| **Simple** (default) | Trend panel (H4 / H1 / M15 / M5), up to 4 H1 FVGs in the trend direction, dotted H4 FVGs, CHoCH or engulfing confirmation after a liquidity sweep, and one open signal with Entry / SL / TP |
| **SMC** | Simple, plus retest entry, FU-candle confirmation, Asia session range, inducement (IDM) marks and the FVG 50% line. This follows the Borna SMC course checklist |
| **Custom** | Every switch under **3. Advanced** is used as you set it |

## What you see on the chart

- **Trend panel** (top right, draggable) has four trend lines and one status line. The status line reads, for example, "No trade: H1 trend unclear", "In H1 FVG: wait for M5 confirmation", or "BUY 4210.50 SL … TP …".
- **H1 FVG zones** in the trend direction. A `+H4` tag means the zone sits inside a same-direction H4 FVG.
- **H4 FVGs** are drawn as dotted outlines only.
- **Order blocks (ICT/SMC)** on two timeframes you choose (default M15 and H1). A bullish OB is the last bearish candle before an up move that closes above the previous swing high, and by default the move must leave an FVG. A bearish OB is the mirror. Broken blocks are removed, and touched ones are faded and marked ✓. Off in Simple mode, on in SMC mode, and toggled by the **OB** button.
- **One signal** with an arrow and Entry / SL / TP / TP1 lines. It disappears once SL or TP is hit.
- **Candle timer** next to the live candle.
- **Buttons** in the bottom-left corner: **Trend** shows or hides the panel, **H4 FVG** shows or hides the H4 zones, **OB** shows or hides order blocks.
- **Alerts** (popup or phone push) when a signal fires.

## How a signal is built

1. The H1 trend (EMA 200 + swing structure) is up or down. Neutral means no trade.
2. An unfilled H1 FVG exists in that direction.
3. Price taps the FVG on the entry timeframe (M5).
4. Liquidity: after the tap, price makes a swing inside the zone and then takes it out.
5. A confirmation closes on M5: CHoCH or engulfing (Simple), and in SMC mode also an FU candle.
6. The filters pass: session hours, news, discount/premium and the optional extras.
7. SL goes beyond the FVG. TP is set by R:R, and half the position is shown as closing at TP1 (1R) with the stop moved to entry.

## Inputs

| Group | What is in it |
|---|---|
| 1. Main | Mode, the five timeframes, R:R, partial close, alerts, language, colors |
| 2. Display | Candle timer, fonts, panel colors, buttons |
| 3. Advanced | Each confirmation, sweep, retest, Asia, IDM, CE line, zone and signal counts (Custom mode); order blocks on/off and their two timeframes |
| 4. Filters | Trend alignment, discount/premium, session hours, news, CE, H4 confluence, Asia sweep, max SL |
| 5. Tuning | EMA, swing sizes, lookbacks, ATR, buffers and other fine settings |

Session and Asia hours are in **server time**. Check your broker's server clock in Market Watch.

## Installation

1. Copy `FVG_MTF.mq5` to `MQL5/Indicators/` in your MetaTrader 5 data folder (File → Open Data Folder).
2. Compile it in MetaEditor (F7), or right-click **Indicators** in the Navigator and choose **Refresh**.
3. Drag **FVG_MTF** onto the chart.

The default font is [Vazirmatn](https://github.com/rastikerdar/vazirmatn). Install it, or pick another font in the inputs.

## License

[MIT](LICENSE)
