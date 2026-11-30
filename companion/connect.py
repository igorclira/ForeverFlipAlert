"""Windows setup for local MCP clients and the ChatGPT private tunnel."""
import hashlib
import json
import os
from pathlib import Path
import platform
import queue
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time
import tkinter as tk
from tkinter import filedialog, messagebox, ttk
import urllib.request
import webbrowser
import zipfile

HERE = Path(__file__).resolve().parent
HOME = Path.home() / ".foreverflip"
FILES = ("analyst.py", "mcp_server.py", "start_mcp.py", "pyproject.toml")
TUNNEL_VERSION = "v0.0.21"
CHECKSUMS = {"AMD64": "2faf80ae62b58485fcef534cd3f78cd8b82e71cb04d14c2a5c73dbb4eb6c575a",
             "ARM64": "6cb625dbc7a9b0e5dc62e4844bd97f421dd88ec0bd135654c66abccd0aa01a5e"}


def provision(root, source=HERE):
    root.mkdir(parents=True, exist_ok=True)
    signature = hashlib.sha256(b"".join((source / name).read_bytes() for name in FILES)).hexdigest()[:20]
    dest = root / signature
    if not dest.is_dir():
        with tempfile.TemporaryDirectory(dir=root) as tmp:
            stage = Path(tmp) / "app"
            stage.mkdir()
            for name in FILES:
                shutil.copyfile(source / name, stage / name)
            try:
                stage.rename(dest)
            except OSError:
                if not dest.is_dir():
                    raise
    return dest


def configure(path, entry):
    path.parent.mkdir(parents=True, exist_ok=True)
    original = path.read_bytes() if path.exists() else None
    config = json.loads(original.decode("utf-8-sig")) if original is not None else {}
    if not isinstance(config, dict) or not isinstance(config.get("mcpServers", {}), dict):
        raise ValueError(f"Could not read the MCP server list in {path}.")
    servers = config.setdefault("mcpServers", {})
    if servers.get("foreverflip") == entry:
        return
    servers["foreverflip"] = entry
    data = (json.dumps(config, indent=2, ensure_ascii=False) + "\n").encode()
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as out:
        tmp = Path(out.name)
        out.write(data)
    try:
        if original is not None:
            with tempfile.NamedTemporaryFile(dir=path.parent, prefix=path.name+".before-foreverflip-", suffix=".bak", delete=False) as backup:
                backup.write(original)
        if (path.read_bytes() if path.exists() else None) != original:
            raise ValueError("Another app changed the config. Click Connect again.")
        os.replace(tmp, path)
    finally:
        tmp.unlink(missing_ok=True)


def install_addon(game):
    if game.name.lower() != "_forever_":
        game = game / "_forever_"
    addons = game / "Interface" / "AddOns"
    if not addons.is_dir():
        raise ValueError("Choose your WoW _forever_ folder or the World of Warcraft folder containing it.")
    source = HERE.parent / "ForeverFlipAlert"
    dest = addons / source.name
    files = ("ForeverFlipAlert.toc", "AnalystFeed.lua", "ForeverFlipAlert.lua")
    if all((dest/name).is_file() and (dest/name).read_bytes() == (source/name).read_bytes() for name in files):
        return "The feed-enabled addon is already installed."
    if dest.is_symlink() or (dest.exists() and not dest.is_dir()):
        raise ValueError("Existing addon path is a link or file. Choose the installed addon folder manually.")
    with tempfile.TemporaryDirectory(dir=addons) as tmp:
        stage = Path(tmp) / "new"
        shutil.copytree(source, stage)
        backup = None
        if dest.exists():
            # Keep local edits outside AddOns so WoW cannot load a second copy.
            backups = game / "ForeverFlip Backups"
            backups.mkdir(exist_ok=True)
            backup = Path(tempfile.mkdtemp(prefix="addon-", dir=backups)) / dest.name
            dest.rename(backup)
        try:
            stage.rename(dest)
        except OSError:
            if backup is not None:
                backup.rename(dest)
            raise
    return "Addon installed. In WoW, /reload and use /ffa feed at the Auction House."


