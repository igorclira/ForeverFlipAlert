"""Install dependencies into a versioned per-user cache, then run the server."""
import hashlib
import site
from pathlib import Path
import subprocess
import sys
import tempfile
import tomllib

HERE = Path(__file__).resolve().parent


def main():
    project = (HERE / "pyproject.toml").read_bytes()
    requirements = tomllib.loads(project.decode())["project"]["dependencies"]
    cache = Path.home() / ".foreverflip" / "runtime"
    cache.mkdir(parents=True, exist_ok=True)
    target = cache / (sys.implementation.cache_tag + "-" + hashlib.sha256(project).hexdigest()[:12])
    if not target.exists():
        with tempfile.TemporaryDirectory(dir=cache) as tmp:
            stage = Path(tmp) / "packages"
            subprocess.run([sys.executable, "-m", "pip", "install", "--disable-pip-version-check",
                            "--target", str(stage), *requirements], stdout=sys.stderr, check=True)
            try:
                stage.rename(target)
            except OSError:
                if not target.is_dir():
                    raise
    # pywin32 registers its nested modules and DLL directory through pywin32.pth.
    sys.path.insert(0, str(target))
    site.addsitedir(str(target))
    import runpy
    runpy.run_path(str(HERE / "mcp_server.py"), run_name="__main__")


if __name__ == "__main__":
    main()
