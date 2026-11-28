"""Monta os dados do painel de benchmarks do SkyStation a partir dos CSVs do HD (SKYROMS/benchmarks)."""
import csv, glob, json, os, statistics as st, subprocess, datetime as dt
B = "/mnt/user-data/uploads/benchmarks"
REPO = "/home/claude/skystation"
OUT = "/home/claude/dash"

def num(v):
    try: return float(v)
    except (TypeError, ValueError): return None

# versões (commits) para saber qual versão já existia na hora da partida
log = subprocess.run(["git", "-C", REPO, "log", "--since=2026-11-14", "--format=%h|%aI|%s"], capture_output=True, text=True).stdout
commits = []
for l in log.strip().split("\n"):
    h, d, s = l.split("|", 2)
    v = s.split(":")[0] if s[:2] == "13" else ""
    commits.append((dt.datetime.fromisoformat(d).astimezone(dt.timezone(dt.timedelta(hours=-3))).replace(tzinfo=None), h, v, s))
commits.sort()
def versao_em(t):
    v = ""
    for (ct, h, ver, s) in commits:
        if ct <= t and ver: v = ver
    return v

def sistema(i):
    p = i.split("-")[0]
    return {"ps1": "PS1", "ps2": "PS2", "ps3": "PS3", "ps4": "PS4", "x360": "Xbox 360", "vita": "Vita", "wiiu": "Wii U",
            "snes": "SNES", "md": "Mega Drive", "pc": "PC", "dc": "Dreamcast"}.get(p, p.upper() if p else "")

# A) sessões com FPS (MangoHud)
ses = []
for r in csv.DictReader(open(f"{B}/resumo.csv"), delimiter=";"):
    t = dt.datetime.strptime(r["data"], "%Y-%m-%d %H:%M")
    if num(r["minutos"]) is None or num(r["minutos"]) < 1: continue   # aberturas de segundos não dizem nada
    ses.append({"inicio": t.strftime("%Y-%m-%d %H:%M"), "dia": t.strftime("%d/%m"), "jogo": r["jogo"].replace("  ", " "),
                "sistema": sistema(r["id"]) if r["id"] else r["emulador"], "emulador": r["emulador"],
                "minutos": num(r["minutos"]), "fps_medio": num(r["fps_medio"]), "fps_1pct": num(r["fps_1pct_low"]),
                "meta": num(r["meta"]), "pct_abaixo_meta": num(r["pct_abaixo_meta"]), "engasgos_min": num(r["engasgos_min"]),
                "temp_max": num(r["temp_max"]), "pct_quente": num(r["pct_quente"]), "cpu_mhz": num(r["cpu_mhz_mediana"]),
                "gpu_uso": num(r["gpu_uso_mediano"]), "ram_gb": num(r["ram_max_gb"]), "gargalo": r["gargalo"],
                "atingiu_meta": "sim" if num(r["fps_medio"]) and num(r["meta"]) and num(r["fps_medio"]) >= 0.95 * num(r["meta"]) else "não",
                "versao": versao_em(t)})

# B) partidas pelo monitor do sistema (todas, inclusive PC sem MangoHud)
linhas = []
for f in sorted(glob.glob(f"{B}/sistema/sistema-2026-11-*.csv")):
    dia = os.path.basename(f)[8:18]
    for r in csv.DictReader(open(f), delimiter=";"):
        try: t = dt.datetime.strptime(dia + " " + r["hora"], "%Y-%m-%d %H:%M:%S")
        except ValueError: continue
        linhas.append((t, r))
linhas.sort(key=lambda x: x[0])
blocos, cur = [], None
for t, r in linhas:
    jogando = r["estado"] in ("jogo", "home")
    nome = r.get("jogo_nome") or ""
    if jogando and cur and (t - cur["fim"]).total_seconds() < 90 and (not nome or not cur["nome"] or nome == cur["nome"]):
        cur["rows"].append(r); cur["fim"] = t; cur["nome"] = cur["nome"] or nome; cur["id"] = cur["id"] or r.get("jogo_id", "")
    elif jogando:
        cur = {"ini": t, "fim": t, "rows": [r], "nome": nome, "id": r.get("jogo_id", "")}; blocos.append(cur)
    else:
        cur = None
# partidas de antes da 13.50 (sem o nome do jogo no monitor), identificadas pelos logs de SKYROMS/diag
CONHECIDAS = {"2026-11-23 23:07": ("Hogwarts Legacy (provável)", "PC"), "2026-11-26 00:00": ("Death Stranding", "PC"),
              "2026-11-26 00:46": ("Death Stranding", "PC"), "2026-11-27 09:11": ("Death Stranding", "PC"),
              "2026-11-27 01:46": ("Death Stranding", "PC")}
