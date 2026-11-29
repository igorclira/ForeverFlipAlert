# Desktop gold-making analyst

Run these PowerShell commands from this checkout with Python 3.10+ on Windows. Install the matching addon folder in your Forever client. The initial live feed is a prototype for a visible game on the primary display.

1. Install the screen reader dependency with `py -m pip install Pillow`.
2. In WoW, open the AH, type `/ffa feed`, then `/ffa scan`. Wait for the small black-and-white rectangle near the top left to show a pattern. Enable the addon's **Auto (2m)** to keep scanning while the AH is open.
3. Run `py companion/analyst.py watch`. On the frozen screen, drag from the top-left edge of the rectangle to its bottom-right edge. Return to WoW and keep the feed visible. Each completed Full scan rotates through pages until the next scan. Incomplete and corrupted pages are discarded. The terminal prints the market, UTC time, and alert count once a scan is stored. Save the printed coordinates and use `watch --box LEFT TOP RIGHT BOTTOM` next time. Reselect after changing UI scale or resolution. The reader decodes only that rectangle and sends structured market data to the configured adapter. Covering the panel pauses new data. Type `/ffa feed` again to hide it.
4. Run `py companion/analyst.py markets` for the exact market name. Use it in place of `Realm/Horde` below.

```powershell
py companion/analyst.py fact "Realm/Horde" reserve "Keep 10g available for raid supplies"
py companion/analyst.py note "Realm/Horde" "Sold six flasks at 1g 50s each"
py companion/analyst.py ask "Realm/Horde" "Which two trades would you check first?"
```

With no adapter, `ask` prints a JSON briefing for any chat application. For automatic answers, configure a model when running `watch` or `ask`. Use either a full chat-completions URL and model ID supplied by your provider, or a local executable adapter. The same database works with both. Specify `FFA_LLM_KEY` in the environment only when your chosen endpoint requires an API key. A hosted model receives the briefing. For local-only use, choose a local model server or a local adapter.

```powershell
py companion/analyst.py watch --endpoint http://localhost:1234/v1/chat/completions --model YOUR_LOADED_MODEL_ID
py companion/analyst.py ask "Realm/Horde" "What changed?" --adapter py my_agent.py
```

The adapter reads one UTF-8 JSON object from stdin with `instructions` and `context` and prints a plain-text answer to stdout. Put the adapter and all its arguments last. The endpoint option speaks the chat-completions protocol. Other native provider APIs can use the executable adapter. ChatGPT desktop alone does not configure an API endpoint. Replies appear in the terminal and are remembered for the next model.

## Memory and data

The default database is `~/.foreverflip/memory.sqlite3`. Use `--db PATH` before the subcommand to keep profiles separate or compare strategies. Each market is scoped by realm and faction. Scans and advice persist across restarts and model switches. Exact duplicate scans are ignored. The prompt includes all standing instructions, the last three scans, 20 trade notes and three earlier recommendations. Older records remain in SQLite. Update a standing instruction by setting the same fact name again. For a backup, stop the companion before copying the database.

External producers can pipe newline-delimited v1 JSON snapshots into `ingest`. Each contains `version`, `completedAt` (UTC), `realm`, `faction`, `bagGoldCopper`, `priced`, `requested`, `timeouts` and `alerts`. Alerts include `signal`, `name`, `summary`, `detail` and, when known, `quantity`, `capitalCopper`, and `projectedProfitCopper`. The addon also retains the latest Full snapshot under `ForeverFlipAlertDB.analystSnapshot` for post-session inspection. Realized sales must be recorded separately.

## First in-game check

Run two Full scans with `watch` active. Check that both UTC timestamps arrive, the priced and timeout counts match `/ffa stats`, and one displayed opportunity's gold and quantity match the stored briefing. Switch model adapters, then ask about an earlier note. If the feed produces nothing, check panel alignment and visibility first. The automated replay covers the encoder, screen decoder, corrupt and out-of-order pages, SQLite restarts, and adapter changes. Windows capture and WoW Forever rendering still need a live client check.
