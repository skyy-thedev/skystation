# SkyStation

Videogame próprio sobre um Linux enxuto (Arch). Projeto hobby.

## Estrutura

```
skystation/
├── setup/            scripts que preparam o sistema
│   ├── fase2.sh      login automático + cage
│   ├── fase3.sh      Godot + launcher + jogos de exemplo
│   ├── fase4.sh      desempenho, estabilidade, emuladores, boot universal
│   ├── fase5.sh      menu Home por cima do jogo, boot silencioso, Configurações
│   ├── fase5-1.sh    boot 100% SkyStation (sem Arch) + navegador
│   ├── fase5-2.sh    codecs do navegador, Snake, PS1 com mais formatos
│   ├── fase5-3.sh    boot com logo SkyStation e sem texto (UKI)
│   ├── fase5-5.sh    visual novo (barra cruzada + boot animado), Bluetooth sem atraso, espaço
│   ├── fase5-6.sh    portátil (bateria, energia, brilho), avisos com som, capturas, capas, tempo de jogo
│   ├── energia.sh    perfil da CPU na tomada/bateria + acordar pelo controle (skystation-energia)
│   ├── fase5-7.sh    som de ligar, modo de espera, receber jogos pelo Wi-Fi, mover jogos
│   ├── som-ligar.sh  som de ligar no começo do boot (serviço skystation-som-ligar)
│   ├── fase5-8.sh    jogar direto do disco (acesso ao leitor: udev + módulo sg)
│   ├── fase6-0.sh    desempenho por jogo (PS2), Modo TV, Central web, copiar disco (cdrdao, chdman)
│   ├── fase7-0.sh    Central web em segundo plano, som de ligar na TV, PS3 (RPCS3), boot em outro PC
│   ├── fase7-1.sh    GameCube, Wii, DS, 3DS, GB/GBA, NES, Mega Drive (RetroArch) e Xbox 360 (Xenia)
│   ├── xenia-edge.sh Xenia Edge ao lado do Canary (jogos de Xbox 360 que vão melhor nele)
│   ├── skyroms-hd.sh jogos direto do HD/SSD do PC: pasta SKYROMS → /mnt/skyroms (skystation-skyroms-hd)
│   ├── fase13.sh     PS4 (shadPS4), Switch 1 (teste), Wii U (Cemu), PS Vita (Vita3K), Xbox (xemu), Dreamcast e Saturn
│   ├── (13.1)        jogos .zip/.7z/.rar no SKYROMS são extraídos pelo console/bin/sky-instalar (tela "Instalando")
│   ├── nuvem.sh      app do GeForce NOW (Flatpak da NVIDIA) em segundo plano (skystation-nuvem); o Xbox Cloud Gaming usa o Chromium
│   ├── atualizar-menu.sh  "Atualizar o SkyStation" do menu, sem sudo (serviço + .path do systemd)
│   ├── marca.sh      identidade do sistema (comando skystation-marca, reaplicado pelo pacman)
│   ├── diag.sh       diagnóstico do boot (comando skystation-diag)
│   ├── expandir.sh   ocupa a mídia inteira após clonar (comando skystation-expandir)
│   ├── tamanho.sh / enxugar.sh   medir e enxugar o sistema antes de gerar imagem p/ pendrive pequeno
│   ├── demo.sh       versão DEMO p/ pendrive de 4 ou 8 GB, gerada do sistema rodando (skystation-demo)
│   ├── diag-controle.sh          diagnóstico de controles/USB/Bluetooth (skystation-diag-controle)
│   ├── atualizar.sh  "deploy": copia console/ para /opt/skystation
│   └── skystation-atualizar.sh   comando skystation-atualizar (VM: pasta compartilhada; notebook: GitHub)
├── hardware/case/    case impressa em 3D (OpenSCAD paramétrico, STLs, renders) — protótipo v0.1
├── system/           configurações que vão para /etc e para a home (+ tema de boot Plymouth)
├── docs/             guias (clonar para cartão/pendrive)
├── server/           SkyNetwork: servidor dos saves na nuvem e da rede de amigos (Next.js + Prisma)
└── console/          tudo que roda no console (vira /opt/skystation)
    ├── session.sh    abre o cage com o launcher e o vigia do botão Home
    ├── sounds/       sons de aviso e música ambiente (originais, gerados por tools/gerar-sons.py)
    ├── bin/          sky-run (executor), sky-home.py + sky-overlay.py (botão Home),
    │                 sky-notify (avisos com som), sky-capas (capas automáticas),
    │                 sky-receber (página para enviar jogos pelo Wi-Fi), sky-jogos (mover/apagar),
    │                 sky-disco (identifica o disco no leitor, nome e capa),
    │                 sky-shell, sky-emu (emuladores), sky-wine (PC), sky-config (Configurações),
    │                 sky-perfil (leve/potente), sky-pcsx2-ini
    ├── emu/          configuração otimizada do RetroArch e cores
    │   └── autoconfig/udev/  perfis de controle do RetroArch (libretro, MIT)
    ├── launcher/     launcher em Godot 4: main.gd = interface em barra cruzada (categorias na
    │                 horizontal, itens na vertical, fundo de ondas em shader, sons sintetizados),
    │                 settings.gd = Configurações (Wi-Fi, Bluetooth, Som, Sistema)
    ├── games/        um jogo por pasta, cada um com game.json
    │   ├── sky-dodge/        jogo autoral: nave entre meteoros, setores, 3 modos (Python + pygame)
    │   ├── sky-snake/        jogo autoral: a cobra, com Jornada de 8 fases e Duelo (Python + pygame)
    │   ├── teste-controles/  ferramenta de teste de controles
    │   └── navegador/        navegador próprio (GTK 4 + WebKitGTK), para testes
    └── placeholder/  tela da Fase 2 (plano B se o Godot faltar)
```

## Formato de um jogo (game.json)

```json
{
  "title": "Sky Dodge",
  "type": "autoral",            // autoral | retro | windows | linux | ferramenta
  "exec": "python3 main.py",    // comando, rodado dentro da pasta do jogo
  "cover": "cover.png",         // capa 3:4 (opcional; sem capa aparecem as iniciais)
  "color": "#4fd1ff",           // cor de destaque
  "order": 10,                  // posição na fileira (menor vem antes)
  "description": "Texto que aparece embaixo da capa."
}
```

Jogos ficam em `/opt/skystation/games` (vêm do projeto) ou em `~/skystation/games` (seus).

## ROMs, BIOS e saves (Fase 4)

```
~/skystation/
├── roms/ps1/      .cue+.bin/.chd/.pbp/.m3u/.iso/.img   (aparecem sozinhos no launcher)
├── roms/ps2/      .iso/.chd/.cso
│   └── covers/    capa opcional: mesmo nome do jogo + .png
├── bios/ps1/      opcional (o PCSX-ReARMed tem BIOS interna)
├── bios/ps2/      obrigatória para PS2: extraia do SEU console
├── saves/         memory cards e saves: faça backup desta pasta
├── states/        save states
├── wine/          um "Windows" isolado por jogo de PC
└── benchmarks/    logs do MangoHud (CSV)
```

Na VM também valem as pastas `roms/ps1` e `roms/ps2` dentro da pasta compartilhada.

