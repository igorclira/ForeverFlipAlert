"""Exercise Antigravity's generated config, the bundled Claude server and Streamable HTTP."""
import asyncio
import json
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
from zipfile import ZipFile

import httpx
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client
from mcp.client.streamable_http import streamable_http_client

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "companion"))
from connect import configure, provision


async def check(streams, write=False):
    async with ClientSession(*streams) as session:
        assert (await session.initialize()).serverInfo.name == "ForeverFlip"
        names = {t.name for t in (await session.list_tools()).tools}
        assert names == {"get_status","market_briefing","start_capture","stop_capture","scan_history",
                         "record_trade_note","save_advice","set_preference"}
        market = "Forever/Horde"
        if write:
            for tool,args in (("record_trade_note",{"text":"Sold six flasks"}),
                              ("save_advice",{"text":"Recheck the shelf"}),
                              ("set_preference",{"name":"reserve","value":"Keep 10g"})):
                assert not (await session.call_tool(tool, {"market":market, **args})).isError
        ctx = (await session.call_tool("market_briefing",{"market":market})).structuredContent
        assert ctx["playerNotes"][0]["text"] == "Sold six flasks"
        assert ctx["previousAdvice"][0]["text"] == "Recheck the shelf"
        assert ctx["standingInstructions"]["reserve"] == "Keep 10g"
        assert ctx["recentScansNewestFirst"][0]["priced"] == 12
        rows = (await session.call_tool("scan_history",{"market":market})).structuredContent
        assert rows["result"][0]["timeouts"] == 2
        assert (await session.call_tool("scan_history",{"market":market,"limit":99})).isError


async def main():
    with tempfile.TemporaryDirectory() as tmp:
        tmp=Path(tmp)
        app=provision(tmp/"installed app")
        config=tmp/".gemini/config/mcp_config.json"
        config.parent.mkdir(parents=True)
        other={"command":"some-other-tool"}
        before=json.dumps({"mcpServers":{"other":other},"keep":True})
        config.write_text(before)
        entry={"command":sys.executable,"args":[str(app/"start_mcp.py")]}
        configure(config,entry)
        configure(config,entry)
        assert [p.read_text() for p in config.parent.glob("*.bak")]==[before]
        entries=json.loads(config.read_text())
        assert entries["keep"] and entries["mcpServers"]["other"]==other
        spec=entries["mcpServers"]["foreverflip"]
        db=tmp/"memory.sqlite3"
        env=dict(os.environ, FFA_DB=str(db), PYTHONDONTWRITEBYTECODE="1")
        scan=dict(version=1,realm="Forever",faction="Horde",completedAt="2026-11-29T17:00:00Z",
                  requested=60,priced=12,bagGoldCopper=50000,timeouts=2,alerts=[])
        subprocess.run([sys.executable,str(app/"analyst.py"),"--db",str(db),"ingest"],text=True,input=json.dumps(scan),check=True)
        async with stdio_client(StdioServerParameters(**spec,env=env)) as streams:
            await check(streams,write=True)
        with ZipFile(ROOT/"dist/ForeverFlip.mcpb") as archive:
            archive.extractall(tmp/"bundle")
        manifest=json.loads((tmp/"bundle/manifest.json").read_text())
        script=tmp/"bundle"/manifest["server"]["entry_point"]
        async with stdio_client(StdioServerParameters(command=sys.executable,args=[str(script)],env=env)) as streams:
            await check(streams)
        with socket.socket() as sock:
            sock.bind(("127.0.0.1",0))
            port=sock.getsockname()[1]
        proc=subprocess.Popen([sys.executable,str(app/"mcp_server.py"),"--http","--port",str(port)],env=env)
        try:
            for _ in range(100):
                if proc.poll() is not None:
                    raise RuntimeError("HTTP server stopped")
                try:
                    _,writer=await asyncio.open_connection("127.0.0.1",port)
                    writer.close()
                    await writer.wait_closed()
                    break
                except OSError:
                    await asyncio.sleep(.1)
            async with httpx.AsyncClient(trust_env=False) as client:
                async with streamable_http_client(f"http://127.0.0.1:{port}/mcp",http_client=client) as (reader,writer,_):
                    await check((reader,writer))
        finally:
            proc.terminate()
            proc.wait(timeout=10)
    print("Passed config merge, generated Antigravity launch, Claude bundle, HTTP and cross-client memory")


if __name__=="__main__":
    asyncio.run(main())
