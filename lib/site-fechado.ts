// Site público ABERTO desde dez/2026 (pedido da dona). Entre out e dez/2026
// ficou fechado: todo o site pedia a mesma senha do painel. O painel da
// equipe continua SEMPRE com senha (lista EQUIPE em middleware.ts), aberto
// ou fechado. Para fechar de novo: mudar para true aqui (com true, pôr
// SITE_ABERTO=1 em /etc/fc-imoveis.env e reiniciar também reabre).
const FECHADO_NO_CODIGO = false;

export function siteFechado(): boolean {
  return FECHADO_NO_CODIGO && process.env.SITE_ABERTO !== "1";
}