**Jogo de PC antigo:** pasta em `~/skystation/games/<nome>/` com os arquivos do jogo e um
`game.json` com `"type": "windows"` e `"exec": "sky-wine Jogo.exe"`.

## Correções da 13.58 (PS3, jogos de PC e menu Home)

- **PS3:** a lista acha a pasta `SKYROMS/PS3` (ou "PlayStation 3") e jogo em pasta dentro de pasta.
  Se o RPCS3 recusar um `.iso`, a 1ª vez ele volta para a versão que abria; se ainda recusar, o `.iso`
  vira pasta pela tela Instalando (precisa de espaço livre do tamanho do `.iso`) e passa a abrir em
  qualquer versão.
- **Jogos de PC (Heroic):** as pastas `/mnt/pc/steamN` e `epicN` têm nome fixo de um boot para outro
  (`/var/lib/skystation/pc-pontos.tsv`). Antes de cada jogo, o caminho que mudou e o Proton que sumiu
  são consertados na config do Heroic. `sky-pc diag` mostra se cada pasta e o Proton existem.
- **Menu Home:** segue o tema escolhido (janela no design de Névoa, Cinema, Mosaico, Neon, Terminal
  ou Holo; o Clássico continua com a barra cruzada).

## Versão DEMO para pendrive de 4 ou 8 GB (13.57)

Para um amigo testar o SkyStation no PC dele com um pendrive pequeno. Gerada a partir do SkyStation
que está rodando (o original não muda nada). No console (Ctrl+Alt+F2, usuário `sky`):

```
sudo skystation-demo 8        # pendrive de 8 GB (com PS2, PS3, Xbox 360, Wii U, Vita, PS4 e Xbox)
sudo skystation-demo 4        # pendrive de 4 GB (sem esses emuladores grandes e sem o Chromium)
sudo skystation-demo 8 --xz   # também gera o .img.xz, menor para mandar pela internet
```

A imagem vai para `SKYROMS/demo/skystation-demo-<N>gb.img` (no Windows: `D:\SkyStation\SKYROMS\demo`),
com um `LEIA-ME` e a lista do que mais pesa. Grave com o Rufus (modo DD). No primeiro boot a demo cresce
sozinha até ocupar o pendrive inteiro. Se não couber, o comando avisa e não gera a imagem.

- **Vai junto:** o sistema inteiro (launcher, temas, SkyNetwork, SkyStore, Central web), os jogos
  originais (Dead Zone, Sky Dodge, Sky Snake) e o RetroArch com todos os núcleos. Não precisa do HD SKYROMS.
- **Fica de fora (sempre):** jogos, BIOS e firmwares, saves, capturas, perfis e troféus, a conta da
  SkyNetwork e a do RPCN, senhas de Wi-Fi, Bluetooth pareado, Steam/Heroic/GeForce NOW (Flatpak), jogos
  de PC, Wine, caches, logs, manuais e traduções que não são português/inglês.
- **Volta pela SkyStore** (com internet): qualquer emulador ou app que ficou de fora.
- **Jogos na demo:** um pendrive exFAT com o rótulo SKYROMS, ou uma pasta `SKYROMS` na raiz do HD do PC.
- Mesmos UUIDs do pendrive original (o boot funciona sem recriar nada): não ligue os dois pendrives no
  mesmo PC ao mesmo tempo.

## Pendrive de jogos (SKYROMS)

Para guardar jogos fora do sistema (útil na mídia de 8 GB): formate um pendrive em **exFAT** com o
rótulo **SKYROMS** e crie as pastas `ps1/` e `ps2/` (capas opcionais em `ps1/covers/Nome do Jogo.png`).
Ao conectar, ele monta sozinho em `/mnt/skyroms` e os jogos aparecem no console; ao tirar, somem.
Dica: `.chd` ocupa bem menos que `.bin/.cue` (converta com o `chdman` no PC).

## Servidor: SkyCloud e SkyNetwork (Fases 9.4 e 10)

A pasta `server/` é o servidor que os consoles acessam pela internet: saves na nuvem por perfil e
por jogo (com 5 versões guardadas e aviso de conflito), amigos por código de 6 letras, quem está
jogando o quê, mensagens, convites e troféus. Como colocar no ar e a lista de rotas:
`server/README.md`.

No console:
- **Entrar:** Configurações → SkyNetwork → digitar o código de convite. Aparece o seu código de
  amigo (6 letras); passe para os amigos.
- **Amigos:** categoria nova no menu principal e no menu Home dentro do jogo: quem está online, o que
  está jogando, pedidos e mensagens novas. A em um amigo abre mensagens rápidas, teclado e opções.
- **Saves na nuvem** (`sky-cloud`): ao abrir um jogo baixa o save se a nuvem tiver um mais novo; ao
  fechar envia se mudou. PS1 e cartuchos: o save do jogo; PS2: os cartões de memória do perfil;
  PS3: as pastas do código do jogo. Xbox 360 ainda não. Conflito (os dois consoles jogaram sem
  sincronizar) nunca é resolvido sozinho: aparece em SkyNetwork para escolher. O save trocado
  fica guardado em `perfis/<perfil>/nuvem-antes/`.
- **Mesmo perfil em dois consoles:** SkyNetwork → "Usar este perfil em outro console" gera um código
  de 8 letras (15 min, uso único); no outro console, "Já tenho perfil em outro console".
- **Em segundo plano** (`sky-net`): sincroniza a cada 30 s e na hora em que um jogo abre/fecha; avisa
  amigo online, amigo começou a jogar, mensagem, convite, pedido de amizade e troféu de amigo.
- Teste do lado do console contra um servidor de verdade: `console/tests/teste-rede.py`.
- **Dentro do jogo** (menu Home → Amigos): A num amigo abre a conversa em balões, com mensagens
  rápidas, convite para o jogo aberto e **teclado na tela** (A tecla, B apaga, Y espaço, X maiúscula,
  Select símbolos e acentos, Start envia, Home cancela; um teclado de verdade também digita).
- **Avisos por cima do jogo** (Fase 9.3, experimental): Sistema → "Avisos por cima do jogo" troca o
  compositor cage pelo gamescope e reabre o menu. Os avisos aparecem num cartão no canto da tela sem
  pausar o jogo (`sky-toast`). Se o gamescope sair com erro, a sessão volta sozinha ao cage e o motivo
  fica em `~/.config/skystation/compositor.falhou` (log completo em `gamescope.log`). No gamescope o
  menu Home abre sem a foto do jogo congelado ao fundo, e o Modo TV não troca de tela sozinho.
- **Conta pessoal** (Fase 10.5): SkyNetwork → "Criar conta" transforma o perfil numa conta com ID e
  senha. Ela entra no site (`skyntwk.vercel.app`), em qualquer outro console ("Já tenho conta") e
  sobrevive à perda do pendrive. "Trocar a senha da conta" é o esqueci-a-senha. O ícone do perfil
  (16 desenhos próprios do SkyStation) troca no console ou no site e aparece para os amigos.
- Saves do **Xbox 360** também vão para a nuvem: o Xenia passa a guardar os saves na pasta do perfil
  (`saves/x360`; na primeira vez copia os que já existiam). Só saves e o perfil do Xbox; DLC e
  atualizações de jogo ficam no console.

## Jogar junto online (Fase 11.4)

