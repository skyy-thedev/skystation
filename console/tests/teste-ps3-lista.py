#!/usr/bin/env python3
"""13.58: o sky-ps3 acha os jogos de PS3 do mesmo jeito que o menu.

- pasta de sistema escrita "PS3" ou "PlayStation 3" (no NTFS o Linux diferencia maiúsculas);
- jogo em pasta com uma pasta a mais por fora (Jogo/BLUS30xxx/PS3_GAME, como o 7-Zip extrai);
- .iso solto e .iso dentro de pasta continuam aparecendo.
"""
import importlib.machinery, importlib.util, io, json, os, struct, sys, tempfile
from contextlib import redirect_stdout

AQUI = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_loader("ps3", importlib.machinery.SourceFileLoader(
    "ps3", os.path.join(AQUI, "..", "bin", "sky-ps3")))
ps3 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ps3)
falhas = 0


def ok(cond, msg):
    global falhas
    print(("ok   " if cond else "FALHA ") + msg)
    if not cond:
        falhas += 1


def sfo(titulo, tid, cat="DG"):
    chaves = [("CATEGORY", cat), ("TITLE", titulo), ("TITLE_ID", tid)]
    knames = b"".join(k.encode() + b"\0" for k, _ in chaves)
    knames += b"\0" * (-len(knames) % 4)
    dados, idx, koff, doff = b"", b"", 0, 0
    for k, v in chaves:
        raw = v.encode() + b"\0"
        tam = len(raw) + (-len(raw) % 4)
        idx += struct.pack("<HHIII", koff, 0x0204, len(raw), tam, doff)
        dados += raw + b"\0" * (tam - len(raw))
        koff += len(k) + 1
        doff += tam
    key0 = 20 + len(idx)
    return b"\0PSF" + struct.pack("<IIII", 0x101, key0, key0 + len(knames), len(chaves)) + idx + knames + dados


def jogo(pasta, titulo, tid):
    os.makedirs(os.path.join(pasta, "PS3_GAME", "USRDIR"), exist_ok=True)
    with open(os.path.join(pasta, "PS3_GAME", "PARAM.SFO"), "wb") as f:
        f.write(sfo(titulo, tid))


raiz = tempfile.mkdtemp()
hd = os.path.join(raiz, "skyroms")
interno = os.path.join(raiz, "home", "roms")
os.makedirs(interno)
jogo(os.path.join(hd, "PS3", "God of War III"), "God of War III", "BCUS98111")
jogo(os.path.join(hd, "PS3", "inFamous", "BCUS98119-[inFAMOUS]"), "inFAMOUS", "BCUS98119")
jogo(os.path.join(interno, "PlayStation 3", "The Last of Us"), "The Last of Us", "BCUS98174")
ps3.BASES = [(os.path.join(interno, "ps3"), "interno"), (os.path.join(hd, "ps3"), "skyroms")]
ps3.RP = os.path.join(raiz, "rpcs3")

buf = io.StringIO()
with redirect_stdout(buf):
    ps3.listar()
d = json.loads(buf.getvalue())
ids = {j["id"]: j for j in d["jogos"]}
ok("BCUS98111" in ids, "pasta SKYROMS/PS3 (maiúscula) é lida")
ok("BCUS98174" in ids, "pasta \"PlayStation 3\" é lida")
ok("BCUS98119" in ids and ids["BCUS98119"]["path"].endswith("BCUS98119-[inFAMOUS]"),
   "jogo com uma pasta a mais por fora: abre a de dentro (a que tem PS3_GAME)")
ok(ids.get("BCUS98111", {}).get("onde") == "skyroms", "jogo do HD marcado como skyroms")
ok(len(d["jogos"]) == 3, f"3 jogos, sem repetir ({len(d['jogos'])})")

print("falhas:", falhas)
sys.exit(1 if falhas else 0)
