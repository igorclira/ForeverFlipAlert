# Contributing to ForeverFlipAlert

Thanks for helping improve **ForeverFlipAlert**!

## Project Structure

- `ForeverFlipAlert/ForeverFlipAlert.toc` — Addon manifest (`Interface: 16001` for WoW: Forever, optional TSM deps).
- `ForeverFlipAlert/ForeverFlipAlert.lua` — Main addon code (UI, paced `C_AuctionHouse.SendSearchQuery` queue, order-book depth analysis, arbitrage, and P&L evaluation).
- `watchlist.json` — Canonical watchlist reference (`id`, `name`, `category`, `buyPct`, `sellPct`, `dec9TargetQty`). Keep `WATCH_ITEMS` in `ForeverFlipAlert.lua` in sync with `watchlist.json` when adding/removing items.

## Development Workflow

1. Fork or create a feature branch (`git checkout -b feat/my-improvement`).
2. Edit `ForeverFlipAlert/ForeverFlipAlert.lua` (and `watchlist.json` if modifying watched items).
3. Copy the `ForeverFlipAlert/` folder to `<WoW>\_forever_\Interface\AddOns\ForeverFlipAlert\` and run `/reload` in-game to test.
4. Check for Lua errors (enable `/console scriptErrors 1` or use BugSack/BugGrabber).
5. Open a Pull Request describing what you changed and how you tested it at the AH.

## Guardrails

- **Stay 100% Blizzard ToS-compliant:** Never automate buying, posting, or cancelling auctions. Keep all AH scans paced with `AUCTION_HOUSE_THROTTLED_SYSTEM_READY`.
- **TSM Lua Rounding Gotcha:** `TSM_API.GetCustomPriceValue` rounds results to integers. When reading decimal sources like `dbregionsoldperday` or `dbregionsalerate`, always use `GetTSMDecimal("dbregionsoldperday", itemID)` (`* 1000` then `/ 1000`).
- **Verify Ownership Before Sell Alerts:** Any sell/profit alert must gate on `GetOwnedTotal(itemID) > 0`.