PS1, SNES, N64, NES, Mega Drive e Game Boy: o netplay do RetroArch com convite pela SkyNetwork.
- **Quem convida:** com o jogo aberto, menu Home → Amigos → o amigo → **Jogar … junto, online**. O jogo
  volta, a sala abre pela retransmissão de São Paulo (sem abrir porta no roteador) e o convite vai sozinho.
- **Quem recebe:** aparece o aviso e, na categoria **SkyNetwork**, o item **Jogar junto: <jogo>**. A entra como
  jogador 2. Precisa ter o **mesmo arquivo** do jogo (copie do amigo pela Central web) e o SkyStation atualizado.
- A sala tem senha aleatória e só aparece no lobby do RetroArch para quem tem o convite entrar.
- `sky-netplay hospedar|entrar|sala` faz o trabalho; o `sky-emu` deixa todo jogo de RetroArch pronto para virar sala.
- PS1 e N64 podem perder a sincronia em alguns jogos (limitação dos núcleos); SNES, NES e Mega Drive são os mais estáveis.

## DEADZONE — primeiro jogo oficial (versão 0.8 demo; antes "Zona Morta")

RPG de sobrevivência zumbi em **2.5D** (Godot, `console/games/deadzone`) com cara de **história em quadrinhos**.
A arte (retratos, peças do mapa, ícones, chão, telas e páginas de HQ) foi gerada por IA a partir da direção de
arte do projeto e recortada por `tools/deadzone_fatiar.py` (fundo magenta → transparência, xadrez falso dos
carros, texturas emendáveis) para `console/games/deadzone/arte/`. O jogo lê os arquivos direto (`arte.gd`,
pasta com `.gdignore`); se uma imagem faltar, volta ao desenho antigo. Cutscenes são quadros de HQ em tela cheia
com zoom lento, legenda e balão (`historia.gd` marca a fala com página e quadro); diálogos mostram o retrato com
a expressão de cada fala. Os sons são
sintetizados. Fontes: Bangers e Comic Neue (OFL). A bíblia da história e o roteiro dos capítulos estão no projeto
(`claude/zona-morta.md`).
- **História:** 2032, um acidente no reator experimental de Angra dos Reis transforma quem respirou a nuvem em
  zumbi. Um ano depois, o mercenário **Corvo** é contratado para levar a "carga" — a **Iara** — do Bunker de Sumaré
  ao Bunker do Rio. Ela é imune; no Rio, um hospital quer estudá-la. **Capítulo 1 "A Carga"**: Comandante Rocha,
  equipamento do bunker, rádio com a Dra. Helena, a mordida que revela a imunidade, Nina (e o Saci), galão, carro
  e o pedágio do Tião (arma, gasolina, ameaça… ou vender a Iara). Também tem o modo **Sobrevivência**.
- **Iara:** no solo ela anda sozinha (segue, foge dos zumbis, entra no carro; ✕ perto dela = "espera aqui");
  se cair, levante-a a tempo. No **coop**, o jogador 2 é a Iara (mordida não transforma, radiação não pega).
- **Salvar:** dormir numa cama (à noite, casa com todas as portas barricadas; no bunker, a porta de aço trancada)
  salva o jogo e a cama vira o ponto de retorno. Morreu? ✕ volta para a última cama. No título: **Continuar**.
  A cidade é refeita pela mesma semente, então o que foi revirado continua revirado.
- **Sons** (sintetizados ao abrir o jogo, ~0,4 s): gemidos, rosnados e gritos dos zumbis (posicionais), tiros,
  golpes, passos, recarga, mordida, motor (tom muda com a velocidade), buzina, fogo, vento, chiado do rádio,
  contador geiger e coração com vida baixa. Sem música por enquanto.
- **Radiação:** zonas quentes com tambores vazando e zumbis irradiados (brilham verde, aguentam mais); o geiger
  acelera perto; acima de 50 a radiação tira vida; **pílulas de iodo** baixam.
- O resto da 0.2 continua: luz e sombra (lanterna, tocha, fogueira), escassez, crafting, barricadas, carros, coop.
- **0.4:** diálogos reescritos com as vozes novas (Corvo seco, Iara debochada que apelida os zumbis, Rocha
  culpado, Helena "meu bem", Nina na gíria, Tião radialista do "freguês"); Kombis, postes, orelhões, mato seco e um
  caminhão tombado espalhados pela cidade (sorteio próprio, os saves antigos continuam com o mesmo mapa).
- **0.5:** **trilha** em três camadas (`musica.gd`): o tema "Estrada Morta" (Am, 70 bpm) no título, nos
  quadrinhos e no fim do capítulo; um zumbido de tensão explorando; e um pulso de cordas que cresce com o número
  de zumbis atrás de você. Sem gravação, é sintetizada (violão por Karplus-Strong) numa thread na primeira vez e
  guardada em `user://`; com `arte/musica/tema.ogg` (ou `tensao`/`perigo`, `.ogg` ou `.wav`) toca o arquivo.
  **Onomatopeias** de gibi no mundo (BLAM!, BUUM!, POW!, NHAC!, SPLAT!…) junto do som, com tremor de tela nos
  tiros fortes. **Personagens e zumbis prontos para a arte:** `arte.gd/boneco()` desenha
  `arte/personagens/<nome>_<baixo|cima|esq|dir>.png` e `arte/zumbis/<tipo>_<frente|lado>.png` com pulinho,
  balanço e respiração; enquanto os arquivos não existem, fica o boneco antigo. Já estão lá Corvo, Iara, Rocha,
  Nina e Tião (frente, costas e lado; o lado que falta é o outro espelhado) e os 5 zumbis.
- **Chão sem padrão e luz:** `chao.gdshader` lê cada textura duas vezes (uma girada e em outra escala) e um ruído
  do mundo escolhe qual aparece, com manchas largas de claro/escuro e quente/frio por cima; manchas de óleo nas
  ruas e chão mais escuro colado no pé das paredes. Sol com sombras: paredes (casco convexo da base empurrada
  pelo sol, num `CanvasGroup` para as sombras não somarem), personagens, carros, árvores e postes; a sombra
  cresce no fim da tarde e some à noite. Ciclo de cor (amanhecer, dia, entardecer laranja, noite de lua azul),
  postes que ainda funcionam (alguns piscam), luz fria no bunker e vinheta nos cantos da tela.
- **0.6 — furtividade no estilo Metal Gear:** zumbi só vê dentro do cone da frente (colado, sente de costas);
  ver enche a desconfiança ("?" amarelo, ele vem conferir) e só cheia vira "!" (som de alerta, chama os vizinhos).
  Fases globais **ALERTA → EVASÃO → CAUTELA** com cronômetro. **R3 agacha** (metade da velocidade, sem barulho de
  passo, visto de mais perto). **R1 por trás** de quem não te viu = **abate silencioso**. Barulho de tiro e corrida
  atrai para o local ("?"), não direto para você.
- **HUD novo:** cartão de status com o retrato mudando de cara (dor, ferido, grito no alerta), vida em gomos,
  fôlego/fome/radiação; mini cartão da Iara; **radar** (paredes, zumbis com cone de visão, Iara, barulhos em anel,
  objetivo; embaralha em ALERTA); caixas de **ARMA** e **ITEM** como no Metal Gear (munição grande, anel de
  recarga). Itens pegos voam até a caixa de item.