def tunnel_client(folder):
    arch = platform.machine().upper()
    checksum = CHECKSUMS[arch]
    name = "tunnel-client-" + TUNNEL_VERSION + "-windows-" + arch.lower() + ".zip"
    archive = HOME / name
    if not archive.is_file() or hashlib.sha256(archive.read_bytes()).hexdigest() != checksum:
        url = "https://github.com/openai/tunnel-client/releases/download/" + TUNNEL_VERSION + "/" + name
        with urllib.request.urlopen(url, timeout=60) as response, tempfile.NamedTemporaryFile(dir=HOME, delete=False) as out:
            tmp = Path(out.name)
            try:
                shutil.copyfileobj(response, out)
            finally:
                out.close()
                if hashlib.sha256(tmp.read_bytes()).hexdigest() != checksum:
                    tmp.unlink()
                    raise ValueError("Tunnel-client download failed its checksum. Try again.")
                os.replace(tmp, archive)
    with zipfile.ZipFile(archive) as z:
        member = next(name for name in z.namelist() if Path(name).name.lower() == "tunnel-client.exe")
        dest = folder / "tunnel-client.exe"
        with z.open(member) as src, dest.open("wb") as out:
            shutil.copyfileobj(src, out)
        return dest


def bridge(app, python, tunnel_id, key, stop, updates):
    try:
        updates.put("Preparing OpenAI's tunnel client and the local server…")
        with tempfile.TemporaryDirectory() as tmp, (HOME / "bridge.log").open("w") as log:
            folder = Path(tmp)
            exe = tunnel_client(folder)
            with socket.socket() as sock:
                sock.bind(("127.0.0.1", 0))
                port = sock.getsockname()[1]
            args = dict(stdout=log, stderr=log, creationflags=subprocess.CREATE_NO_WINDOW)
            processes = []
            try:
                if stop.is_set():
                    return
                server = subprocess.Popen([python, str(app/"start_mcp.py"), "--http", "--port", str(port)], **args)
                processes.append(server)
                deadline = time.monotonic() + 240
                while not stop.wait(.25):
                    if server.poll() is not None or time.monotonic() > deadline:
                        raise RuntimeError("Local server failed to start. Open the bridge log for details.")
                    try:
                        with socket.create_connection(("127.0.0.1",port),timeout=.25):
                            break
                    except OSError:
                        continue
                if stop.is_set():
                    return
                health = folder / "health-url"
                tunnel = subprocess.Popen([str(exe), "run", "--mcp.server-url", f"http://127.0.0.1:{port}/mcp",
                    "--health.listen-addr", "127.0.0.1:0", "--health.url-file", str(health)],
                    env=dict(os.environ, CONTROL_PLANE_TUNNEL_ID=tunnel_id, CONTROL_PLANE_API_KEY=key), **args)
                processes.append(tunnel)
                updates.put("Connecting to your OpenAI workspace…")
                opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
                ready = False
                while not stop.wait(1):
                    if any(p.poll() is not None for p in processes):
                        raise RuntimeError("Connection stopped. Check your tunnel ID and key or open the bridge log.")
                    try:
                        base = health.read_text().strip().rstrip("/")
                        if not base.startswith("http://127.0.0.1:"):
                            continue
                        with opener.open(base + "/readyz", timeout=2) as r:
                            current = r.status == 200
                    except (OSError,ValueError):
                        current = False
                    if current != ready:
                        updates.put("Tunnel ready. In ChatGPT Plugins select Add custom MCP server → Tunnel."
                                    if current else "Reconnecting…")
                        ready = current
            finally:
                for p in reversed(processes):
                    if p.poll() is None:
                        p.terminate()
                    p.wait()
    except Exception as exc:
        updates.put(str(exc))
    finally:
        updates.put(None)


