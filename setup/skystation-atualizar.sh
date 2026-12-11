#!/bin/bash
# SkyStation: atualiza o console.   Uso:  sudo skystation-atualizar [--github]
#  - Na VM (pasta compartilhada /mnt/skystation): usa a pasta do projeto no Windows.
#  - No notebook (ou com --github): baixa a versão mais nova do GitHub.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Rode com sudo."; exit 1; }

REPO="skyy-thedev/skystation"
BRANCH="main"
SRC="/opt/skystation-src"

if [ "${1:-}" != "--github" ] && [ -f /mnt/skystation/setup/atualizar.sh ]; then
    exec bash /mnt/skystation/setup/atualizar.sh
fi

# 13.56: andamento para a barra do menu (Sistema → Atualizar o SkyStation): "porcentagem texto".
D=/var/lib/skystation/atualizar
progresso() {
    { [ -d "$D" ] && echo "$1 $2" > "$D/progresso.new" && mv -f "$D/progresso.new" "$D/progresso"; } 2>/dev/null || true
}

echo "==> Baixando $REPO ($BRANCH) do GitHub"
progresso 2 "Procurando a versão mais nova…"
SHA="$(curl -fsSL --max-time 20 "https://api.github.com/repos/$REPO/commits/$BRANCH" \
       | python3 -c 'import sys,json; print(json.load(sys.stdin)["sha"][:7])' 2>/dev/null || true)"
TMP="$(mktemp -d /opt/skystation-src.XXXXXX)"
# Baixa para um arquivo (e não direto no tar) para medir o andamento: o GitHub não informa o tamanho,
# então a referência é o tamanho do último download (guardado em $D/tamanho).
ESPERADO="$(cat "$D/tamanho" 2>/dev/null || echo 60000000)"
case "$ESPERADO" in ''|*[!0-9]*) ESPERADO=60000000 ;; esac
[ "$ESPERADO" -gt 0 ] || ESPERADO=60000000
curl -fsSL --max-time 300 -o "$TMP.tar.gz" "https://codeload.github.com/$REPO/tar.gz/refs/heads/$BRANCH" &
CURL_PID=$!
while kill -0 "$CURL_PID" 2>/dev/null; do
    B="$(stat -c %s "$TMP.tar.gz" 2>/dev/null || echo 0)"
    P=$(( 5 + 23 * (B > ESPERADO ? ESPERADO : B) / ESPERADO ))
    progresso "$P" "Baixando a versão nova… $(( B / 1000000 )) MB"
    sleep 1
done
if ! wait "$CURL_PID"; then
    rm -rf "$TMP" "$TMP.tar.gz"
    echo "Falha no download. Confira a internet (nmtui) e tente de novo."; exit 1
fi
{ stat -c %s "$TMP.tar.gz" > "$D/tamanho"; } 2>/dev/null || true
progresso 29 "Abrindo os arquivos…"
if ! tar xzf "$TMP.tar.gz" -C "$TMP" --strip-components=1; then
    rm -rf "$TMP" "$TMP.tar.gz"
    echo "Download corrompido. Confira a internet (nmtui) e tente de novo."; exit 1
fi
rm -f "$TMP.tar.gz"
[ -f "$TMP/setup/atualizar.sh" ] || { rm -rf "$TMP"; echo "Download incompleto."; exit 1; }
echo "${SHA:-?}" > "$TMP/.commit"
rm -rf "$SRC"
mv "$TMP" "$SRC"
chmod 755 "$SRC"
echo "==> Versão baixada: ${SHA:-desconhecida}"
exec bash "$SRC/setup/atualizar.sh"
