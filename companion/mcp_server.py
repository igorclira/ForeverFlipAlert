"""Shared ForeverFlip tools for MCP clients (stdio or loopback Streamable HTTP)."""
import argparse
from contextlib import closing
import os
from pathlib import Path
import sys
import threading
import time
from typing import Annotated

from mcp.server.fastmcp import FastMCP
from mcp.types import ToolAnnotations
from pydantic import Field

import analyst

DB = Path(os.environ.get("FFA_DB", Path.home() / ".foreverflip" / "memory.sqlite3"))
server = FastMCP("ForeverFlip", instructions=analyst.GUIDE, host="127.0.0.1", port=8765,
                 json_response=True, stateless_http=True)
Market = Annotated[str, Field(min_length=1, max_length=220)]
Text = Annotated[str, Field(min_length=1, max_length=2000)]
read = ToolAnnotations(readOnlyHint=True, openWorldHint=False)
append = ToolAnnotations(readOnlyHint=False, destructiveHint=False, idempotentHint=False, openWorldHint=False)
toggle = ToolAnnotations(readOnlyHint=False, destructiveHint=False, idempotentHint=True, openWorldHint=False)


class Collector:
    def __init__(self):
        self.lock = threading.Lock()
        self.stop = threading.Event()
        self.thread = None
        self.status = "Idle"

    def start(self):
        with self.lock:
            if not self.thread or not self.thread.is_alive():
                self.stop.clear()
                self.status = "Looking for the visible /ffa feed on the primary display."
                self.thread = threading.Thread(target=self.run, daemon=True)
                self.thread.start()
        return self.status

    def finish(self):
        with self.lock:
            self.stop.set()
            if self.thread:
                self.thread.join(timeout=2)
        return self.status

    def run(self):
        try:
            from PIL import ImageGrab
            if sys.platform == "win32":
                import ctypes
                ctypes.windll.user32.SetProcessDPIAware()
            receiver, box = analyst.Receiver(), None
            with closing(analyst.open_memory(DB)) as db:
                while not self.stop.is_set():
                    if box is None:
                        box = analyst.locate_feed(ImageGrab.grab())
                        if box is None:
                            self.stop.wait(.75)
                            continue
                        last_seen = time.monotonic()
                        self.status = "Feed found. Reading scan."
                    packet = analyst.unpack_page(ImageGrab.grab(bbox=box).convert("L"))
                    if packet:
                        last_seen = time.monotonic()
                        scan = receiver.accept(packet)
                        if scan:
                            analyst.save_scan(db, scan)
                            self.status = "Last captured " + scan["completedAt"]
                    elif time.monotonic() - last_seen > 4:
                        box = None
                        self.status = "Looking for the feed again."
                    self.stop.wait(.08)
            self.status = "Idle"
        except Exception as exc:
            self.status = f"Capture stopped: {exc}"


collector = Collector()


@server.tool(annotations=read)
def get_status() -> dict[str, object]:
    """List saved markets and scan counts. Capture status belongs to this MCP process."""
    with closing(analyst.open_memory(DB)) as db:
        rows = db.execute("SELECT market,count(*),max(stamp) FROM scans GROUP BY market ORDER BY max(stamp) DESC")
        return {"capture": collector.status, "markets": [
            {"market": m, "scans": n, "latestUTC": t} for m, n, t in rows]}


@server.tool(annotations=toggle)
def start_capture() -> str:
    """Start observing the visible WoW addon feed on this PC when requested. Stores decoded auction data locally."""
    return collector.start()


@server.tool(annotations=toggle)
def stop_capture() -> str:
    """Stop this client's collector and keep recorded data."""
    return collector.finish()


@server.tool(annotations=read)
def market_briefing(market: Market) -> dict[str, object]:
    """Read latest opportunities, preferences, trade notes and earlier advice for an exact Realm/Faction."""
    with closing(analyst.open_memory(DB)) as db:
        return analyst.context(db, market, "Review this market")


@server.tool(annotations=read)
def scan_history(market: Market, limit: Annotated[int, Field(ge=1, le=30)] = 10,
                 before_utc: str | None = None) -> list[dict[str, object]]:
    """List recent scan coverage, timeouts and alert counts. Use before_utc to look further back."""
    with closing(analyst.open_memory(DB)) as db:
        rows = db.execute("""SELECT stamp,json_extract(payload,'$.priced'),json_extract(payload,'$.requested'),
            json_extract(payload,'$.timeouts'),json_array_length(payload,'$.alerts') FROM scans
            WHERE market=? AND (? IS NULL OR stamp < ?) ORDER BY stamp DESC,rowid DESC LIMIT ?""",
                          (market, before_utc, before_utc, limit))
        return [dict(zip(("completedAt", "priced", "requested", "timeouts", "alerts"), r)) for r in rows]


@server.tool(annotations=append)
def record_trade_note(market: Market, text: Text) -> str:
    """Record a purchase, sale or observation the player reports."""
    with closing(analyst.open_memory(DB)) as db:
        analyst.remember(db, market, "note", "player via MCP", text)
    return "Trade note saved."


@server.tool(annotations=append)
def save_advice(market: Market, text: Text) -> str:
    """Save a recommendation as advice for future assistants. Returns are projected until sold."""
    with closing(analyst.open_memory(DB)) as db:
        analyst.remember(db, market, "advice", "MCP assistant", text)
    return "Advice saved."


@server.tool(annotations=ToolAnnotations(readOnlyHint=False, destructiveHint=True, idempotentHint=True, openWorldHint=False))
def set_preference(market: Market, name: Annotated[str, Field(min_length=1, max_length=100)], value: Text) -> str:
    """Set or replace one standing market preference such as a minimum cash reserve."""
    with closing(analyst.open_memory(DB)) as db, db:
        db.execute("INSERT OR REPLACE INTO facts VALUES (?,?,?)", (market, name, value))
    return "Preference saved."


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--http", action="store_true")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    server.settings.port = args.port
    try:
        server.run(transport="streamable-http" if args.http else "stdio")
    finally:
        collector.finish()
