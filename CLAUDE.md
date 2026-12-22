# FC Imóveis — contexto do projeto (leia antes de mexer)

Sistema da imobiliária **FC Imóveis** (Bragança Paulista/SP), dos corretores
**Cátia e Francisco** (o "FC" do nome — são só esses dois). A dona do projeto
não é programadora: respostas em **português simples**, sem jargão, passo a
passo curto. Decisões técnicas: explicar em 1 frase e seguir.

## O que é

- **SITE PÚBLICO ABERTO desde dez/2026** (pedido da dona; de out a dez/2026
  ficou fechado com a senha do painel). O painel da equipe continua sempre
  com senha (lista EQUIPE em `middleware.ts`). Fechar de novo =
  `FECHADO_NO_CODIGO = true` em `lib/site-fechado.ts` (aí o site todo pede
  a senha e o robots.txt bloqueia o Google; livres só /entrar, feeds, fotos
  e links exclusivos).

- **Painel dos corretores** (`/painel`, protegido por senha única da equipe;
  a raiz `/` é o SITE público): cadastro
  de imóveis em wizard de 8 etapas, fotos com tratamento + marca d'água,
  vídeo, 3 descrições geradas (templates determinísticos ou IA), publicação
  automática nos portais via feeds XML VRSync, gestão de permutas.
- **Permutas** (`/permutas`, público): cliente cadastra o próprio imóvel
  (vai para aprovação da equipe), deck estilo Tinder; no match mútuo abre a
  **chave dourada** (animação). Equipe intermedia; contatos só no dashboard.
- **Cadastro do cliente** (`/permutas/cadastrar`) cobre 3 objetivos:
  Trocar (permuta), Vender e Alugar — venda/locação pula a etapa de troca e
  vai à fila da equipe (sem deck). `objetivoDoImovel()` em lib/constants.ts.
- **Agendar visitas** (`/agendar`, público; `/agenda`, equipe): grade de
  horários em fuso de Brasília (lib/agenda/slots.ts — USE listarDias/conflita,
  não reinvente fuso), slot revalidado no servidor, arquivo .ics
  (lib/agenda/ics.ts). Google Agenda/e-mail entram em **lib/notify.ts**.
- **Bate-papo ao vivo** (widget nas páginas públicas; `/conversas` na equipe):
  ChatThread/ChatMessage, polling leve (sem lib externa), bolinha de não lidas.
- **Mapa da cidade** (`/cidade`): Leaflet + OpenStreetMap (sem chave), pontos
  reais em lib/cidade/pontos.ts. Componente só-cliente (Leaflet usa window).
  Dois mapas: o turístico e, em `#estabelecimentos`, o de "Onde fica cada
  coisa" (components/cidade/mapa-estabelecimentos.tsx).
- **Estabelecimentos e "O que tem perto"**: `lib/cidade/estabelecimentos.ts`
  (lugares reais: planilha Google Maps da dona + relatório de out/2026
  conferido no OSM — é AMOSTRA, não inventário), categorias em
  `lib/cidade/categorias.ts`, regra única em `lib/cidade/perto.ts` (servidor
  e navegador): página do imóvel, prévia da ficha, descrições geradas e
  filtro "Perto de" da busca. Para o público só FAIXAS (até 500 m, 1 km,
  2 km, 3 km, 5 km; Centro em faixas largas) — nunca distância exata. Não
  aparece quando o endereço é OCULTO nem com precisão BAIRRO.
- **Localização dos imóveis** (`lib/geo/`): campos latitude/longitude/
  geoPrecision/geoKey/geocodedAt. Automática ao salvar o endereço (after()
  no PATCH), ao abrir a ficha e, para os antigos, ao iniciar o servidor e a
  cada 6 h (instrumentation.ts). Nominatim (fila única, 1 consulta/s,
  pausa de 10 min se recusar) com Photon de reserva; a rua só vale se bater
  com o bairro/condomínio. Na ficha, a equipe arrasta o marcador (MANUAL,
  vale até o endereço mudar). source=LEAD não é localizado.
- **Lista oficial de bairros (182) e condomínios (91)**: `lib/cidade/bairros.ts`
  e `lib/cidade/condominios.ts` (grafias variantes = apelidos). Sugestões no
  cadastro, nome oficial gravado também no servidor (lib/validation/imovel.ts)
  e o "Onde?" da busca mostra todos. `CONDOMINIO_DESTAQUE` mora em
  condominios.ts (busca-site.ts reexporta).
