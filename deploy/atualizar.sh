#!/usr/bin/env bash
# =============================================================================
# FC Imóveis — atualizar produção com segurança (sudo fc-atualizar)
#
# Ordem dos passos (ela importa — lição de nov/2026):
#   1. git pull               baixa a versão nova
#   2. Node                   troca por uma versão com suporte, se precisar
#   3. npm ci                 instala as dependências
#   4. PARA o site            (o SQLite não aceita migração com o site no ar)
#   5. prisma migrate deploy  atualiza o banco
#   6. next build             monta o site novo
#   7. INICIA o site          (fora do ar só entre 4 e 7: uns minutos)
#
# Node (dez/2026): o servidor nasceu com o Node 20, que deixou de receber
# correções de segurança em abr/2026. O passo 2 instala o NODE_ALVO pelo
# NodeSource quando o do servidor é mais antigo; nas outras vezes só confere.
# Para subir de versão no futuro, troque NODE_ALVO aqui e no instalar.sh
# (teste antes: npm ci + migrate + build + start com a versão nova).
#
# Por que o banco vem ANTES do build: o build monta páginas que leem o banco
# (o layout do site público lê Configurações). Quando a versão nova trazia
# uma coluna nova, o build quebrava no meio — e o `next build` já tinha
# apagado os arquivos da versão antiga, então o site ficava no ar sem eles:
# "Application error: a client-side exception" em toda página. A 1ª versão
# do fc-atualizar fazia build → migrate e parava aí, sem avisar.
#
# Segurança: o build que estava no ar é guardado (.next-anterior) e VOLTA
# sozinho se qualquer passo falhar; cada passo explica em português o que
# deu errado; o atalho /usr/local/bin/fc-atualizar passa a apontar para este
# arquivo, então melhorias futuras chegam junto com o `git pull`.
# =============================================================================
set -u

# A pasta do app é a de cima desta (deploy/..) — normalmente /opt/fc-imoveis
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SERVICO="fc-imoveis"
ANTERIOR="$DIR/.next-anterior"
NODE_ALVO=24 # LTS com suporte até abr/2028

diga() { echo ""; echo "==> $*"; }
falha() {
  echo ""
  echo "❌ $*" >&2
  exit 1
}
# Devolve o build que estava no ar (se foi guardado) e liga o site de novo.
voltar() {
  if [[ -d "$ANTERIOR" ]]; then
    rm -rf "$DIR/.next"
    mv "$ANTERIOR" "$DIR/.next"
  fi
  systemctl start "$SERVICO" || true
}

[[ $(id -u) -eq 0 ]] || falha "Rode com sudo: sudo fc-atualizar"
cd "$DIR"

# Regrava o atalho apontando para este script (igual ao fc-dominio)
cat > /usr/local/bin/fc-atualizar <<FIM
#!/usr/bin/env bash
exec bash $DIR/deploy/atualizar.sh "\$@"
FIM
chmod +x /usr/local/bin/fc-atualizar

BRANCH="$(git rev-parse --abbrev-ref HEAD)"
diga "[1/7] Baixando a versão nova do GitHub (branch $BRANCH)…"
git pull --ff-only origin "$BRANCH" \
  || falha "Não consegui baixar do GitHub. Confira a internet da VM e a mensagem acima; se falar em 'local changes', chame o suporte antes de apagar qualquer coisa. O site continua como estava."

