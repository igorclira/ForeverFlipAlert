"""Run from repo root: python tests/companion_replay.py (requires Pillow and lua or texlua)."""
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "companion"))
from analyst import Receiver, unpack_page


def cli(db, *args, stdin=None):
    return subprocess.run([sys.executable, "companion/analyst.py", "--db", str(db), *args], input=stdin,
                          text=True, capture_output=True, check=True).stdout


lua = shutil.which("lua") or shutil.which("texlua")
output = subprocess.check_output([lua, "tests/feed_frames.lua"], text=True)
packets = []
for line in output.splitlines():
    if len(line) != 512:
        continue
    frame = Image.new("L", (32, 16))
    frame.putdata([255 * int(bit) for bit in line])
    scaled = frame.resize((160, 80), Image.Resampling.NEAREST)
    packet = unpack_page(scaled)
    assert packet is not None
    packets.append(packet)
    frame.putpixel((0, 4), 255 - frame.getpixel((0, 4)))
    assert unpack_page(frame) is None
assert len(packets) > 1
receiver = Receiver()
for packet in reversed(packets[1:]):
    assert receiver.accept(packet) is None
    assert receiver.accept(packet) is None
scan = receiver.accept(packets[0])
assert scan["alerts"][0]["name"] == 'Flask "A"' and scan["alerts"][0]["projectedProfitCopper"] == 33500
assert receiver.accept(packets[0]) is None

with tempfile.TemporaryDirectory() as tmp:
    db = Path(tmp)/"memory.sqlite3"
    cli(db, "ingest", stdin=(json.dumps(scan)+"\n")*2)
    assert cli(db, "markets").strip() == "Realm/Horde 1"
    cli(db, "note", "Realm/Horde", "Sold six flasks")
    cli(db, "fact", "Realm/Horde", "reserve", "Keep 10g liquid")
    def adapter(name):
        script = Path(tmp)/(name+".py")
        script.write_text("import json,sys\nc=json.load(sys.stdin)['context']\n"
                          "print(str(len(c['previousAdvice']))+' prior; '+c['playerNotes'][0]['text'])\n")
        return str(script)
    for idx, name in enumerate(("first_provider","second_provider")):
        result = cli(db, "ask", "Realm/Horde", "Review flasks", "--adapter", sys.executable, adapter(name))
        assert result.strip() == f"{idx} prior; Sold six flasks"
    ctx = json.loads(cli(db, "ask", "Realm/Horde", "recap"))["context"]
    assert ctx["standingInstructions"]["reserve"] == "Keep 10g liquid"
    assert len(ctx["previousAdvice"]) == 2 and len(ctx["recentScansNewestFirst"]) == 1
print("Passed Lua screen frames, corrupt/duplicate/out-of-order pages, restart, and adapter swap")