- **Busca do site** (caixa logo abaixo do banner de `/`): regras em
  `lib/busca-site.ts` (mesma função no servidor e na contagem ao vivo do
  navegador). Desde nov/2026 (pedido da dona) a caixa começa COMPACTA e vai
  se abrindo ao interagir, com duas opções lado a lado em
  `components/site/busca-site.tsx`: a busca com filtros
  (`busca-imoveis.tsx`) e a "Conte como você mora" (`busca-perfil.tsx`) —
  a vitrine de imóveis vem logo em seguida. O banner em vídeo NÃO leva
  logo no meio (pedido dela). Condomínio
  **Jardim das Palmeiras** sempre primeiro, com estrela (é condomínio, o
  principal da imobiliária). Bairro/condomínio de imóvel OCULTO e valor
  "sob consulta" nunca entram na busca.
- **Site público** = página inicial (`/`, arquivos em `app/(publico)/(site)/`,
  liberado no Google; `app/robots.ts` + `app/sitemap.ts`): página do imóvel em
  `/imovel/[id]` só para imóvel ATIVO + "Publicar no site" ligado na
  ficha. **Link exclusivo** (`/exclusivo/[token]`, senha por cliente criada na
  ficha; só o HMAC fica no banco; sem menu, sem acesso ao resto do site).
- **Atividade** (`/atividade`, equipe): registro das visitas às páginas do
  imóvel (link exclusivo identificado pelo nome do cliente; site anônimo):
  tempo com a aba visível, rolagem, cidade aproximada pelo IP (ipwho.is,
  sem chave, falha silenciosa), cliques (WhatsApp, Agendar, fotos, vídeo) e
  seções vistas. Modelos Visit/VisitEvent; rota pública `/api/atividade`
  (abrir/pulso/evento); componente `RastreioAtividade` + marcações
  `data-atividade`/`data-secao` em imovel-detalhes/galeria. Equipe logada
  não conta; recarregar em < 30 min continua a mesma visita. **Nunca**
  guardar IP nem navegador. A lista não atualiza sozinha (decisão da dona).
- Feito para corretores de mais idade: **letras grandes (base 18px), botões
  grandes, pt-BR em toda a UI**. Manter esse padrão em qualquer tela nova.
- **Títulos do site público em padrão comercial** (pedido da dona, nov/2026):
  iniciais maiúsculas ("Imóveis em Destaque", "Mapa da Cidade", "Busca
  Personalizada", "Agendar Visita"), sem emoji e sem nome informal em título
  (ex.: "Onde fica cada coisa" virou "Comércio e Serviços"/"Mapa da Cidade").
  O texto corrido continua simples e acolhedor.
- **Logotipo** = a imagem enviada pela dona, já com fundo transparente e
  cores originais (`public/logo/`: `fc-logo.png` completo, `fc-marca.png`
  só a casa; componente `components/ui/logo.tsx`; ícones `app/icon.png` e
  `app/apple-icon.png`). **Nunca** pôr plaquinha/fundo branco ou creme atrás
  — ela pediu fundo TRANSPARENTE. Nos cabeçalhos verdes vai só a casa,
  direto sobre o verde. Não redesenhar, recolorir nem vetorizar sem pedido dela.
- **Imóvel de cliente (source=LEAD) tem gestão própria** (Permutas → Imóveis
  de clientes): NUNCA operar status/edição pela ficha/wizard do corretor —
  as rotas /api/imoveis bloqueiam source=LEAD de propósito (regressão do bug 1).

## Produção (está NO AR)

- URL: **https://fcbragancaimoveis.com.br** (domínio oficial no Registro.br,
  `@` e `www` → VPS KVM1 da Hostinger, IP 179.199.157.44; troca de domínio já
  feita em nov/2026). O endereço antigo **fcimoveis.duckdns.org** estava com o
  certificado TLS quebrado em nov/2026 (não abre) — se precisar dele de volta,
  rodar `sudo fc-dominio fcbragancaimoveis.com.br` regrava o Caddy com os
  redirecionamentos (= `deploy/dominio.sh`: confere o DNS, põe `www` e os
  endereços antigos redirecionando para o novo, atualiza APP_URL e
  Configurações → Portais).
- **Atalho `fc-dominio` antigo** (out/2026): o servidor ainda tinha o da 1ª
  versão do instalador (só trocava a 1ª linha do Caddy, sem conferir DNS) e
  derrubou o DuckDNS. `deploy/dominio.sh` agora recupera o endereço antigo
  pelo APP_URL e, com `--forcar` antes do DNS chegar, mantém os antigos
  abrindo o site (APP_URL só muda quando o DNS já aponta). Na dúvida rode
  `sudo bash /opt/fc-imoveis/deploy/dominio.sh` (ele regrava o atalho).
- Links antigos `/site` e `/site/imovel/[id]` redirecionam (next.config.ts)
  para `/` e `/imovel/[id]`. Painel: `/painel` (antes era `/`).
- Servidor Ubuntu 22.04; app em `/opt/fc-imoveis` como serviço systemd
  `fc-imoveis` (porta 3000) atrás do **Caddy** (HTTPS automático; no servidor
  atual o Caddy é binário em `/usr/local/bin/caddy` porque o repositório apt
  estava fora do ar). Senha/segredo em `/etc/fc-imoveis.env` (600).