- **Uso de item com animação:** enfaixar, comer, beber, iodo e pilhas levam um tempo (ícone com anel em cima da
  cabeça, você anda devagar); levar dano interrompe. **Mochila em cartas** (grade, entra deslizando, cartas
  aparecem uma a uma, detalhe com ícone grande; aba Criar mostra cada material com tenho/preciso; L1/R1 trocam aba).
- **0.7 — ruído, tensão e coop com história própria:**
  - **Ruído:** cada personagem faz barulho num raio (parado 0, agachado ~45 px, andando ~150, correndo ~380;
    a Iara pisa mais leve, o Rocha mais pesado). Zumbi dentro do raio ouve e vem ver ("?"). O anel aparece no
    chão e no radar; a visão continua nos cones do radar.
  - **Tensão (0–100):** sobe com zumbi perto, sendo caçado, alerta, ferido, no escuro sem luz e a cada tiro;
    desce quando está tudo calmo. Tensa, a mira foge (até ~16°, cone da mira aparece e fica vermelho), a mira
    assistida desliga acima de 70, o coração dispara e a tela pulsa. Termômetro com ♥ no cartão de status.
  - **Cigarro (Corvo e Rocha fumam):** acender leva 1,6 s; fumando (90 s) a tensão despenca e a mão firma,
    mas tira 1 de vida a cada 30 s e a brasa aparece no escuro (te veem de mais longe). Fumante sem cigarro
    há muito tempo (nicotina acaba em ~7 min) não consegue ficar calmo de verdade. Acha-se em armários,
    prateleiras e porta-malas.
  - **Som no alto-falante do controle** (`console/bin/sky-controle-som`): DualShock 4 e DualSense **no cabo
    USB** aparecem como placa de som no PipeWire; zumbi colado em você geme no controle do jogador mais perto
    (e não na TV). O jogo abre o programa uma vez e manda os comandos por um cano. Para o DualSense, o programa
    escolhe a saída "alto-falante" pelo relatório HID 0x02 (escrito pela documentação pública, ainda não
    conferido num controle de verdade). Por Bluetooth o Linux não manda áudio para o controle.
  - **Coop com duplas jogáveis e histórias próprias** (`historia_coop.gd`): **Corvo e Rocha — "O Preço do
    Ar"** (uma semana antes do contrato: os filtros de ar acabam, o comandante sai pela primeira vez em um ano,
    mercado, rádio e o acordo com a Dra. Helena) e **Iara e Nina — "Fuga"** (a Iara ouve que vai ser vendida e
    foge com a Nina: sair do bunker sem ser vista, suprimentos, o rádio que põe preço na cabeça dela, carro,
    pedágio do Tião, rumo à Serra). Cada personagem tem vida, velocidade, ruído e armas próprias
    (`dados.PERSONAGENS`).
- **0.8 — coop online** (`rede.gd`): título → **Coop online** → abrir sala (Corvo e Rocha, Iara e Nina ou
  Sobrevivência) ou entrar. Um console é o **anfitrião** (roda o jogo de verdade: zumbis, história, saves); o
  outro é o **convidado**: gera a mesma cidade pela semente, não simula nada e mostra o que chega; os botões dele
  viajam até o anfitrião e viram o jogador 2 de lá. ENet (UDP) direto, porta **24680**, sem servidor no meio:
  - **Achar a sala:** na mesma rede ela aparece sozinha (anúncio na UDP 24681). Pela internet, a sala lista os
    amigos online da SkyNetwork para convidar (ou Home → Amigos → Jogar junto); o `sky-netplay hospedar`
    manda no convite todos os endereços (UPnP do roteador, IPv6, rede local e o IP público de
    `GET /api/rede/ip`, campo novo `sala.alternativos`) e o convidado tenta todos ao mesmo tempo. Aceitar o
    convite no launcher abre o DEADZONE já entrando (`deadzone-entrar.json`), ou dá para entrar pela tela
    do Coop online. Senha da sala sorteada; versões diferentes não entram.
  - **O que viaja:** controle do convidado (até 60x/s, com contador de apertos: toque rápido não se perde),
    fotos do mundo 20x/s (jogadores, zumbis, carros, NPCs, relógio, fase de alerta), estado lento 4x/s
    (mochilas, história, falas), objetos só quando mudam, e eventos (sons, onomatopeias, avisos, sangue,
    fogo, itens voando). O pause é dos dois; "Sair da sala" do convidado só tira ele (a sala continua para
    voltar), o do anfitrião fecha para os dois.
  - **Limite conhecido:** os dois atrás de CGNAT sem IPv6 e sem UPnP não se acham (falta um servidor de
    retransmissão; fica para depois). Para testar sem rede: `--sala=coop_cr` e `--entrar=IP,PORTA,SENHA`.
- **Testes:** `console/tests/deadzone/online.sh` roda dois jogos ao mesmo tempo (anfitrião e convidado) e
  confere entrada com senha, o jogador 2 andando e apertando de longe, zumbis, avisos, objetos e a saída.
  `console/tests/deadzone/roteiro.gd` joga o capítulo inteiro (31 checagens, inclusive salvar e
  carregar), `controles.gd` aperta os botões e `furtivo.gd` testa cone de visão, "!", fases, abate silencioso,
  agachar, uso de item (e a interrupção) e a mochila em grade; `tensao.gd` testa ruído, tensão, cigarro e as
  duplas do coop; os quatro rodam no CI do launcher. `console/tests/teste-controle-som.py` testa o
  sky-controle-som com pactl/pw-play falsos.

## SkyStore (Fase 12, etapa 1: servidor)

Loja de apps, jogos, temas e emuladores para o console. Só a equipe publica; cada pacote é **assinado**
(Ed25519) no PC de quem publica e o console confere a assinatura antes de instalar.
- **Configurar (1x):** `cd server && node scripts/loja.mjs chave` cria a chave privada em
  `~/.config/skystation-loja/` (guarde uma cópia; nunca vai para o GitHub) e mostra a pública. Na Vercel:
  `SKY_LOJA_CHAVE_PUBLICA=<pública>` e `SKY_ADMIN=sky` (IDs SkyNetwork que podem publicar, separados por vírgula).
- **Publicar:** `node scripts/loja.mjs item objeto-7 --tipo jogo --nome "OBJETO 7" --oficial`, depois
  `node scripts/loja.mjs enviar pacote.skypkg objeto-7 1.0 --notas "lançamento" --publicar`. O arquivo vai
  direto para o armazenamento (R2), sem passar pela Vercel. `lista`, `publicar`/`despublicar` versões.
- **Painel:** `/admin/loja` no site (só para quem está em `SKY_ADMIN`): dados do item, vitrine, versões.
- **API:** `GET /api/loja` (vitrine), `GET /api/loja/:slug`, `POST /api/loja/:slug/baixar` (console registrado:
  endereço temporário + sha256 + assinatura). Texto assinado: `skystation-loja-v1\nslug\nversao\nsha256\ntamanho`.
- Etapas seguintes: `sky-store` no console (baixar, conferir, instalar) e a categoria SkyStore no menu;
  vitrine no site com "Enviar para o console".

## Online do PS3 pelo RPCN (Fase 11.5)

