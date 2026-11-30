# Connect ForeverFlip

On Windows, extract the project ZIP and double-click **Connect ForeverFlip.cmd**. The launcher uses Python 3.11+ and downloads the MCP runtime on first use. If you need the WoW addon, use **Install or check WoW addon** and select the game folder. Local clients share the existing database in the current Windows user's `.foreverflip` folder.

| Client | Connection |
| --- | --- |
| Google Antigravity | Click **Antigravity** and refresh MCP servers or restart Antigravity. The launcher registers the server in the global `~/.gemini/config/mcp_config.json`. |
| Claude Desktop | Click **Claude Desktop** and restart Claude. Alternatively install `dist/ForeverFlip.mcpb` in Desktop Extensions on a host that supports the uv runtime. |
| Gemini CLI on Windows | Click **Gemini CLI** and restart the CLI. |
| ChatGPT | In the launcher, open **Get tunnel ID**, associate a private tunnel with your ChatGPT workspace, then create a restricted runtime key with Tunnels Read + Use. Enter both and click **Connect ChatGPT**. Once ready, in ChatGPT Plugins choose **Add custom MCP server → Tunnel**, select your tunnel and install the plugin. Keep the launcher open. Workspace tunnel and plugin permissions apply. |
| Other local MCP clients | Click **Copy standard MCP config**. The generated command and arguments work with stdio clients. Clients using another configuration syntax can use those same values. |
| Streamable HTTP clients | Start `python companion/start_mcp.py --http` on the machine holding your scans. Connect to `http://127.0.0.1:8765/mcp` on that machine. Cloud clients require a private tunnel or authenticated deployment. |

Ask **“Check ForeverFlip status and tell me when my last scan finished.”** To collect new scans, open WoW on the primary display, turn on `/ffa feed` if the panel is hidden, open the AH and run `/ffa scan`. Ask your connected assistant **“Start ForeverFlip capture.”** The collector runs in that client's server process while it stays open. Run one collector per PC. Other clients can read the same SQLite data concurrently. If you already use the desktop watcher, you can continue using it.

The tools read market briefings and scan history, start or stop capture, save a trade note, update a strategy preference and save advice. Call `get_status` to find an exact realm/faction. A briefing includes three scans, twenty trade notes, three earlier recommendations and all standing preferences. Writes persist across restarts. Forecasts and completed sales have distinct records.

Windows setup adds only the ForeverFlip entry to each selected client's JSON and backs up its previous config. It copies server files into a versioned directory under `~/.foreverflip/app` so the download folder can be moved. The ChatGPT bridge downloads the checksum-verified official OpenAI Windows tunnel client. The bridge keeps the runtime key in process memory and binds the MCP server to loopback.

[Antigravity MCP settings](https://antigravity.google/docs/mcp) · [Private tunnel setup](https://developers.openai.com/api/docs/guides/secure-mcp-tunnels) · [ChatGPT custom MCP servers](https://developers.openai.com/api/docs/guides/custom-mcp-server)
