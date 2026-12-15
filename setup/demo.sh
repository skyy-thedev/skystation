#!/bin/bash
# SkyStation 13.57: versão DEMO para pendrive pequeno (4 ou 8 GB). Comando: skystation-demo
#
# Gera, a partir do SkyStation que está rodando (o pendrive de 64 GB), uma imagem .img enxuta para
# gravar com o Rufus num pendrive de 4 ou 8 GB e dar boot em outro PC. O sistema que está rodando
# NÃO é alterado: tudo é copiado para arquivos de trabalho e enxugado lá.
#
# Uso (como root, no console: Ctrl+Alt+F2, usuário sky):
#   sudo skystation-demo 8            imagem para pendrive de 8 GB (padrão)
#   sudo skystation-demo 4            imagem para pendrive de 4 GB (mais enxuta: sem os emuladores grandes)
#   opções:  --saida <arquivo.img>    onde gravar (padrão: SKYROMS/demo/skystation-demo-<N>gb.img)
#            --xz                     também gera <arquivo>.img.xz (menor para mandar pela internet;
#                                     o Rufus grava o .xz direto)
#
# O que vai na demo: o sistema inteiro (launcher, temas, SkyNetwork, SkyStore, Central web…), os jogos
# originais (Dead Zone, Sky Dodge, Sky Snake), o RetroArch com todos os núcleos e, na de 8 GB, os
# emuladores grandes (PS2, PS3, Xbox 360, Wii U, Vita, PS4, Xbox). Não precisa do HD SKYROMS.
#
# O que fica de fora (sempre): seus jogos, BIOS e firmwares (PS2/PS3/Vita… são de cada um), saves,
# capturas, perfis, troféus, a conta da SkyNetwork, a conta do RPCN, senhas de Wi-Fi, controles
# pareados no Bluetooth, Steam/Heroic/GeForce NOW (Flatpak), jogos de PC, Wine, caches e logs.
# Na de 4 GB também: os emuladores grandes de /opt e o Chromium (Xbox Cloud Gaming).
# Tudo que é emulador ou app volta pela SkyStore (Emuladores e apps → Instalar), com internet.
#
# No primeiro boot da demo, o sistema cresce sozinho até ocupar o pendrive inteiro.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Rode com sudo: sudo skystation-demo ${*:-8}"; exit 1; }

USER_NAME="sky"
PERFIL="8"; SAIDA=""; XZ=0
while [ $# -gt 0 ]; do
    case "$1" in
        4|4gb|4GB) PERFIL=4 ;;
        8|8gb|8GB) PERFIL=8 ;;
        --saida) SAIDA="${2:?falta o arquivo depois de --saida}"; shift ;;
        --xz) XZ=1 ;;
        -h|--help) sed -n 2,26p "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Não conheço: $1 (use 4, 8, --saida <arquivo>, --xz)"; exit 1 ;;
    esac
    shift
done

# Capacidade real com folga: um pendrive "de 4 GB" tem de 3,7 a 4,0 bilhões de bytes; "de 8 GB", 7,5 a 8,0.
if [ "$PERFIL" = 4 ]; then LIMITE=3700000000; else LIMITE=7400000000; fi
MIB=$((1024 * 1024))
FOLGA_RAIZ=$((320 * MIB))      # espaço livre que a demo já leva (o resto vem quando ela cresce no 1º boot)

passo() { echo; echo "==> $*"; }
aviso() { echo "    AVISO: $*"; }
mib_acima() { echo $(( ($1 + MIB - 1) / MIB * MIB )); }   # arredonda bytes para cima, em MiB inteiros

# ------------------------------------------------------------------ 1. ferramentas
passo "[1/8] Ferramentas (gptfdisk, dosfstools, rsync, growpart, xz)"
faltam=()
for par in sgdisk:gptfdisk mkfs.fat:dosfstools rsync:rsync growpart:cloud-guest-utils xz:xz; do
    command -v "${par%%:*}" >/dev/null || faltam+=("${par##*:}")
