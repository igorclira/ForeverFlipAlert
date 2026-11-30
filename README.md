# ForeverFlipAlert

A **100% Blizzard ToS-compliant**, real-time (0-second) Auction House order-book scanner and gold-making assistant built for **World of Warcraft: Forever** (Interface `16001`).

Unlike hourly market snapshots, `ForeverFlipAlert` queries live order-book depth directly via Blizzard's `C_AuctionHouse` API while you stand at the Auction House — filtering out flooded walls and falling knives, calculating smart buy quantities, and tracking your personal profit margins.

---

## Features (v2.2)

- **Real-Time Order-Book Depth Scanning:** Reads up to 50 live commodity tiers per item to distinguish **thin-shelf flips** from **flooded walls**.
- **`[TAKE PROFIT]` & `[SELL SPIKE]` (Zero Hallucinations):**
  - Verifies actual owned stock across all characters (bags, bank, AH, mail) via `TSM_API.GetPlayerTotals`.
  - Alerts `[TAKE PROFIT]` whenever live net sale price (after 5% AH cut) is **≥ +25% above your personal `smartavgbuy`**.
  - Alerts `[SELL SPIKE]` when owned items spike above their historical average.
- **`[THIN GAP]` & `[CLEAN DIP]` + Smart Buy Quantities:**
  - Thin-gap alerts require a complete commodity order book and price the entire cheap shelf across tiers. They only recommend a reset when the full shelf fits the lower of **25g or 25% of your bag gold** and **50% of regional daily sold volume**.
  - Clean-dip suggestions are capped by the cheapest tier, the same gold limit, and the volume limit when sales volume is available.
- **`[FALLING KNIFE]` & `[OWNED KNIFE]` Warnings:**
  - Flags items actively repricing downward (`dbrecent ≤ 78%` of 14-day `dbmarket`, or flooded walls below historical) so you don't catch a falling knife — and warns separately if you already hold stock.
- **Stack-Aware Smelting & Blacksmithing Arbitrage:**
  - Computes real weighted batch material costs (e.g., 20x/80x ore across order-book tiers, so 1-ore bait never triggers false positives) and displays output daily sold volume (`X/d`).
- **`My Stock` Portfolio Scanner (`/ffa stock`):**
  - Scans only watchlist items you currently own and ranks them by live unrealized P&L.
- **1-Click AH Search:**
  - Clicking any row opens the item directly in Blizzard's AH Buy tab and prints a Shift-clickable `[Item Link]` in chat for TSM Browse.

---

## Prerequisites (IMPORTANT)

To unlock the full feature set of **ForeverFlipAlert**, you need **TradeSkillMaster (TSM)** and the **TSM Desktop Application** installed and running:

