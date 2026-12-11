/**
 * Nível de troféus (a mesma conta do console: console/bin/sky-trofeus). Cada troféu vale pontos pelo
 * metal; o nível sobe a cada faixa de pontos, cada vez um pouco maior. A cada 5 níveis o metal da
 * estrela muda (bronze, prata, ouro, platina, lenda) e dentro dele as 5 estrelas vão acendendo.
 */
export const PONTOS = { bronze: 10, prata: 25, ouro: 50, platina: 100 } as const;
export type Metal = keyof typeof PONTOS;
const FAIXAS = ["bronze", "prata", "ouro", "platina", "lenda"] as const;

const passo = (n: number) => 15 + 5 * (n - 1);

export function nivel(pontos: number) {
  let n = 1;
  let base = 0;
  while (pontos >= base + passo(n)) {
    base += passo(n);
    n += 1;
  }
  return {
    nivel: n,
    pontos,
    base,
    prox: base + passo(n),
    faixa: FAIXAS[Math.min(Math.floor((n - 1) / 5), FAIXAS.length - 1)],
    estrelas: ((n - 1) % 5) + 1,
  };
}

/** Contagem por metal + nível a partir de uma lista de troféus ganhos. */
export function resumoTrofeus(lista: { tipo: string }[]) {
  const contagem: Record<Metal, number> = { bronze: 0, prata: 0, ouro: 0, platina: 0 };
  for (const t of lista) if (t.tipo in contagem) contagem[t.tipo as Metal] += 1;
  const pontos = (Object.keys(PONTOS) as Metal[]).reduce((s, k) => s + PONTOS[k] * contagem[k], 0);
  return { ...nivel(pontos), contagem };
}