done
if [ ${#faltam[@]} -gt 0 ]; then
    echo "    instalando: ${faltam[*]}"
    pacman -S --needed --noconfirm "${faltam[@]}" || { echo "Sem internet? Preciso de: ${faltam[*]}"; exit 1; }
fi

# ------------------------------------------------------------------ 2. disco de origem
passo "[2/8] Lendo o disco do sistema"
ORIG="${SKY_DEMO_ORIGEM:-/}"     # os testes apontam para um disco de mentira montado noutra pasta
ORIG="${ORIG%/}"
RAIZ_DEV="$(findmnt -n -o SOURCE --target "${ORIG:-/}")"
DISCO="/dev/$(lsblk -no PKNAME "$RAIZ_DEV" | head -1)"
[ -b "$DISCO" ] || { echo "Não achei o disco do sistema ($RAIZ_DEV)."; exit 1; }
[ "$(lsblk -dno PTTYPE "$DISCO")" = "gpt" ] || { echo "O disco $DISCO não é GPT; a demo só sabe copiar GPT (UEFI)."; exit 1; }
DISCO_GUID="$(lsblk -dno PTUUID "$DISCO")"
CASA="$(getent passwd "$USER_NAME" | cut -d: -f6 || true)"; CASA="${CASA:-/home/$USER_NAME}"

# Cada partição: número, dispositivo, tipo do sistema de arquivos, UUID, rótulo, tipo/UUID/nome GPT e onde está montada.
declare -a P_NUM P_DEV P_FS P_UUID P_LABEL P_TYPE P_PUUID P_PNAME P_MP
FORA_UUIDS=()            # partições que não vão (swap): a linha delas sai do fstab da demo
while read -r dev; do
    n="$(lsblk -no PARTN "$dev" 2>/dev/null | head -1)"
    [ -n "$n" ] || n="$(cat "/sys/class/block/$(basename "$dev")/partition")"
    fs="$(lsblk -no FSTYPE "$dev")"
    mp="$(findmnt -n -o TARGET --source "$dev" | sort | head -1)"     # "/" vem antes de outros pontos
    if [ -n "$ORIG" ] && [ -n "$mp" ]; then mp="${mp#"$ORIG"}"; mp="${mp:-/}"; fi
    case "$fs" in
        swap) FORA_UUIDS+=("$(lsblk -no UUID "$dev")"); echo "    partição $n ($dev): swap, fica de fora"; continue ;;
        vfat|ext4) ;;
        *) echo "Partição $n ($dev) é '$fs': a demo só sabe copiar vfat e ext4."; exit 1 ;;
    esac
    [ -n "$mp" ] || { echo "Partição $n ($dev, $fs) não está montada; monte (ou me mostre: lsblk -f) e rode de novo."; exit 1; }
    P_NUM+=("$n"); P_DEV+=("$dev"); P_FS+=("$fs"); P_MP+=("$mp")
    P_UUID+=("$(lsblk -no UUID "$dev")"); P_LABEL+=("$(lsblk -no LABEL "$dev")")
    P_TYPE+=("$(lsblk -no PARTTYPE "$dev")"); P_PUUID+=("$(lsblk -no PARTUUID "$dev")")
    P_PNAME+=("$(lsblk -no PARTLABEL "$dev")")
    echo "    partição $n ($dev): $fs em $mp, $(df -h --output=used "$ORIG$mp" | tail -1 | tr -d ' ') usados"