O RPCS3 tem um servidor próprio no lugar da PSN, o **RPCN** (`np.rpcs3.net`): partidas online, salas e
placares dos jogos de PS3 que usavam a PSN (cada jogo funciona ou não; a lista é da comunidade do RPCS3).
- **Criar a conta (uma vez):** no RPCS3 com interface, em qualquer PC: Configuração → RPCN → Criar conta.
  Ele pede ID, senha e e-mail e manda um **token** de 16 letras por e-mail. A SkyNetwork não cria essa conta.
- **No console:** categoria **SkyNetwork → Online do PS3 (RPCN)**: digite ID, senha e token. Pronto: ao abrir
  qualquer jogo de PS3, o `sky-ps3` liga a internet e o RPCN no RPCS3. **Online do PS3: <ID> → Desligar** apaga a conta.
- `sky-ps3 rpcn | rpcn-entrar ID TOKEN | rpcn-sair` (a senha vai em `SKY_SENHA`). A conta fica em
  `~/.config/rpcs3/rpcn.yml` (só o dono lê); sem conta, o RPCS3 nunca fica tentando entrar no RPCN.

## Patches automáticos do PS3 (Fase 8.3)

Ao abrir um jogo de PS3, o `sky-ps3` baixa (1x por semana) a base oficial de patches do RPCS3 e liga
os recomendados para jogos da lista em `console/bin/skypatches.py`. Hoje: **God of War III** (sem MLAA,
sem motion blur, sem profundidade de campo, FPS destravado). O que foi ligado fica em
`SKYROMS/diag-patches.txt`. Jogos que já rodam no limite do console (RE5, MK, Naruto) não precisam.

## Medição de desempenho: jogos e sistema (Fase 11.7)

Sistema → **Medição de desempenho** tem três modos: desligada, **só gravação** (nada na tela) e
**com contador**. Ligada, grava em `SKYROMS/benchmarks`:
- **Jogos** (`sky-bench`): o `resumo.csv` ganhou métricas por tempo, e não por linha do log:
  FPS médio (quadros ÷ segundos), pior e melhor segundo, 1% e 0,1% low, engasgos por minuto,
  segundos carregando, tempo abaixo da meta (60, ou 30 em jogo travado), tempo a 95 °C ou mais,
  clocks, RAM/VRAM/swap, o **gargalo** provável (temperatura, GPU, CPU/emulador ou ok) e os
  **ajustes** aplicados (perfil do RPCS3, patches, build do Xenia). `detalhes/` tem cada partida em
  blocos de 5 min. `sky-bench relatorio <pasta>` refaz `resumo-completo.csv` com todos os logs.
- **Sistema** (`sky-sysmon`): a cada 2 s, `sistema/sistema-AAAA-MM-DD.csv` com o estado (menu, jogo,
  Home), FPS do menu, CPU, temperatura, GPU, RAM, bateria e a CPU/memória de cada parte do
  SkyStation (menu, Home, avisos, rede, central, compositor, áudio, jogo). `sistema/boot.csv`: tempo
  de boot e até o menu ficar pronto. `sky-sysmon resumo <pasta>` faz `resumo-sistema.csv`.

## Benchmarks com nome do jogo (Fase 8.2)

Com o painel de desempenho ligado, cada partida grava um CSV do MangoHud em `SKYROMS/benchmarks`
(ou `~/skystation/benchmarks`). Ao fechar o jogo, o `sky-bench` renomeia o arquivo para
`2026-11-15 20-36 · Forza Motorsport 4 (xenia_canary).csv` e acrescenta uma linha no `resumo.csv`
(abre no Excel): minutos jogados (sem o tempo congelado no Home), FPS mediano, os 10% piores,
% do tempo abaixo de 30 FPS, temperatura e clocks. `sky-bench resumo <arquivo.csv>` resume qualquer log.

## Central de notificações, Home redesenhado e Bluetooth (Fase 8.1)

- **Central de notificações:** deslize **um dedo de cima para baixo** no touchpad do controle (começando
  no terço de cima), como no Android — ou N no teclado. Mostra os avisos recentes (controles, troféus,
  jogos recebidos, bateria, disco, pendrive/HD…). **A** abre a seção do aviso, **Quadrado** apaga um,
  **Limpar todas** no topo, **B** fecha. Com um jogo aberto, o mesmo gesto abre o menu Home já na aba
  Notificações. Histórico em `~/skystation/notificacoes.json` (até 80, gravado pelo `skyhist.py`).
- **Menu Home redesenhado:** ícones, cantos e brilhos com antialiasing (desenhados em 4x e reduzidos),
  no mesmo desenho do launcher; onda do XMB no fundo; cartão de vidro no item selecionado; itens
  anteriores sobem acima das categorias, como no PS3.
- **Bluetooth:** em Configurações → Bluetooth, A num aparelho pareado abre Conectar/Desconectar e
  **Esquecer este aparelho** (pede confirmação). `sky-config bt connect|disconnect|remove <MAC>`.

## Menu Home no estilo PS3 e troféus ao vivo (Fase 8.0)

- **Home no meio do jogo** abre a barra cruzada por cima da imagem congelada, como o XMB do PS3:
  **Jogo** (voltar, salvar/carregar estado, captura, fechar), **Troféus** (os ganhos nesta partida
  aparecem como NOVO), **Amigos** (SkyNetwork, em breve), **Ajustes** (volume e brilho) e **Energia**.
  ◀ ▶ ou L1/R1 trocam de categoria; ▲ ▼ escolhem; nos ajustes, ◀ ▶ mudam o valor. Segurar Home abre
  direto em Energia. Teste sem tela: `SDL_VIDEODRIVER=dummy SKY_OVERLAY_PNG=/tmp/x.png sky-overlay.py`.
- **Troféus durante o jogo:** o `sky-run` confere a cada minuto contando a partida em andamento;
  ao ganhar, o som do troféu toca na hora. Novos troféus: PS3, Xbox 360 e Nintendo.
- Roteiro (jogos em segundo plano, aviso de troféu desenhado por cima do jogo, SkyNetwork):
  `docs/roteiro-fase8.md`.

## Jogos direto do HD/SSD do PC (Fase 7.6)

Em vez de copiar os jogos para o pendrive, o SkyStation lê direto do disco do PC onde ele dá boot.
No Windows, crie uma pasta **SKYROMS** na raiz de um disco (`C:\SKYROMS`, `D:\SKYROMS`; também vale um
nível abaixo, como `D:\Jogos\SKYROMS`) com as mesmas subpastas do pendrive (`ps1`, `ps2`, `ps3`, `psp`,
`gc`, `wii`, `nds`, `3ds`, `x360`…). No boot, o serviço `skystation-skyroms-hd` procura a pasta nos discos
do PC (NTFS, exFAT, FAT32, ext4, btrfs, xfs — nunca no pendrive do sistema) e a monta em `/mnt/skyroms`,
o mesmo lugar do pendrive SKYROMS: tudo funciona igual (capas, mover jogos, Central web, BIOS em `bios/`).

- **Prioridade:** com o pendrive SKYROMS conectado, ele vale; ao tirar, os jogos do HD voltam.
- **Só leitura:** se o Windows estiver hibernado (Inicialização rápida ligada) o HD é montado só para
  leitura — os jogos rodam, mas nada é gravado ali (gravar faria o Windows perder dados ao voltar).
  Para liberar: no Windows, `powercfg /h off` (prompt como administrador) ou desmarque "Ativar
  inicialização rápida" nas Opções de Energia. Saves e estados ficam sempre no pendrive do sistema.