def casar(b):
    k = b["ini"].strftime("%Y-%m-%d %H:%M")
    if k in CONHECIDAS: return CONHECIDAS[k]
    for s in ses:
        ts = dt.datetime.strptime(s["inicio"], "%Y-%m-%d %H:%M")
        if abs((ts - b["ini"]).total_seconds()) < 180: return s["jogo"], s["sistema"]
    return None, None
part, serie = [], []
for b in blocos:
    mins = (b["fim"] - b["ini"]).total_seconds() / 60
    if mins < 1.5: continue
    rows = b["rows"]
    col = lambda k: [v for v in (num(x.get(k)) for x in rows) if v is not None]
    nome, sis = b["nome"], sistema(b["id"]) if b["id"] else ""
    if not nome:
        nome, sis = casar(b)
        nome = nome or "Jogo sem nome (antes da 13.50)"; sis = sis or "?"
    gp, gm, tc, cm = col("gpu_pct"), col("gpu_mhz"), col("cpu_temp"), col("cpu_mhz")
    trav = [1 for x in rows if (num(x.get("gpu_pct")) or 0) >= 80 and (num(x.get("gpu_mhz")) or 9999) <= 400]
    q90 = sorted(gp)[int(.9 * (len(gp) - 1))] if gp else 0
    p = {"inicio": b["ini"].strftime("%Y-%m-%d %H:%M"), "dia": b["ini"].strftime("%d/%m"), "jogo": nome, "sistema": sis,
         "tipo": "PC" if sis == "PC" else "App" if b["id"] in ("heroic", "steam") or sis in ("HEROIC", "STEAM") else "Emulador" if sis != "?" else "?",
         "minutos": round(mins, 1), "gpu_uso_med": round(st.median(gp)) if gp else None,
         "gpu_mhz_med": round(st.median(gm)) if gm else None, "temp_max": max(tc) if tc else None,
         "pct_acima_90c": round(100 * sum(1 for v in tc if v >= 90) / len(tc)) if tc else None,
         "cpu_mhz_med": round(st.median(cm)) if cm else None,
         "ram_max_gb": round(max(col("ram_mb")) / 1024, 1) if col("ram_mb") else None,
         "pct_gpu_presa": round(100 * len(trav) / len(rows)),
         "abriu": "sim" if q90 >= 5 else "não (GPU parada)", "versao": versao_em(b["ini"])}
    part.append(p)
    # C) série por minuto das partidas longas (para o gráfico de calor)
    if (mins >= 20 and p["abriu"] == "sim" and p["tipo"] in ("PC", "Emulador")) or (nome == "Death Stranding" and mins >= 13):
        rot = f"{nome} · {p['dia']} {b['ini'].strftime('%H:%M')}"
        porm = {}
        for x in rows:
            hh = dt.datetime.strptime(x["hora"], "%H:%M:%S")
            m = int(((hh - b["ini"].replace(year=1900, month=1, day=1)).total_seconds() % 86400) // 60)
            porm.setdefault(m, []).append(x)
        for m, xs in sorted(porm.items()):
            g = lambda k: [v for v in (num(y.get(k)) for y in xs) if v is not None]
            if not g("cpu_temp"): continue
            serie.append({"partida": rot, "minuto": m, "temp": round(st.median(g("cpu_temp"))),
                          "gpu_mhz": round(st.median(g("gpu_mhz"))) if g("gpu_mhz") else None,
                          "cpu_mhz": round(st.median(g("cpu_mhz"))) if g("cpu_mhz") else None,
                          "gpu_uso": round(st.median(g("gpu_pct"))) if g("gpu_pct") else None})
meta = [{"label": "montar.py", "value": open(__file__).read(), "type": "code", "lang": "python"},
        {"label": "Entrada", "value": "SKYROMS/benchmarks/resumo.csv e sistema/sistema-2026-11-*.csv (28/11 20h)"}, {"label": "Versão", "value": "última versão publicada no GitHub na hora da partida (a instalada pode ser mais antiga até o Atualizar)"}]
for nome, rows in (("sessoes", ses), ("partidas", part), ("calor", serie)):
    json.dump({"rows": rows, "meta": meta}, open(f"{OUT}/{nome}.json", "w"), ensure_ascii=False)
    print(nome, len(rows))