def main():
    root = tk.Tk()
    root.title("ForeverFlip · Connect an assistant")
    pane = ttk.Frame(root, padding=20)
    pane.grid(sticky="nsew")
    ttk.Label(pane, text="Connect ForeverFlip", font=("Segoe UI", 16)).pack(anchor="w")
    app = provision(HOME / "app")
    python = str(Path(sys.executable).with_name("python.exe")) if sys.platform=="win32" else sys.executable
    entry = {"command": python, "args": [str(app/"start_mcp.py")]}
    configs = {"Antigravity": Path.home()/".gemini/config/mcp_config.json",
               "Gemini CLI": Path.home()/".gemini/settings.json",
               "Claude Desktop": Path(os.environ.get("APPDATA", Path.home()))/"Claude/claude_desktop_config.json"}
    status = tk.StringVar(value="Choose the assistant you use on this PC.")
    ttk.Label(pane,textvariable=status,wraplength=500).pack(anchor="w", pady=10)

    def game_setup():
        try:
            selected = filedialog.askdirectory(title="Select your WoW _forever_ folder")
            if selected:
                status.set(install_addon(Path(selected)))
        except (OSError,ValueError) as exc:
            messagebox.showerror("Install addon", str(exc))
    ttk.Button(pane,text="Install or check WoW addon",command=game_setup).pack(anchor="w", pady=4)

    def install(client):
        try:
            configure(configs[client],entry)
            status.set(f"Preparing {client}. First connection downloads dependencies…")
            def prepare():
                try:
                    with (HOME/"setup.log").open("a") as log:
                        subprocess.run([python,str(app/"start_mcp.py"),"--help"],stdout=log,stderr=log,
                                       check=True,creationflags=subprocess.CREATE_NO_WINDOW)
                    events.put(f"Ready for {client}. Refresh MCP servers or restart the client, then ask for ForeverFlip status.")
                except (OSError, subprocess.SubprocessError) as error:
                    events.put(f"Setup failed. See {HOME / 'setup.log'} ({error}).")
            threading.Thread(target=prepare,daemon=True).start()
        except (OSError,ValueError) as exc:
            messagebox.showerror("Connection setup", str(exc))

    buttons = ttk.Frame(pane)
    buttons.pack(anchor="w")
    for client in configs:
        ttk.Button(buttons,text=client,command=lambda c=client: install(c)).pack(side="left",padx=2)

    def copy():
        root.clipboard_clear()
        root.clipboard_append(json.dumps({"mcpServers":{"foreverflip":entry}},indent=2))
        status.set("Local stdio configuration copied. Paste it into your client's MCP settings.")
    ttk.Button(pane,text="Copy standard MCP config",command=copy).pack(anchor="w",pady=8)

    box = ttk.LabelFrame(pane,text="ChatGPT private connection",padding=8)
    box.pack(fill="x",pady=6)
    fields = []
    for i,(label,url) in enumerate((("Get tunnel ID","https://platform.openai.com/settings/organization/tunnels"),
                                 ("Get runtime key","https://platform.openai.com/settings/organization/api-keys"))):
        ttk.Button(box,text=label,command=lambda u=url:webbrowser.open(u)).grid(row=i,column=0,sticky="ew")
        field = ttk.Entry(box,width=42,show="*" if i else "")
        field.grid(row=i,column=1,pady=3)
        fields.append(field)
    ttk.Label(box,text="Associate the tunnel with your ChatGPT workspace. The key needs Tunnels Read + Use.",
              wraplength=450).grid(row=2,columnspan=2,sticky="w")
    events, stop = queue.Queue(), threading.Event()
    worker = None
    closing = False

    def connect():
        nonlocal worker
        tunnel_id,key=(f.get().strip() for f in fields)
        if not tunnel_id or not key:
            status.set("Enter the tunnel ID and runtime key to connect ChatGPT.")
            return
        fields[1].delete(0,"end")
        launch.state(["disabled"])
        worker=threading.Thread(target=bridge,args=(app,python,tunnel_id,key,stop,events))
        worker.start()
    launch=ttk.Button(box,text="Connect ChatGPT",command=connect)
    launch.grid(row=3,column=0,pady=5)
    ttk.Button(box,text="ChatGPT Plugins",command=lambda:webbrowser.open("https://chatgpt.com/plugins")).grid(row=3,column=1)

    def open_log():
        path=HOME/"bridge.log"
        if path.is_file():
            os.startfile(path)
        else:
            status.set("The bridge log is created when you connect ChatGPT.")
    ttk.Button(box,text="Open bridge log",command=open_log).grid(row=4,column=0)
    def close():
        nonlocal closing
        closing=True
        stop.set()
        status.set("Closing…")
    def tick():
        while not events.empty():
            item=events.get_nowait()
            if item is None:
                launch.state(["!disabled"])
            else:
                status.set(item)
        if closing and (worker is None or not worker.is_alive()):
            root.destroy()
        else:
            root.after(200,tick)
    root.protocol("WM_DELETE_WINDOW",close)
    root.after(200,tick)
    root.mainloop()


if __name__ == "__main__":
    main()