- **BitLocker:** disco criptografado não dá para ler; o console avisa na categoria vazia.
- Procurar de novo sem reiniciar: `sudo skystation-skyroms-hd`. Ver o que achou: `skystation-skyroms-hd status`.

## Recursos da Fase 5.6

- **Bateria:** nível do console e dos controles no topo da tela e no menu Home. Na bateria o menu
  roda a 30 quadros e a CPU fica econômica; aviso em 15 % e 5 %; em 3 % o jogo é fechado do jeito
  certo e o console desliga sozinho.
- **Avisos com som** (`sky-notify`): controle conectado/desconectado, USB, pendrive de jogos, jogo
  novo, carregador, bateria fraca, temperatura alta. Silenciar: `touch ~/.config/skystation/avisos.off`.
- **Menu Home (no jogo):** salvar/carregar estado (PS1), salvar captura de tela, volume, bateria,
  temperatura e hora. As capturas aparecem na categoria **Capturas** (`~/skystation/capturas`).
- **Sistema:** volume e brilho (◀ ▶), saída de som (alto-falantes ou TV), música ambiente.
- **Descanso de tela:** escurece após 5 min parado no menu; desliga após 20 min (bateria) ou 60 min.
- **Capas automáticas:** baixadas do acervo libretro-thumbnails pelo nome do arquivo.
- **Tempo de jogo e Recentes:** `~/skystation/saves/tempo.json`.
- **Nova versão:** o console confere o GitHub a cada 6 h e avisa em Sistema → Atualizar.

## Recursos da Fase 5.7

- **Som de ligar:** toca no começo do boot (antes da animação terminar). Sistema → Som de ligar.
- **Modo de espera:** Energia → Modo de espera. O console dorme e acorda pelo **controle** (USB ou
  Bluetooth, se a placa permitir) ou pelo botão de ligar. Na tomada, o descanso de tela também
  entra em modo de espera em vez de desligar. Desligado de verdade, só o botão liga.
- **Receber jogos pelo Wi-Fi:** Sistema → Receber jogos pelo Wi-Fi mostra um endereço e um PIN;
  no PC/celular, abra o endereço e arraste os arquivos (escolha PS1/PS2 e console/SKYROMS).
- **Mover / apagar jogo:** no jogo, botão Y → Mover para o pendrive SKYROMS (ou para o console),
  Apagar jogo (pede confirmação). O jogo inteiro vai junto (.cue + .bin, capa).
- **Espaço total:** Sistema → Armazenamento soma o sistema e o SKYROMS.
- **Atualizar pelo menu (5.7.2):** o menu só cria um pedido em `/var/lib/skystation/pedidos/`;
  o systemd (`skystation-atualizar.path` → `.service`) roda a atualização como root e o menu
  mostra o andamento. Instalado sozinho pelo `sudo skystation-atualizar`.
- **BIOS do PS2 (5.7.1):** envie pelo Wi-Fi escolhendo "BIOS do PS2" (vai sempre para o console), ou
  deixe o arquivo de 4 MB em `SKYROMS/bios/`: ao abrir um jogo de PS2 ela é copiada sozinha.

## Jogar do disco (Fase 5.8)

Coloque o disco no leitor: em poucos segundos toca um som, aparece o aviso e o jogo surge no
**topo de Jogos** (e em PS1/PS2) com nome e capa. A = jogar, Y → Ejetar disco.

- **Como reconhece:** o `sky-disco` lê o `SYSTEM.CNF` do disco (`BOOT2` = PS2, `BOOT` = PS1) e o
  código do jogo (ex.: SLUS-20946). O nome vem da base Redump da libretro-database (baixada uma vez
  para `~/.cache/skystation/discos/`); sem internet aparece o código.
- **PS2:** PCSX2 com `-disc /dev/sr0`.
- **PS1:** o core PCSX-ReARMed lê o CD por comandos SCSI (`cdrom://driveN.cue` → `/dev/sgN`),
  inclusive as faixas de áudio. Saves e estados de cada disco ficam em `saves/ps1/disco/<código>/`.
- **Permissão:** `fase5-8.sh` carrega o módulo `sg` e libera `/dev/sr*` e `/dev/sg*` do leitor
  para o usuário do console (grupo `optical` + `uaccess`).

## Fase 5.9 e 6.0

- **Desempenho por jogo (PS2):** botão Y no jogo → Desempenho: Normal / Rápido / Máximo.
  Rápido = EE Cycle Rate -1 + MTVU; Máximo = EE Cycle Rate -2 + EE Cycle Skip 1 + MTVU.
  Fica em `~/.config/skystation/ps2-desempenho.json` e é aplicado pelo `sky-pcsx2-ini`.
- **Modo TV:** o cage roda com `-m last`: ligou o HDMI, a imagem vai para a TV (a tela do notebook
  apaga); tirou, volta. O `sky-notify` troca o som para o HDMI (e volta) e avisa com som próprio.
  Na TV a interface fica 20% maior (Sistema → Modo TV liga/desliga). `~/.config/skystation/tv-som.off`
  impede a troca de som.
- **Central web:** Sistema → Central web. Abas Enviar, Jogos (capa, tamanho, mover, apagar),
  Capturas (ver/baixar) e Saves (backup .zip). Só funciona com a tela aberta e com o PIN.
- **Copiar disco:** Y no disco → Copiar para o console/SKYROMS. PS2 vira `.iso`; PS1 é lido em modo
  cru pelo `cdrdao` (com faixas de áudio) e compactado em `.chd`.
- **Compactar (CHD):** Y em um jogo `.cue`/`.iso` → converte com `chdman`, confere e apaga o original.

## Fase 6.1

- **Favoritos:** Y no jogo → Favoritar ★. Favoritos ficam no topo de Jogos/PS1/PS2
  (`~/.config/skystation/favoritos.json`).
- **Cópias automáticas dos saves:** depois de cada partida o `sky-backup` guarda um `.zip` em
  `~/skystation/backups` se algum save mudou (10 mais recentes). Baixar/restaurar: Central web → Saves.
- **Voltar à versão anterior:** cada atualização guarda a versão em uso em `/opt/skystation.anterior`;
  Sistema → Voltar à versão anterior troca as duas (pedir de novo desfaz).
- **PS2 no perfil leve:** mistura de cores no mínimo e sem pontilhado (menos carga na GPU integrada).

## Fase 6.2

- **QR code na Central web:** a tela mostra um QR com o endereço e o PIN embutidos.
- **Celular como teclado:** Central web → Teclado digita no console (via `wtype`).
- **Terminal secreto:** segurar L3 + R3 por 2 s no menu abre o `foot`. Home fecha.
- **Armazenamento:** Sistema → Armazenamento mostra uma barra com o que cada coisa ocupa.
- **Gestos no touchpad do DS4:** dois dedos deslizando; esquerda = brilho, direita = volume.
  Vale no menu e nos jogos. Desligar: Sistema → Gestos no touchpad.