done < <(lsblk -lnpo NAME,TYPE "$DISCO" | awk '$2=="part"{print $1}')
QTD=${#P_NUM[@]}
printf '%s\n' "${P_MP[@]}" | grep -qx '/' || { echo "Não achei a partição do sistema (/)."; exit 1; }

# ------------------------------------------------------------------ 3. onde gravar
passo "[3/8] Onde gravar a imagem"
if [ -z "$SAIDA" ]; then
    if mountpoint -q /mnt/skyroms && touch /mnt/skyroms/.skystation-demo-teste 2>/dev/null; then
        rm -f /mnt/skyroms/.skystation-demo-teste
        SAIDA="/mnt/skyroms/demo/skystation-demo-${PERFIL}gb.img"
    else
        SAIDA="/var/tmp/skystation-demo/skystation-demo-${PERFIL}gb.img"
        aviso "SKYROMS não está montado com escrita (Windows hibernado?): vou gravar em $SAIDA"
    fi
fi
SAIDA_DIR="$(dirname "$SAIDA")"; install -d "$SAIDA_DIR"
# Arquivos de trabalho: no próprio pendrive do sistema se houver espaço (ext4, mais rápido), senão junto da saída.
USADO_TOTAL=0; for i in $(seq 0 $((QTD - 1))); do USADO_TOTAL=$((USADO_TOTAL + $(df -B1 --output=used "$ORIG${P_MP[$i]}" | tail -1))); done
if [ "$(df -B1 --output=avail /var/tmp | tail -1)" -gt $((USADO_TOTAL + 2 * 1024 * MIB)) ]; then
    TRAB="/var/tmp/skystation-demo-trabalho"
else
    TRAB="$SAIDA_DIR/.trabalho"
fi
precisa=$LIMITE; [ "$TRAB" = "$SAIDA_DIR/.trabalho" ] && precisa=$((USADO_TOTAL + LIMITE))
[ "$(df -B1 --output=avail "$SAIDA_DIR" | tail -1)" -gt "$precisa" ] || { echo "Pouco espaço em $SAIDA_DIR (preciso de uns $((precisa / 1000000000 + 1)) GB livres)."; exit 1; }
echo "    imagem: $SAIDA"
echo "    trabalho: $TRAB (até ~$((precisa / 1000000000 + 1)) GB no total, apagado no fim)"

MONT="/run/skystation-demo"
LOOPS=()
limpar() {
    set +e
    for d in proc sys dev; do umount -l "$MONT/raiz/$d" 2>/dev/null; done
    umount -R "$MONT/raiz" 2>/dev/null
    for l in "${LOOPS[@]}"; do losetup -d "$l" 2>/dev/null; done
    # Só apaga se não sobrou NADA montado ali (o /dev do sistema chega a ser montado dentro da cópia).
    if ! findmnt -rn -o TARGET | grep -q "^$MONT"; then
        rm -rf "$MONT"
        [ "${MANTER_TRAB:-0}" = 1 ] || rm -rf "$TRAB"
    else
        echo "AVISO: ainda há algo montado em $MONT; não apaguei nada (reinicie o console para limpar)."
    fi
}
trap limpar EXIT
MANTER_TRAB=1 limpar; set -e
rm -rf "$TRAB"; install -d "$TRAB" "$MONT/raiz"

# ------------------------------------------------------------------ 4. sistemas de arquivos vazios, com os mesmos UUIDs
# Mesmos UUIDs (e PARTUUIDs, mais abaixo) da origem: o GRUB, a linha do kernel e o fstab da demo
# continuam achando tudo sem precisar recriar o boot.
passo "[4/8] Criando os sistemas de arquivos da demo (mesmos UUIDs do original)"
declare -a P_IMG P_LOOP
for i in $(seq 0 $((QTD - 1))); do
    img="$TRAB/parte${P_NUM[$i]}.fs"; P_IMG+=("$img")
    usado="$(df -B1 --output=used "$ORIG${P_MP[$i]}" | tail -1)"
    total="$(lsblk -bdno SIZE "${P_DEV[$i]}")"
    if [ "${P_FS[$i]}" = vfat ]; then
        # FAT não encolhe depois: já nasce no tamanho final (o usado + folga, mínimo 300 MiB, máximo o original).
        t=$(( usado * 12 / 10 + 64 * MIB )); [ "$t" -lt $((300 * MIB)) ] && t=$((300 * MIB))
        [ "$t" -gt "$total" ] && t="$total"
        t="$(mib_acima "$t")"
        truncate -s "$t" "$img"
        mkfs.fat -F 32 -i "${P_UUID[$i]//-/}" ${P_LABEL[$i]:+-n "${P_LABEL[$i]}"} "$img" >/dev/null
    else
        # ext4: nasce do tamanho do que está em uso (teto) e encolhe no fim (resize2fs -M).
        t=$(( usado + 1024 * MIB )); [ "$t" -gt "$total" ] && t="$total"
        t="$(mib_acima "$t")"
        truncate -s "$t" "$img"
        jornal=(); [ "$t" -gt $((1024 * MIB)) ] && jornal=(-J size=64)    # jornal pequeno: sobra mais espaço
        mkfs.ext4 -q -F -U "${P_UUID[$i]}" ${P_LABEL[$i]:+-L "${P_LABEL[$i]}"} -m 1 "${jornal[@]}" "$img"
    fi
    l="$(losetup -f --show "$img")"; LOOPS+=("$l"); P_LOOP+=("$l")
    echo "    partição ${P_NUM[$i]}: ${P_FS[$i]} $((t / MIB)) MiB (trabalho)"
done

# Monta na ordem do caminho ( / antes de /boot, /boot antes de /boot/efi ).
for i in $(for j in $(seq 0 $((QTD - 1))); do echo "${#P_MP[$j]} $j"; done | sort -n | awk '{print $2}'); do
    alvo="$MONT/raiz${P_MP[$i]%/}"; install -d "$alvo"
    mount "${P_LOOP[$i]}" "$alvo"
done

# ------------------------------------------------------------------ 5. copiar, já sem o que é pessoal ou pesado
passo "[5/8] Copiando o sistema (alguns minutos; pendrive USB 2.0 demora mais)"
FORA="$TRAB/fora.txt"
{
    # sistema: caches, logs, temporários, identidade da máquina e senhas
    cat <<EOF
/var/cache/pacman/pkg/*
/var/cache/*
/var/log/*
/var/tmp/*
/tmp/*
/lost+found
/swapfile
/swap/*
/var/lib/flatpak/*
/var/lib/bluetooth/*
/var/lib/NetworkManager/*
/etc/NetworkManager/system-connections/*
/etc/ssh/ssh_host_*
/etc/machine-id
/var/lib/systemd/random-seed
/var/lib/systemd/coredump/*
/var/lib/skystation/pedidos/*
/var/lib/skystation/atualizar/*
/var/lib/skystation/pc-pontos.tsv
/root/.cache
/root/.*_history
/root/.ssh
$SAIDA_DIR
$TRAB
EOF
    # casa do jogador: jogos, BIOS, saves, perfis, contas e dados dos emuladores
    for p in skystation/roms/* skystation/bios/* skystation/saves/* skystation/states/* skystation/wine/* \
             skystation/benchmarks/* skystation/capturas/* skystation/backups/* skystation/perfis/* \
             skystation/emuladores/* skystation/loja/* skystation/games/pc-* skystation/notificacoes.json \
             .cache/* .var/* .local/share/* .local/state/* .wine* .steam .steampath .steampid .pki Games \
             Downloads/* Documents/* Desktop/* Pictures/* Videos/* Music/* \
             .config/rpcs3 .config/heroic .config/legendary .config/chromium .config/google-chrome \
             .config/gh .config/git .ssh .gnupg .gitconfig .git-credentials .*_history .lesshst .viminfo \
             .config/skystation/rede.json .config/skystation/seguranca-liberados.json \
             .config/skystation/resolucao .config/skystation/video .config/skystation/compositor.falhou \
             .config/skystation/perfil .config/skystation/touchpad.off .config/skystation/ps3-iso-pasta; do
        echo "$CASA/$p"
    done
    if [ "$PERFIL" = 4 ]; then
        # emuladores grandes (os mesmos da SkyStore: skystation-emuladores instalar <id> traz de volta)
        for p in rpcs3 pcsx2 cemu vita3k shadps4 xemu xenia xenia-edge moonlight switch; do echo "/opt/$p"; done
    fi
} >"$FORA"

for i in $(seq 0 $((QTD - 1))); do
    mp="${P_MP[$i]%/}"; dest="$MONT/raiz$mp"
    lista="$TRAB/fora-$i.txt"; : >"$lista"
    # Cada cópia é de uma partição só (-x): os caminhos da lista viram relativos a ela.
    while read -r p; do
        if [ -z "$mp" ]; then echo "$p"
        else case "$p" in "$mp"/*) echo "${p#"$mp"}" ;; esac; fi
    done <"$FORA" >"$lista"
    if [ "${P_FS[$i]}" = vfat ]; then
        rsync -rtx --modify-window=1 --exclude-from="$lista" "$ORIG$mp/" "$dest/"
    else
        rsync -aHAXx --numeric-ids --info=progress2 --exclude-from="$lista" "$ORIG$mp/" "$dest/"
    fi
done

# ------------------------------------------------------------------ 6. enxugar e preparar a cópia
passo "[6/8] Enxugando a cópia e preparando o primeiro boot"
R="$MONT/raiz"

# Pacotes que a demo não usa (cada um sai só se nada mais depender dele; -s leva junto as dependências
# que ficaram sobrando, como as lib32 do Wine). O pacman roda DENTRO da cópia (--sysroot).
REMOVER=(wine wine-staging wine-mono wine-gecko winetricks lutris steam)
[ "$PERFIL" = 4 ] && REMOVER+=(chromium)
command -v pacman >/dev/null && [ -d "$R/var/lib/pacman" ] || REMOVER=()
install -d "$R/proc" "$R/sys" "$R/dev"
mount -t proc proc "$R/proc"; mount -t sysfs sys "$R/sys"; mount --bind /dev "$R/dev"
for pkg in "${REMOVER[@]}"; do
    pacman --dbpath "$R/var/lib/pacman" -Qq "$pkg" >/dev/null 2>&1 || continue
    if pacman --sysroot "$R" -Rns --noconfirm "$pkg" >"$TRAB/pacman-$pkg.log" 2>&1; then
        echo "    removido da demo: $pkg"
    else
        aviso "não deu para tirar $pkg (outro pacote precisa dele); fica"
    fi
done
umount "$R/proc" "$R/sys" "$R/dev"

# Manuais, documentação e traduções que não são português/inglês (o pacman repõe se reinstalar).
rm -rf "$R"/usr/share/{doc,man,info,gtk-doc,help}/* 2>/dev/null || true
if [ -d "$R/usr/share/locale" ]; then
    find "$R/usr/share/locale" -mindepth 1 -maxdepth 1 -type d \
        ! -name 'pt' ! -name 'pt_BR' ! -name 'en' ! -name 'en_US' ! -name 'en_GB' -exec rm -rf {} +
fi

# Identidade própria (não é o console do Sky): machine-id novo; as chaves do SSH nascem no 1º boot.
if command -v systemd-machine-id-setup >/dev/null; then systemd-machine-id-setup --root="$R" >/dev/null 2>&1
else od -An -N16 -tx1 /dev/urandom | tr -d ' \n' >"$R/etc/machine-id"; echo >>"$R/etc/machine-id"; fi

# fstab: tira o que não existe na demo (swap, HD do PC, outro pendrive). Ficam as partições copiadas.
if [ -f "$R/etc/fstab" ]; then
    cp "$R/etc/fstab" "$R/etc/fstab.original"
    awk -v manter="$(printf '%s ' "${P_UUID[@]}" "${P_PUUID[@]}" "${P_LABEL[@]}")" '
        BEGIN { n = split(manter, m, " "); for (k = 1; k <= n; k++) ok[m[k]] = 1 }
        /^[[:space:]]*(#|$)/ { print; next }
        {
            spec = $1; v = spec; sub(/^(UUID|PARTUUID|LABEL|PARTLABEL)=/, "", v)
            if (spec ~ /^(UUID|PARTUUID|LABEL|PARTLABEL)=/ || spec ~ /^\//) {
                if (!(v in ok)) { print "# demo (não existe neste pendrive): " $0; next }
            }
            print
        }' "$R/etc/fstab.original" >"$R/etc/fstab"
fi

# Pastas do jogador vazias e com o dono certo (a cópia deixou as pastas, sem o conteúdo).
UIDGID="$(stat -c %u:%g "$ORIG$CASA" 2>/dev/null || echo 1000:1000)"
for d in roms bios saves states capturas perfis benchmarks emuladores loja; do
    install -d "$R$CASA/skystation/$d"
done
for d in .cache .local/share .local/state .config/skystation; do install -d "$R$CASA/$d"; done
chown -R "$UIDGID" "$R$CASA/skystation" "$R$CASA/.cache" "$R$CASA/.local" "$R$CASA/.config/skystation"

# No 1º boot: ocupar o pendrive inteiro (skystation-expandir) e apagar o aviso. Roda uma vez só.
install -d "$R/var/lib/skystation" "$R/etc/systemd/system"
touch "$R/var/lib/skystation/expandir-no-boot"
cat >"$R/etc/systemd/system/skystation-demo-expandir.service" <<'UNIT'
[Unit]
Description=SkyStation demo: ocupar o pendrive inteiro no primeiro boot
ConditionPathExists=/var/lib/skystation/expandir-no-boot
After=local-fs.target

[Service]
Type=oneshot
ExecStart=/usr/local/bin/skystation-expandir
ExecStartPost=/usr/bin/rm -f /var/lib/skystation/expandir-no-boot

[Install]
WantedBy=multi-user.target
UNIT
install -d "$R/etc/systemd/system/multi-user.target.wants"
ln -sf /etc/systemd/system/skystation-demo-expandir.service \
    "$R/etc/systemd/system/multi-user.target.wants/skystation-demo-expandir.service"
[ -x "$R/usr/local/bin/skystation-expandir" ] || aviso "skystation-expandir não está na cópia: rode sudo skystation-atualizar antes"

VERSAO="$(grep -m1 -oE '^VERSION=.*' /etc/os-release 2>/dev/null | cut -d= -f2 | tr -d '"')"
cat >"$R/etc/skystation-demo" <<EOF
perfil=${PERFIL}gb
gerada=$(date '+%F %T')
versao=${VERSAO:-?}
EOF

# O que mais pesa na demo (para decidir o que mais cortar, se precisar).
du -xh --max-depth=3 "$R" 2>/dev/null | sed "s#$R##" | sort -rh | head -40 >"$SAIDA_DIR/demo-${PERFIL}gb-maiores.txt" || true

# ------------------------------------------------------------------ 7. encolher e montar a imagem final
passo "[7/8] Encolhendo e montando a imagem final"
sync
umount -R "$R"
declare -a P_TAM
for i in $(seq 0 $((QTD - 1))); do
    losetup -d "${P_LOOP[$i]}"
    img="${P_IMG[$i]}"
    if [ "${P_FS[$i]}" = ext4 ]; then
        e2fsck -fy "$img" >/dev/null 2>&1 || e2fsck -fy "$img" >/dev/null || true
        resize2fs -M "$img" >/dev/null 2>&1
        bs="$(dumpe2fs -h "$img" 2>/dev/null | awk -F: '/^Block size/{gsub(/ /,"",$2); print $2}')"
        nb="$(dumpe2fs -h "$img" 2>/dev/null | awk -F: '/^Block count/{gsub(/ /,"",$2); print $2}')"
        t="$(mib_acima $(( bs * nb + FOLGA_RAIZ )))"
        resize2fs "$img" "$((t / 1024))K" >/dev/null 2>&1
        truncate -s "$t" "$img"
    fi
    P_TAM+=("$(stat -c %s "$img")")
    echo "    partição ${P_NUM[$i]}: $(( P_TAM[i] / MIB )) MiB"
done
LOOPS=()

# Disco: 1 MiB de cabeçalho GPT, as partições em sequência e 1 MiB no fim (cópia do GPT).
TOTAL=$MIB; for t in "${P_TAM[@]}"; do TOTAL=$((TOTAL + t)); done; TOTAL=$((TOTAL + MIB))
echo "    imagem final: $((TOTAL / MIB)) MiB ($(awk -v b="$TOTAL" 'BEGIN{printf "%.2f", b/1e9}') GB)"
if [ "$TOTAL" -gt "$LIMITE" ]; then
    echo
    echo "NÃO CABE num pendrive de ${PERFIL} GB: a imagem tem $(awk -v b="$TOTAL" 'BEGIN{printf "%.2f", b/1e9}') GB e o limite seguro é $(awk -v b="$LIMITE" 'BEGIN{printf "%.2f", b/1e9}') GB."
    [ "$PERFIL" = 4 ] && echo "Tente a de 8 GB:  sudo skystation-demo 8"
    echo "O que mais pesa na cópia está em: $SAIDA_DIR/demo-${PERFIL}gb-maiores.txt"
    exit 1
fi

rm -f "$SAIDA" "$SAIDA.xz"
truncate -s "$TOTAL" "$SAIDA"
sgdisk -o "$SAIDA" >/dev/null
sgdisk -U "$DISCO_GUID" "$SAIDA" >/dev/null
ini=$((MIB / 512))
for i in $(seq 0 $((QTD - 1))); do
    fim=$(( ini + P_TAM[i] / 512 - 1 ))
    sgdisk -n "${P_NUM[$i]}:$ini:$fim" -t "${P_NUM[$i]}:${P_TYPE[$i]}" -u "${P_NUM[$i]}:${P_PUUID[$i]}" \
        ${P_PNAME[$i]:+-c "${P_NUM[$i]}:${P_PNAME[$i]}"} "$SAIDA" >/dev/null
    dd if="${P_IMG[$i]}" of="$SAIDA" bs=4M seek=$((ini * 512)) oflag=seek_bytes conv=notrunc,sparse status=none
    ini=$((fim + 1))
done
sgdisk -v "$SAIDA" | grep -q "No problems found" || aviso "o sgdisk achou algo estranho na tabela (sgdisk -v $SAIDA)"
sync

# ------------------------------------------------------------------ 8. relatório
passo "[8/8] Pronto"
if [ "$XZ" = 1 ]; then
    echo "    compactando (xz, uns minutos)…"
    xz -T0 -3 -k -f "$SAIDA"
fi
rm -rf "$TRAB"
LEIAME="$SAIDA_DIR/LEIA-ME-demo-${PERFIL}gb.txt"
{
    echo "SkyStation DEMO (pendrive de ${PERFIL} GB) — gerada em $(date '+%d/%m/%Y %H:%M')"
    echo
    echo "Gravar: Rufus → SELECIONAR → $(basename "$SAIDA")$([ "$XZ" = 1 ] && echo " (ou o .xz)") → modo DD → INICIAR."
    echo "Boot: Secure Boot desligado, menu de boot do PC (F12 Lenovo/Dell/Acer, F9 HP, Esc/F8 Asus, F11 MSI)."
    echo "No primeiro boot a demo cresce sozinha até ocupar o pendrive inteiro."
    echo
    echo "Vem junto: launcher, temas, SkyNetwork, SkyStore, Central web, Dead Zone, Sky Dodge, Sky Snake,"
    echo "RetroArch com os núcleos (PS1, SNES, NES, N64, GBA, DS, Mega Drive…)$([ "$PERFIL" = 8 ] && echo ", PS2, PS3, Xbox 360, Wii U, Vita, PS4 e Xbox")."
    echo
    echo "Fica de fora: jogos, BIOS e firmwares, saves, capturas, perfis e troféus, contas (SkyNetwork, RPCN),"
    echo "senhas de Wi-Fi, Bluetooth pareado, Steam/Heroic/GeForce NOW, jogos de PC, Wine, caches e logs."
    [ "$PERFIL" = 4 ] && echo "Na de 4 GB também: PS2, PS3, Xbox 360, Wii U, Vita, PS4, Xbox, Moonlight e o Chromium."
    echo "Emuladores e apps voltam pela SkyStore (com internet)."
    echo
    echo "Jogos: um pendrive em exFAT com o rótulo SKYROMS, ou uma pasta SKYROMS na raiz do HD do PC (D:\\SKYROMS)."
} | tee "$LEIAME"
echo
ls -lh "$SAIDA"* 2>/dev/null
