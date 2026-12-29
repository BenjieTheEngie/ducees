"""Adapt a Godot Web export for a private HTTPS home-screen game."""
import gzip
from pathlib import Path
import shutil
import sys

out = Path(sys.argv[1])
src = Path(__file__).parent / "pocket"
for file in src.iterdir():
    shutil.copy(file, out / file.name)
wasm = (out / "index.wasm").read_bytes()
(out / "engine.bin").write_bytes(gzip.compress(wasm, compresslevel=7, mtime=0))
(out / "index.wasm").unlink()
launch = (src / "launch.js").read_text().replace("WASM_BYTES",str(len(wasm)))
launch = launch.replace("PACK_BYTES",str((out / "index.pck").stat().st_size))
(out / "launch.js").write_text(launch)
# The host has a per-file limit. Stream the compressed engine without
# changing how game data, audio worklets or external requests are fetched.
loader = out / "index.js"
code = loader.read_text()
marker = "return fetch(file).then(function (response) {"
assert code.count(marker) == 1, "Check the preloader after upgrading Godot"
loader.write_text(code.replace(marker, """const data = file === 'index.wasm'
            ? fetch('engine.bin').then(r => {
                if (!r.ok) throw new Error('Could not retrieve the engine.');
                return new Response(r.body.pipeThrough(new DecompressionStream('gzip')),
                                    {headers:{'Content-Type':'application/wasm'}});
              })
            : fetch(file);
        return data.then(function (response) {"""))