- **SNES e N64:** `roms/snes` (.sfc, .smc) e `roms/n64` (.z64, .n64, .v64), cores Snes9x e
  Mupen64Plus-Next no RetroArch, com salvar/carregar estado. As categorias aparecem quando há jogos.

## Fase 6.3

- **Perfis:** até 4 jogadores, cada um com saves, estados, cópias, tempo de jogo, favoritos e troféus.
  `~/skystation/saves`, `states` e `backups` são atalhos para `~/skystation/perfis/<id>/…`
  (`sky-perfis`). Trocar: Sistema → Perfil. Renomear: Central web → Saves.
- **Troféus:** troféus do SkyStation por perfil (`sky-trofeus`), conferidos depois de cada
  partida, com aviso e som. Categoria Troféus no menu e contagem no topo da tela.
- **YouTube:** app que abre `youtube.com/tv` no WebKitGTK com identificação de smart TV.
- **Moonlight:** app para jogar por streaming os jogos do PC (o PC precisa do Sunshine).

## Fase 6.4 e 6.5

- **Cópia de disco robusta (6.4):** vigia de progresso (desiste após minutos sem ler), B cancela,
  setores ilegíveis de DVD preenchidos com zeros (até 256); o `cdrdao` não trava mais no meio.
- **Sessão (6.4):** se o cage cair ao fechar, o console reabre sozinho (máx. 3 em 5 min).
- **PSP (6.5):** `roms/psp` (.iso, .cso), core PPSSPP no RetroArch, apoio em `bios/psp/PPSSPP`.
- **Desempenho automático no PS2 (6.5):** padrão "Automático": jogos de uma lista de títulos
  pesados abrem em Rápido; os outros em Normal. Y no jogo troca (Automático/Normal/Rápido/Máximo).
- **Conferir cópia (6.5):** Y num jogo de PS2 em `.iso` compara tamanho + CRC32 com o registro Redump.
- **Diagnóstico:** com Medição de FPS ligada, o PCSX2 mostra velocidade e uso de EE/GS/VU/GPU.

## Fase 7.0

- **Central web em segundo plano:** `sky-receber servir` roda como serviço da sessão (aberto pelo
  `sky-shell`), não mais só com a tela aberta. Liga/desliga em Sistema → Central web
  (`~/.config/skystation/central.json`); ligada, volta a cada boot com o mesmo PIN de 6 dígitos.
  Estado em `$XDG_RUNTIME_DIR/skystation/central.json`; avisos (jogo recebido, PIN errado) vão para
  `events.jsonl`. 5 PINs errados bloqueiam aquele aparelho por 1 min (dobra a cada 5, até 15 min).
- **Som de ligar na TV:** `skystation-som-ligar` espera a TV se apresentar no HDMI (ELD) e toca lá
  (`ligar-tv.wav`, com 1 s de silêncio antes). Sem TV, ou com "som na TV" desligado, sai no console.
- **PS3 (RPCS3):** só em PC com 6+ threads — a ideia é dar boot com o pendrive num PC mais forte.
  Jogos em `roms/ps3` ou `SKYROMS/ps3`: a pasta do disco (com `PS3_GAME`) ou um `.iso`. Firmware:
  `PS3UPDAT.PUP` (site oficial da PlayStation) em `bios/ps3`, instalado sozinho na primeira vez.
  `sky-ps3` lista os jogos (nome/ícone do `PARAM.SFO`), configura o controle ligado na hora
  (DualShock/DualSense direto pelo hidraw; outros pelo evdev) e usa um usuário do RPCS3 por perfil,
  com os saves dentro de `saves/ps3`. Central web: envia `.iso`, a pasta inteira do jogo ou o firmware.
  Forçar em PC fraco: `touch ~/.config/skystation/ps3-forcar`.
- **Boot em outro PC:** firmware e Vulkan para AMD/Intel, imagem de boot sem `autodetect`, redes
  Wi-Fi salvas liberadas para qualquer placa. No outro PC: desligar o Secure Boot.

## Fase 7.1

- **Mais consoles (cores do RetroArch):** GameCube e Wii (`dolphin`, apoio em `bios/dolphin`),
  Nintendo DS (`melondsds`/`melonds`/`desmume`), 3DS (`azahar`/`citra`), Game Boy/Color (`gambatte`),
  GBA (`mgba`), NES (`nestopia`/`fceumm`), Mega Drive (`genesis_plus_gx`). Pastas `roms/<gc|wii|nds|3ds|gba|gb|nes|md>`.
  O `sky-emu` usa o primeiro core instalado da lista; salvar/carregar estado pelo menu Home vale para todos.
- **Xbox 360 (experimental):** Xenia Canary para Linux em `/opt/xenia`, `roms/x360` (.iso, .zar).
  Só em PC com 6+ threads (`touch ~/.config/skystation/x360-forcar` para forçar).
- As categorias novas só aparecem quando há jogos. Nada disso foi testado em hardware ainda.

## Fase 7.2

- **Velocidade nas transferências:** MB/s e tempo restante ao mover jogos, copiar/conferir disco
  (`sky-jogos` manda `v` e `falta` junto do progresso) e nos envios da Central web (página e tela do console).
- **Erros com código:** quando um jogo fecha com erro, o aviso mostra `E<código>`, o que ele significa
  (ex.: E139 = falha de memória/SIGSEGV, E127 = emulador não instalado) e a última linha do log do jogo.
  Códigos acima de 128 são 128 + o sinal que encerrou o processo. O terminal de erro da sessão também explica.
- **Menu de energia:** segurar o Home 1,5 s (com ou sem jogo) abre Voltar / Fechar jogo / Modo de espera /
  Reiniciar / Desligar. Continuar segurando até 5 s fecha o jogo direto (saída de emergência).
- **Ponteiro do mouse** escondido no menu do console; continua nos apps que usam mouse (Navegador, terminal).
- **Revisão:** avisos longos e descrições quebram em linhas; "Voltar à versão anterior" não perde
  emuladores instalados depois; avisos antigos não aparecem fora de hora.

## Fase 7.4

- **Qualidade por aparelho:** o mesmo pendrive liga no notebook antigo (perfil leve) e no Ryzen (potente).
  No potente, o `sky-emu` gera `~/.config/skystation/core-options.cfg` a cada jogo com resolução interna
  maior para PSP (3x), GameCube/Wii (2x), N64 (1280x960), 3DS (2x) e PS1 melhorado; o PS2 já usava
  Vulkan em 2x. No leve fica tudo no original.
- **Sistema → Este aparelho:** mostra processador, threads, memória e o perfil; A alterna
  Automático / Leve / Potente (`~/.config/skystation/perfil`).

## Jogos autorais 2.0 (Sky Dodge e Sky Snake)

- **Base comum:** `console/bin/skyjogo.py` (tela 1280x720 escalada pela placa de vídeo, controles de até
  4 jogadores, sons e música sintetizados sem arquivos, partículas, recordes e troféus). A música é
  gerada na primeira vez e guardada em `~/.cache/skystation/<jogo>-musica-v1.raw`. Música e efeitos
  ligam/desligam no menu de cada jogo (`~/.config/skystation/jogos-autorais.json`).