diga "[2/7] Conferindo o Node (o programa que roda o site)…"
# Só o número principal da versão: "v20.20.2" → "20"; vazio se não houver.
node_principal() { node -v 2>/dev/null | sed 's/^v//; s/\..*//'; }
NODE_TEM="$(node_principal)"
if [[ -z "$NODE_TEM" || "$NODE_TEM" -lt "$NODE_ALVO" ]]; then
  echo "    Node ${NODE_TEM:-ausente} → $NODE_ALVO (o antigo não recebe mais correções de segurança)."
  PREPARO="$(mktemp)"
  # NEEDRESTART_SUSPEND: sem isso o Ubuntu 22.04 abre uma tela perguntando
  # quais serviços reiniciar (e pode reiniciar o site no meio da atualização).
  if ! curl -fsSL "https://deb.nodesource.com/setup_${NODE_ALVO}.x" -o "$PREPARO" \
    || ! NEEDRESTART_SUSPEND=1 DEBIAN_FRONTEND=noninteractive bash "$PREPARO" \
    || ! NEEDRESTART_SUSPEND=1 DEBIAN_FRONTEND=noninteractive apt-get install -y nodejs; then
    rm -f "$PREPARO"
    falha "Não consegui instalar o Node $NODE_ALVO — veja a mensagem acima (costuma ser internet). O site continua no ar como estava; rode 'sudo fc-atualizar' de novo e, se repetir, mande as linhas de erro para quem cuida do sistema."
  fi
  rm -f "$PREPARO"
  hash -r
  NODE_TEM="$(node_principal)"
  [[ -n "$NODE_TEM" && "$NODE_TEM" -ge "$NODE_ALVO" ]] \
    || falha "Instalei o Node $NODE_ALVO, mas o comando 'node' ainda responde $(node -v 2>/dev/null || echo nada) (em $(command -v node || echo lugar nenhum)). O site continua no ar como estava; mande esta mensagem para quem cuida do sistema."
  echo "    Node agora: $(node -v)"
else
  echo "    Node $(node -v) — em dia."
fi

diga "[3/7] Instalando dependências…"
npm ci --no-audit --no-fund \
  || falha "O 'npm ci' falhou — veja a mensagem acima (pode ser internet ou disco cheio: 'df -h' mostra o espaço). O site continua como estava."

diga "[4/7] Parando o site (fica fora do ar só durante a atualização)…"
systemctl stop "$SERVICO" || falha "Não consegui parar o serviço $SERVICO. Veja: sudo systemctl status $SERVICO"

diga "[5/7] Atualizando o banco de dados…"
if ! npx prisma migrate deploy; then
  echo ""
  echo "⚠️  A atualização do banco falhou — ligando o site de novo na versão anterior…"
  voltar
  falha "O site voltou ao ar como estava (nada mudou). Mande as linhas de erro acima para quem cuida do sistema."
fi

diga "[6/7] Montando o site novo (alguns minutos — não feche o terminal)…"
# Guarda o build que estava no ar para poder voltar se o novo falhar.
# O cache (só acelera o build) vai para o build novo.
rm -rf "$ANTERIOR"
if [[ -d .next ]]; then
  mv .next "$ANTERIOR"
  mkdir .next
  [[ -d "$ANTERIOR/cache" ]] && mv "$ANTERIOR/cache" .next/cache
fi
if ! npm run build; then
  echo ""
  echo "⚠️  O build falhou — voltando para a versão que estava no ar…"
  voltar
  falha "O site voltou ao ar como estava. Rode 'sudo fc-atualizar' de novo; se falhar outra vez, mande as linhas de erro acima para quem cuida do sistema."
fi

diga "[7/7] Ligando o site…"
systemctl start "$SERVICO" || falha "Não consegui ligar o serviço $SERVICO. Veja: sudo systemctl status $SERVICO"
sleep 3
if ! systemctl is-active --quiet "$SERVICO"; then
  echo ""
  echo "⚠️  O site não ficou no ar com a versão nova — voltando para a anterior…"
  systemctl stop "$SERVICO" >/dev/null 2>&1 || true
  voltar
  falha "O site voltou ao ar como estava. Veja o motivo com: sudo journalctl -u $SERVICO -n 50"
fi
rm -rf "$ANTERIOR"

diga "✅ Atualizado! ($(git log -1 --format='%h · %s'))"
echo "    Abra o site e recarregue com Ctrl+F5 (no celular, feche e abra o navegador)."
