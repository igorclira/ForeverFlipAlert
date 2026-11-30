"""Package the Claude extension with the same server used by all transports."""
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED
root = Path(__file__).resolve().parents[1]
target = root / "dist" / "ForeverFlip.mcpb"
target.parent.mkdir(exist_ok=True)
with ZipFile(target, "w") as bundle:
    for path in ("companion/manifest.json","companion/analyst.py","companion/mcp_server.py","companion/pyproject.toml","LICENSE"):
        bundle.writestr(ZipInfo(Path(path).name), (root/path).read_bytes(), compress_type=ZIP_DEFLATED)