- **Sky Dodge:** setores de 30 s (Cinturão de Órion, Chuva de cometas, Campo minado, Corredor de raios,
  Tempestade solar, Vazio profundo…), com meteoros, cometas, minas, raios, cristais (multiplicador até
  x5), escudo, ímã, câmera lenta, pulso, impulso (A/X) e bônus "Por um triz". Modos Arcade, Um toque e
  Dupla (um jogador resgata o outro com 8 cristais).
- **Sky Snake:** cobra com movimento liso, combos até x5, estrela dourada, câmera lenta e fantasma.
  Modos Clássico, Jornada (8 fases com obstáculos e portal, 3 vidas), Infinito (bordas atravessam) e
  Duelo (2 jogadores, melhor de 5). O recorde antigo vira o recorde do Clássico.
- **Troféus:** 6 por jogo, no mesmo `sky-trofeus` (o jogo chama `conferir` na hora em que a meta é
  batida). As estatísticas ficam em `~/skystation/saves/sky-dodge.json` e `sky-snake.json`, por perfil.
- **Testar no PC:** `SKY_JANELA=1 python3 console/games/sky-dodge/main.py` (P2 no teclado: WASD).

## Visual

- **Temas:** Sistema → Tema de cores (Automático muda com a hora do dia: Oceano, Aurora,
  Crepúsculo, Noite). Também no painel de opções (botão Y / Start).
- **Sons da interface:** Sistema → Sons da interface.
- **Modo leve:** automático quando não há GPU (VM). Para forçar: `touch ~/.config/skystation/visual.leve`.
- **Abertura:** para pular sempre, `touch ~/.config/skystation/intro.off`.

## Controles do console

| Ação | Controle | Teclado |
|---|---|---|
| Navegar / jogar | Direcional + A | Setas + Enter |
| Trocar de categoria / item | Direcional (esq/dir, cima/baixo) | Setas |
| Painel de opções | Start ou Y | M ou Tab |
| Voltar | B | Esc ou Backspace |
| **Pausar o jogo (menu Home)** | **Toque no Home** ou **Select+Start** | **F12** |
| Fechar o jogo direto (emergência) | Segurar Home ou Select+Start (1,5 s) | Segurar F12 |
| Menu do RetroArch | — | F1 |

## Fluxo de trabalho

O código-fonte oficial fica no GitHub: <https://github.com/skyy-thedev/skystation>

- **Notebook / console real:** `sudo skystation-atualizar && logout`
  baixa a versão mais nova do GitHub, instala em `/opt/skystation` e atualiza os comandos `skystation-*`.
- **VM de desenvolvimento:** o mesmo comando usa a pasta compartilhada (`/mnt/skystation`).
  Para forçar o GitHub na VM: `sudo skystation-atualizar --github`.
- **Fase nova:** `sudo bash /opt/skystation-src/setup/faseN.sh` (notebook) ou
  `sudo bash /mnt/skystation/setup/faseN.sh` (VM).
- A versão instalada aparece em `/opt/skystation/VERSION` (data + commit).

**Primeira vez no notebook** (o comando antigo apontava para a pasta da VM):

```
curl -fsSL https://raw.githubusercontent.com/skyy-thedev/skystation/main/setup/skystation-atualizar.sh | sudo bash -s -- --github
```

## Fases

- [x] Fase 1: Arch mínimo na VM (usuário `sky`, teclado br-abnt2, rede ok)
- [x] Fase 2: login automático + cage abrindo um app em tela cheia (pixman na VM sem 3D)
- [x] Fase 3: launcher em Godot + Sky Dodge + teste de controles
- [x] Fase 4: desempenho, botão Home, PS1/PS2/PC, boot universal → testar no notebook
- [x] Fase 5: menu Home por cima do jogo, boot silencioso, Configurações (Wi-Fi, Bluetooth, Som, Sistema)
- [x] Fase 5.1: navegador próprio
- [x] Fase 5.2: Sky Snake, codecs do navegador, PS1 com mais formatos
- [x] Fase 5.3: boot com logo SkyStation (UKI: /etc/kernel/cmdline + splash no preset)
- [x] Fase 5.4: vídeo à prova de falhas + comando skystation-vm (resolução e modo de vídeo)
- [x] Notebook real: boot pelo pendrive (imagem enxuta de 7 GB), PS1 a 60 FPS, 45 °C
- [x] Git: projeto no GitHub; `skystation-atualizar` baixa do GitHub fora da VM
- [x] Controle nos emuladores: perfis de ~440 controles no RetroArch (PS1) e mapeamento SDL no PCSX2 (PS2)
- [x] Fase 5.5: interface em barra cruzada, boot animado, temas, sons, atualizar pelo menu,
      pendrive de jogos SKYROMS, Bluetooth sem economia de energia, cache do pacman automático
- [x] Fase 5.6: bateria do console e dos controles, modo econômico, avisos com som, brilho/volume,
      saída de som, descanso de tela, menu Home com salvar/carregar estado e captura, capas
      automáticas, tempo de jogo + Recentes, Capturas, aviso de nova versão, música ambiente
- [x] Fase 5.7: som de ligar, modo de espera com "ligar pelo controle", receber jogos pelo Wi-Fi,
      mover jogos console ⇄ SKYROMS, apagar jogo, espaço total (sistema + SKYROMS)
- [x] Fase 5.8: jogar direto do disco (PS1 em CD, PS2 em DVD/CD), com nome, capa e ejetar
- [x] Fase 5.9: desempenho por jogo no PS2 (Normal / Rápido / Máximo)
- [x] Fase 6.0: Modo TV automático, Central web (biblioteca, capturas, backup dos saves),
      copiar disco para o console, compactar jogo em CHD
- [ ] Porta USB ao lado do HDMI sem energia (provável defeito físico)
- [ ] Drive de DVD: jogar PS1/PS2 direto do disco ou copiar para .chd
- [ ] SSD SATA no lugar do pendrive
- [ ] Case impressa em 3D (protótipo v0.1 em hardware/case)
- [ ] Fase 6: ISO próprio do SkyStation
- [x] Fase 7.0: Central web em segundo plano, som de ligar na TV, PS3 pelo RPCS3 em PC forte (não testado em hardware)
- [x] Fase 8.1: central de notificações, Home redesenhado, esquecer aparelhos Bluetooth
- [x] Fase 8.0: menu Home no estilo XMB do PS3 + troféus durante o jogo
- [x] Fase 7.1: GameCube, Wii, DS, 3DS, GB/GBC/GBA, NES, Mega Drive e Xbox 360 experimental (não testado em hardware)
- [x] Fase 7.2: velocidade nas transferências, erros com código, menu de energia no Home, ponteiro escondido, revisão
- [x] Fase 7.4: qualidade por aparelho (perfil potente para o Ryzen) e item "Este aparelho"

## Saídas de emergência

- **Outro terminal:** `Ctrl Direito + F2` na VM (`Ctrl+Alt+F2` no notebook real) abre um login normal.
- **Desligar o modo console:** a partir do tty2, `touch ~/.skystation-off` e reinicie.
  Para voltar ao modo console: `rm ~/.skystation-off`.
- **Vídeo/resolução:** `skystation-vm status`, `skystation-vm video software`, `skystation-vm resolucao auto` (depois `logout`).
- **Log do console:** `~/.local/state/skystation/session.log`
- **Controle/USB/Bluetooth:** `sudo skystation-diag-controle` (salva em `~/skystation/diag-controle.txt`)