- **Atualizar produção** = commit + push aqui e, no servidor,
  `sudo fc-atualizar` (= `deploy/atualizar.sh`: git pull, npm ci, PARA o
  serviço, migrate, build, inicia — o site fica fora do ar só durante o
  build). Backups diários em `/var/backups/fc-imoveis`.
- **Atalho `fc-atualizar` antigo** (nov/2026): a 1ª versão fazia build →
  migrate com o site no ar. O build lê o banco (o layout público chama
  getSettings ao montar /cidade); quando a versão nova trazia coluna nova
  (ex.: Settings.tradeName), o build quebrava ANTES do migrate e o `next
  build` já tinha apagado a versão antiga → site no ar só com "Application
  error" (chunks 400) e o script parava sem avisar. `deploy/atualizar.sh`
  agora migra ANTES do build (nunca inverter), guarda o `.next` no ar em
  `.next-anterior` e volta sozinho se migrate, build ou o start falharem; o
  atalho se regrava ao rodar. Num servidor com o atalho antigo ou já
  quebrado: `sudo git -C /opt/fc-imoveis pull --ff-only origin <branch>` e
  depois `sudo bash /opt/fc-imoveis/deploy/atualizar.sh` uma vez.
- **Node 24** (LTS, suporte até abr/2028) desde dez/2026: o Node 20 do
  instalador original parou de receber correções em abr/2026.
  `deploy/atualizar.sh` troca sozinho (NodeSource) quando o do servidor é
  mais antigo — `NODE_ALVO`, igual em `deploy/instalar.sh`. Os avisos
  "high" que sobram no `npm audit` são da ferramenta de linha de comando do
  Prisma (só somem no Prisma 7, que não usamos); os do Next.js saem com a
  última 15.5.x.
- Instalador completo e idempotente: `deploy/instalar.sh` (guia em
  `deploy/LEIA-ME.md`). `deploy/fc.sh` = atalho zero-decisões.
- O repositório é **PÚBLICO**: nunca commitar senhas, chaves ou dados reais.

## Stack e regras que já quebraram a cara (não repetir)

- Next.js 15 App Router + React 19 + TS; `params`/`searchParams` são
  **Promises** (sempre `await`).
- Tailwind **v4 CSS-first**: tokens em `@theme` no `app/globals.css`
  (`--color-brand-*` verde, `--color-gold-*` dourado). **Nunca** montar
  classe dinâmica (`bg-${x}`). Trocar o tema = trocar os tokens desse
  arquivo (a dona pretende pedir isso).
- Prisma **6** e TypeScript **5 pinados** (não subir para Prisma 7 / TS 7).
  SQLite com WAL + busy_timeout; enums como constantes TS em
  `lib/constants.ts` (tokens pt-BR). Dinheiro em **reais inteiros** (Int).
- `prisma migrate` em produção só com o serviço parado (SQLite trava).
- Fotos: sharp a partir do **original** preservado; servidas por
  `/api/arquivos/...` (nunca `public/`). Vídeo: PUT raw stream (nunca
  formData). Imóveis de clientes (source=LEAD) **nunca** entram nos feeds.
- **Privacidade de endereço (regra da casa)**: público só vê cidade/bairro;
  rua/número/CEP jamais em página pública ou feed (displayAddress). A
  **coordenada do imóvel** também: nunca em prop de componente "use client"
  público, HTML, API pública ou feed — calcule as faixas no servidor (ou
  mande só as faixas, como o ItemBusca).
  Conferir vazamento SEMPRE no build de produção (`next build` +
  `next start`): em `next dev` o React manda as props dos componentes de
  servidor ao navegador (depuração) e parece vazamento sem ser.
- Descrições por IA: `client.messages.parse()` com modelo
  **claude-opus-5-5** + zodOutputFormat; qualquer erro → fallback silencioso
  para os templates. Chave fica em Settings (mascarada no GET).
- Branch de trabalho e padrão do repositório: `claude/happy-meitner-2lkcyr`
  (o repositório nasceu vazio; essa é a branch principal).

## Pendências conhecidas

- **Próxima sessão**: ver `PROXIMA-SESSAO.md` (lugares do relatório que
  ficaram sem posição — a dona pode mandar as coordenadas do Google Maps —
  e ideias para depois).
- Cadastrar os feeds nos painéis dos portais (Canal Pro, Chaves na Mão,
  Imovelweb) — já com o domínio oficial fcbragancaimoveis.com.br.
- Conferir/recuperar o endereço antigo fcimoveis.duckdns.org (certificado
  quebrado em nov/2026 — ver seção Produção).
- Possíveis próximos passos já previstos: login por corretor, site público
  completo, avisos WhatsApp/e-mail, Termos de Uso/LGPD da página de permutas.