1. **TradeSkillMaster (TSM) Addon** (v4.15+)
   - Installed in `World of Warcraft\_forever_\Interface\AddOns\TradeSkillMaster\`
2. **TradeSkillMaster_AppHelper Addon**
   - Installed alongside TSM in `World of Warcraft\_forever_\Interface\AddOns\TradeSkillMaster_AppHelper\`
3. **TSM Desktop Application**
   - Download and sign in at [tradeskillmaster.com](https://www.tradeskillmaster.com/).
   - Point it to your `World of Warcraft\_forever_` directory and add your **WoW: Forever** realm & faction so it automatically syncs `AppData.lua` in the background.

### What works with vs. without TSM + Desktop App?

| Feature | Without TSM | With TSM + Desktop App |
| :--- | :---: | :---: |
| Live Smelting & BS Arbitrage (`Smelt`) | Partial (no daily volume) | **Full** (with daily sales liquidity) |
| `[CLEAN DIP]` & `[THIN GAP]` Flip Detection | No (needs market benchmarks) | **Full** (`dbrecent`, `dbmarket`, `dbhistorical`, `dbregionsoldperday`) |
| `[FALLING KNIFE]` Protection | No | **Full** (14d market & liquidity checks) |
| `[TAKE PROFIT]` (`smartavgbuy`) & Cross-Char `My Stock` | Bags only, no cost basis | **Full** (bags + bank + AH + mail + FIFO cost basis) |
| Live Auto-Naming for Custom Forever Items | Partial (cached items) | **Full** (`TSM_API.GetItemName`) |

---

## Installation

1. Clone or download this repository.
2. Copy the **`ForeverFlipAlert`** folder into your WoW: Forever AddOns directory:
   ```text
   <WoW Install Path>\_forever_\Interface\AddOns\ForeverFlipAlert\
   ```
   Verify that `ForeverFlipAlert.toc` and `ForeverFlipAlert.lua` sit directly inside that folder.
3. Launch WoW: Forever (or type `/reload` if already logged in).
4. Make sure **ForeverFlipAlert**, **TradeSkillMaster**, and **TradeSkillMaster_AppHelper** are enabled in your AddOns list.

---

## Usage & Slash Commands

Talk to any Auctioneer to open the window automatically, or use:

- `/ffa` — Toggle the ForeverFlipAlert window
- `/ffa scan` — Run a **Full** live order-book scan (~16s) across all watchlist & arbitrage items
- `/ffa smelt` — Run a quick **Smelt / BS Arbitrage** scan (~3s)
- `/ffa stock` — Run a **My Stock** P&L scan across only items you currently own
- `/ffa stats` — Print the last completed scan's timing, priced item count, timeouts, and alert count. For a timing comparison, run `/ffa scan` twice and capture `/ffa stats` after each scan.
- **Auto (2m) button** — Automatically re-scans every 2 minutes while the AH window is open (plays a Ready Check sound on new high-priority deals)

> **Tip for Buying Commodities:** WoW: Forever uses the modern LIFO commodity AH. Clicking a row in `ForeverFlipAlert` opens the item in Blizzard's **WoW UI** Buy tab, which also avoids occasional `"Failed to buy auction"` errors in TSM Browse during fast-moving commodity walls.

---

## 100% Blizzard ToS Compliance

- **Read-only AH queries only** (`C_AuctionHouse.SendSearchQuery`, throttled cleanly via `AUCTION_HOUSE_THROTTLED_SYSTEM_READY`).
- **Zero automation:** Never auto-buys, auto-posts, or auto-cancels auctions. Every purchase or posting is strictly 1 hardware click = 1 action by the player.

---

## Ideas for Contributors & Friends

Want to help improve `ForeverFlipAlert`? Check out [CONTRIBUTING.md](CONTRIBUTING.md)! Great starter ideas:

- **In-Game Config & Watchlist Editor:** Allow adding/removing item IDs and tweaking `buyPct` / `sellPct` / max flip budget via `ForeverFlipAlertDB` SavedVariables instead of editing Lua.
- **LIFO Undercut / Buried-Auction Checker:** Use `C_AuctionHouse.GetOwnedAuctionInfo` to flag active commodity postings that have been buried behind newer `0c` sellers.
- **More Profession Arbitrage:** Add Alchemy (Flasks/Potions), Enchanting (Disenchanting/Vellums), Tailoring, and Leatherworking arbitrage recipes.
- **UI & Audio Polish:** Mute toggle button, category filter tabs (`Flasks`, `Herbs`, `Enchants`, `Forever Custom`), and minimap icon.
- **Custom Forever Item Auto-Discovery:** Flag newly listed WoW: Forever raid consumables (like the Hyjal / Barrow Deeps zone flasks `274273–274276`).

---

## License

MIT License — see [LICENSE](LICENSE) for details.

## Desktop gold-making analyst (prototype)

The optional companion remembers scans, trade notes, standing instructions, and past advice in a local SQLite database. You can change models later. It can also record scans with no model connected. [Windows setup and adapter protocol](companion/README.md).

## Connect an AI assistant

Use the [MCP connection guide](companion/MCP.md) for Antigravity, Claude Desktop, Gemini CLI, ChatGPT and other MCP clients.
