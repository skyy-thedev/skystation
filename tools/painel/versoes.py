"""Avaliação de cada versão do SkyStation ligada a jogos de PC e desempenho, com a evidência (benchmarks, logs ou o
que Sky relatou). 'Sem dados' = nenhuma partida testou a mudança ainda."""
import json
V = [
 ("13.27", "22/11", "Jogos de PC (Steam e Epic) do HD do Windows", "Jogos de PC", "Funcionou", "Death Stranding e Witcher 3 apareceram no menu (relato 22/11)"),
 ("13.28", "22/11", "Jogos da Epic do HD aparecem no Heroic", "Jogos de PC", "Funcionou", "Death Stranding abriu: \"Tudo perfeito\" (relato 22/11)"),
 ("13.29", "22/11", "Witcher 3 (Qt no Wine) e jogos do SKYROMS no HD", "Jogos de PC", "Parcial", "SKYROMS voltou a achar todos os jogos; Witcher 3 ainda não desenha (build antiga, pede atualização no Heroic)"),
 ("13.30", "22/11", "DualShock nos jogos da Epic (XInput) e Steam Input", "Controle", "Não funcionou", "Controle seguiu sem resposta no Death Stranding (relato 22/11)"),
 ("13.33", "22/11", "Ajuste do controle em todos os prefixos do Heroic", "Controle", "Não funcionou", "Diagnóstico seguiu sem controle no jogo"),
 ("13.34", "22/11", "Troca do Proton-CachyOS pelo GE-Proton", "Jogos de PC", "Desfeita", "Todos os jogos travaram no 'carregando' (relato 23/11); revertida na 13.37"),
 ("13.35", "22/11", "Controle de Xbox 360 virtual (sky-xpad)", "Controle", "Funcionou", "\"O controle foi detectado\" (relato 23/11)"),
 ("13.37", "23/11", "Volta do Proton-CachyOS", "Jogos de PC", "Funcionou", "Jogos voltaram a abrir (relato 23/11, junto com desligar o MangoHud do Heroic)"),
 ("13.38", "25/11", "Geração de quadros (lsfg-vk) nos jogos de PC", "Desempenho", "Parcial", "Abriu no Death Stranding, mas a imagem engasgava (relato 26/11)"),
 ("13.43", "26/11", "Limite de FPS = tela ÷ multiplicador (geração sem engasgo)", "Desempenho", "Sem dados", "Nenhuma partida de PC com FPS gravado desde então"),
 ("13.44", "26/11", "Contador de FPS (MangoHud) nos jogos de PC", "Medição", "Não funcionou", "Contador não apareceu no Death Stranding (relato 27/11): a extensão não estava instalada"),
 ("13.45", "26/11", "Modo leve", "Menu", "Sem dados", "Menu em 28/11: 20% de CPU e 540 MB parado; o modo leve parece não ter sido ligado"),
 ("13.48", "27/11", "Contador de FPS instala a extensão MangoHud sozinho", "Medição", "Piorou", "Depois dela os jogos do Heroic pararam de abrir: Witcher 3 (27/11, 53 min) e Hogwarts (28/11) com GPU em 0%. Desligado na 13.52"),
 ("13.49", "27/11", "Modo de energia para PC (sem turbo) e aviso térmico", "Calor", "Sem dados", "Só 1 partida curta depois (Death Stranding 27/11 10:26, 5 min, 74 °C, sem trava): bom sinal, pouco tempo"),
 ("13.50", "27/11", "Monitor anota o nome do jogo", "Medição", "Funcionou", "Partidas de 27 e 28/11 já vêm com o nome (este painel usa)"),
 ("13.51", "28/11", "Home fecha o jogo de PC de verdade", "Jogos de PC", "Funcionou", "Log de 28/11 19:06: Hogwarts fechado pelo Home e o SkyStation voltou ao menu"),
 ("13.51", "28/11", "Modo leve estático e 3 fundos animados", "Menu", "Sem dados", "Menu ainda sem medição com o modo leve ligado"),
 ("13.52", "28/11", "Limitador térmico (turbo desliga a 90 °C) e MangoHud fora dos jogos de PC", "Calor", "Piorou", "Forza 4 em 08/12: turbo desligado 65% do tempo (CPU ~2,0 GHz), 36 trocas em 20 min, 3–10 FPS no fim e trava do firmware mesmo assim. Trocado na 13.53"),
 ("13.53", "10/12", "Limite térmico suave (teto de frequência em passos de 100 MHz) e turbo moderado no PC", "Calor", "A testar", "Feita a partir do Forza 4 de 08/12"),
]
rows = [dict(zip(("versao", "data", "mudanca", "area", "resultado", "evidencia"), v)) for v in V]
meta = [{"label": "versoes.py", "value": open(__file__).read(), "type": "code", "lang": "python"},
        {"label": "Fonte", "value": "histórico do GitHub (skyy-thedev/skystation), benchmarks do HD e relatos de Sky na conversa"}]
json.dump({"rows": rows, "meta": meta}, open("versoes.json", "w"), ensure_ascii=False)
print(len(rows))
