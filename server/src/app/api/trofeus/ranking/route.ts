import { autenticarPerfil } from "@/lib/auth";
import { db } from "@/lib/db";
import { json, rota } from "@/lib/http";
import { resumoTrofeus } from "@/lib/nivel";

/**
 * GET /api/trofeus/ranking — eu e os meus amigos, do maior nível para o menor (empate: quem tem mais
 * pontos, depois mais troféus de platina/ouro). O console guarda isto no net.json e mostra na janela
 * de Troféus.
 */
export const GET = rota(async (req) => {
  const { perfil } = await autenticarPerfil(req);
  const amizades = await db.amizade.findMany({
    where: { status: "aceita", OR: [{ aId: perfil.id }, { bId: perfil.id }] },
    select: { aId: true, bId: true },
  });
  const ids = [perfil.id, ...amizades.map((a) => (a.aId === perfil.id ? a.bId : a.aId))];
  const [perfis, grupos] = await Promise.all([
    db.perfil.findMany({
      where: { id: { in: ids } },
      select: { id: true, apelido: true, usuario: true, avatar: true, cor: true },
    }),
    db.trofeuGanho.groupBy({ by: ["perfilId", "tipo"], where: { perfilId: { in: ids } }, _count: { _all: true } }),
  ]);
  const ranking = perfis
    .map((p) => {
      const lista = grupos
        .filter((g) => g.perfilId === p.id)
        .flatMap((g) => Array.from({ length: g._count._all }, () => ({ tipo: g.tipo })));
      return { ...p, eu: p.id === perfil.id, total: lista.length, ...resumoTrofeus(lista) };
    })
    .sort(
      (a, b) =>
        b.pontos - a.pontos ||
        b.contagem.platina - a.contagem.platina ||
        b.contagem.ouro - a.contagem.ouro ||
        a.apelido.localeCompare(b.apelido),
    )
    .map((p, i) => ({ ...p, posicao: i + 1 }));
  return json({ ranking });
});
