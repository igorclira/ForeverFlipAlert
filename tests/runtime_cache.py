"""Run the shipped launcher against an existing target cache that requires a .pth hook."""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

source = Path(__file__).resolve().parents[1] / "companion"
with tempfile.TemporaryDirectory() as tmp:
    home = Path(tmp)
    app = home / "app"
    app.mkdir()
    shutil.copyfile(source / "start_mcp.py", app / "start_mcp.py")
    project = (source / "pyproject.toml").read_bytes()
    (app / "pyproject.toml").write_bytes(project)
    digest = hashlib.sha256(project).hexdigest()[:12]
    cache = home / ".foreverflip" / "runtime" / f"{sys.implementation.cache_tag}-{digest}"
    nested = cache / "win32" / "lib"
    nested.mkdir(parents=True)
    (nested / "ffa_bootstrap_probe.py").write_text("loaded = True\n")
    (cache / "probe.pth").write_text(f"{Path('win32') / 'lib'}\nimport ffa_bootstrap_probe\n")
    (app / "mcp_server.py").write_text(
        "import sys\nassert sys.modules['ffa_bootstrap_probe'].loaded\nprint('cached hook ran')\n")
    env = dict(os.environ, HOME=tmp, USERPROFILE=tmp, PIP_NO_INDEX="1")
    result = subprocess.run([sys.executable, "-I", str(app / "start_mcp.py")], env=env,
                            capture_output=True, text=True, check=True)
    assert result.stdout.strip() == "cached hook ran"

print("Passed cached runtime subdirectory discovery and .pth startup hook")
