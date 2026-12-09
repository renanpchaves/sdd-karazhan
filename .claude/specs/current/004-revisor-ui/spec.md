# Spec — 004-revisor-ui

> **Spec fechada com as respostas do usuário em 2026-12-08 e emendada pelo Architect em 2026-12-09** (seção "Emendas de 2026-12-09", no fim), depois de a 003-orca pousar no `main`. Nada da feature foi implementado. O oráculo está em `tests/aceite/` (seção "Oráculo") e as WPs em `tasks.md`.

Arquivos desta spec:
- `spec.md` (este): decisões, WPs, oráculo, respostas, leituras adotadas e emendas.
- `tasks.md`: as WPs no formato do Orchestrator, com as ondas.
- `rascunho-git-manager.md`: rascunho do `agents/git-manager.md` da WP-05, que prova que as emendas 9 a 11 cabem em 250 palavras.
- `principios-ui.md`: princípios do revisor, checklist e critério de bloqueio versus sugestão; vira `references/principios-ui.md`.
- `proposta-agent.md`: o arquivo de papel `agents/uiux-reviewer.md`.
- `fontes.md`: as três skills e as fontes web, com URL.

## Objetivo

Um papel novo, obrigatório sempre que a mudança tocar UI/UX: o **UIUX Reviewer**. Ele revisa a interface renderizada, os estados, o texto da tela, a acessibilidade e a coerência com o sistema do projeto, além do Reviewer de código, que continua revisando correção e requisito. Inclui relatórios e e-mails em HTML, que são a maior parte da interface dos projetos de TI do usuário. Pedido de 2026-12-08.

## Base e pré-condições

- **Base: `main`**, com a 003-orca pousada (merge `358fc65`, spec arquivada em `b53e125`) e a versão 0.2.0. A branch `feat/004-revisor-ui` foi rebaseada sobre esse `main`. Dele a 004 usa: `sdd_modo` (Orca, Maestri ou subagente), `scripts/worktree.sh` (tipos `wp` e `rev`), o ramo Orca do `recrutar.sh` com a tabela `orca.papeis` do `config.json`, `orca.tiers` no `karazhan.json`, `references/orca.md` com o bloco "Retorno no Orca", os roles com a regra neutra de modo e a versão 0.2.0.
- Da 003 valem também: Reviewer de código em Codex; **Git Manager subagente do Orchestrator em Claude tier barato (Haiku), nos três modos e em todo tamanho**, sem aba e sem worktree (terceira rodada da 003); worktrees do Orca no lugar de `.worktrees/` no modo Orca; Maestri congelado até a Fase 4 da migração (só correção, nenhuma feature nova).
- A 003 já deixou o ponto de integração: `orca.papeis["uiux-reviewer"]` = `worker`/`claude`/`capaz`/`uiux-reviewer.md`, com a chave fixada pelo usuário em 2026-12-08 (`decisoes.md`). Hoje o `recrutar.sh uiux-reviewer` no modo Orca sai 2 só porque `agents/uiux-reviewer.md` não existe.
- Hoje os papéis são Orchestrator, Architect, Recon, Builder, Reviewer e Git Manager, com pools `orch|arch|rec|bld|rev|git` no `roster.json`. O Reviewer de código não lê a spec inteira nem sobe a aplicação: ninguém olha a tela.

## Decisões

### D1. Gatilho: quando a mudança é de UI/UX

O Orchestrator decide sobre fatos. Um script novo, `scripts/toca-ui.sh`, imprime `ui: sim|não` e os motivos; o Orchestrator lê a saída, não adivinha. Roda na raiz do repo (cwd).

```
toca-ui.sh [--spec <spec.md>] [--tasks <tasks.md>] [--base <branch>]
ui: sim
motivos: e-mail HTML (MIMEText "html" em envio.py) · ext .j2 (2 arquivos em Possui) · palavra "relatório" na spec
```

Contrato da saída e das fontes (emenda de 2026-12-09, para o oráculo):

- Linha 1: `ui: sim` ou `ui: não`. Linha 2: `motivos: <m1> · <m2> ...`, ou `motivos: nenhum`. Sai 0 nos dois casos; 2 em opção desconhecida, opção sem valor, `--spec`/`--tasks` inexistente ou `--base` que não é ref do git (nada no stdout); `--help` sai 0 com `uso:`.
- Arquivos examinados: os paths da seção Dentro de `--spec` (primeiro token de cada linha `- `, sem crases), os de cada linha `- Possui:` de `--tasks` (separados por vírgula, sem crases, ignorando comentários HTML) e os de `git diff --name-only <base>...HEAD` com `--base`. Sem nenhuma das três opções, os arquivos rastreados (`git ls-files`). Path com glob (`*`) vale pelos arquivos rastreados que casam. O nome do arquivo conta mesmo que ele ainda não exista; o conteúdo só é lido se ele existe.
- Rótulos dos motivos, na ordem dos grupos: `e-mail HTML (<arquivo>)`, `relatório HTML (<arquivo>)`, `ext <.ext>`, `caminho <segmento>/`, `arquivo de sistema <nome>`, `Python de tela (<biblioteca>)`, `palavra "<palavra>" na spec`, `seção ## UI na spec`. Motivo repetido sai uma vez.

Qualquer um destes sinais basta para `ui: sim`:

1. **Relatório e e-mail HTML** (o sinal mais forte, por decisão do usuário). Vale para todo arquivo de código e template em `## Dentro`, nos `Possui` ou no diff:
   - Python que monta e-mail HTML: `MIMEText(` com `"html"`, `set_content(` ou `add_alternative(` com `subtype="html"`, `MIMEMultipart("alternative")`, `text/html`, envio pelo Graph com `contentType` `HTML`, bibliotecas `premailer`, `yagmail`, `redmail`, `mjml`.
   - **Regra de arquivo para as chamadas de e-mail (emenda de 2026-12-09, decisão do usuário):** num arquivo `.py`, basta existir uma chamada de montagem de e-mail (`MIMEText(`, `set_content(`, `add_alternative(` ou `MIMEMultipart(`) e, em qualquer ponto do mesmo arquivo, um marcador de HTML (`"html"` ou `'html'`, `subtype="html"`, `"alternative"`). O script não tenta casar o argumento com a chamada nem conta linhas: três rodadas de revisão da WP-01 mostraram que qualquer distância fixa deixa falso negativo. O falso positivo que sobra custa uma pergunta ao usuário.
   - Python que gera relatório HTML: `.to_html(` (pandas), `jinja2` com template `.html`/`.j2`, escrita de arquivo `.html`, `<table` ou `<html` em string, `weasyprint`, `pdfkit` e `xhtml2pdf` (HTML que vira PDF).
   - Templates e pastas: `.html .htm .j2 .jinja .jinja2 .mjml .eml` e caminhos com `templates/ emails/ email/ relatorios/ relatorio/ reports/ report/`.
2. **Front-end e telas:**
   - Extensões: `.css .scss .sass .less .styl .pcss .jsx .tsx .vue .svelte .astro .mdx .hbs .handlebars .njk .liquid .twig .ejs .pug .erb .razor .cshtml .xib .storyboard .xaml`.
   - Caminhos (segmento do path): `components/ ui/ pages/ views/ layouts/ styles/ theme/ themes/ screens/ widgets/ public/ static/ assets/ fonts/ icons/ locales/ i18n/ messages/`, e `app/` só em projeto com `package.json`.
   - Arquivos: `tailwind.config.* postcss.config.* theme.* tokens.* *.tokens.json DESIGN.md PRODUCT.md *.stories.* .storybook/`.
   - Python de tela: imports de `streamlit`, `gradio`, `dash`, `flet`, `nicegui`, `textual`.
3. **Palavras na spec ou no pedido**, sem diferenciar maiúsculas e acento: tela, página, interface, UI, UX, layout, botão, formulário, campo, modal, diálogo, menu, componente, painel, dashboard, relatório, e-mail, template, estilo, CSS, cor, tema, fonte, tipografia, ícone, responsivo, celular, mobile, acessibilidade, WCAG, leitor de tela, texto da tela, mensagem de erro, copy, onboarding, estado vazio, carregando.
4. **Seção `## UI` na spec** (seção 7 do `principios-ui.md`): presente é `ui: sim`.

Regras:
- `ui: sim` convoca o UIUX Reviewer **sempre**, além do Reviewer de código. O Orchestrator não pode dispensá-lo; só o usuário, com uma linha em `decisoes.md` ("usuário dispensou o UIUX Reviewer: <motivo>").
- Saída de CLI e de log não conta. TUI conta quando usa `textual`.
- Dúvida (só uma palavra solta, sem arquivo de UI): o Orchestrator pergunta ao usuário uma vez, na folha.
- Mudança de backend que muda o que o usuário vê (ordenação, texto de erro vindo da API, colunas de um relatório) conta quando a spec diz que a tela, o relatório ou o e-mail muda. É a regra de revisão de design do GitLab: toda mudança visível, ou que muda o que o leitor de tela anuncia, passa por revisão de design [F39].
- Folha: o papel entra na linha `Terminais:` com o motivo, e a folha continua com sete linhas. Exemplo: `UIUX Reviewer Cenarius (claude/capaz) — ui: sim (e-mail HTML em envio.py, "relatório")`.
- Chamada nominal: prefixo `ui`; `ui` exige `bld`, como `rev`.
- Não muda o tamanho do time: o UIUX Reviewer não é área nem Builder.

### D2. Lugar no ciclo

Três momentos. Só os dois últimos bloqueiam.

**(a) Spec, antes do checkpoint (passo 3): só conselho.** Com `ui: sim`, o Architect escreve a seção `## UI` (campos na seção 7 do `principios-ui.md`). O UIUX Reviewer, como subagente, lê só essa seção e o `DESIGN.md` e devolve `spec-ui: ok` ou `spec-ui: lacunas`, com a lista (estado não previsto, viewport faltando, cliente de e-mail não dito, sem como rodar, copy ambígua). O Architect decide o que incorpora; o checkpoint do usuário não espera `ok`.

**(b) Por WP com UI, depois do Reviewer de código (passo 6): bloqueia.**
1. Builder `ok` → Git Manager commita → integra `feat/NNN-slug`, como hoje.
2. Reviewer de código (Codex) no worktree `rev`. Reprovou: volta ao Builder, e o UIUX Reviewer não roda (revisaria código que vai mudar).
3. Aprovado pelo código: o Git Manager posiciona o worktree `ui` no mesmo commit (`git -C <ui> checkout --detach feat/NNN-slug-WP-NN`), e o UIUX Reviewer revisa.
4. Lane `aprovado` só com os dois `ok`.

**(c) Pouso do andar (passo 7), antes do merge: bloqueia, e só quando `ui: sim`.** Com as WPs de UI em `pronto`, o UIUX Reviewer percorre o caminho inteiro em `feat/NNN-slug`: consistência entre as WPs (mesmo termo, mesmo componente, mesmo estado, o mesmo e-mail nos clientes da spec), que a revisão por WP não vê. Os critérios de bloqueio são os mesmos; achado de outra WP é bloqueio do pouso, não reprovação retroativa. Andar com `ui: não` não tem pouso de UI.

**Worktree.** O UIUX Reviewer tem um worktree próprio, desanexado e único no andar, porque o `rev` é do Codex e é usado em série, e subir servidor ou gerar relatório nele misturaria artefatos com a revisão de código. O Git Manager (subagente Claude, Haiku) cria esse worktree pelo `scripts/worktree.sh`, que ganha o tipo `ui`, com a mesma forma do `rev` (sem WP e sem `--paths`):

```bash
scripts/worktree.sh ui NNN-slug
# modo Orca: orca worktree create --name <repo>-NNN-slug-ui --branch feat/NNN-slug-ui --base-branch feat/NNN-slug --parent-worktree active --setup skip --json, depois git checkout --detach
# modos subagente e Maestri: git worktree add --detach .worktrees/ui feat/NNN-slug (nunca chama o orca)
# em todos: guard-install.sh <worktree> ui - "" e setup.sh, se existir; o caminho sai na primeira linha do stdout
```

Saídas e argumentos como os do `rev`: `worktree.sh ui NNN-slug` com qualquer argumento a mais (inclusive `--paths`) sai 2 sem criar nada.

O Git Manager instala as dependências de front (ou do gerador de relatório) ali, como faz com o `setup.sh`. O UIUX Reviewer não instala nada.

**Recrutamento por modo:**
- **Orca** (principal): worker do ramo Orca do `recrutar.sh`, chamado pela chave da tabela: `recrutar.sh uiux-reviewer <Nome> --dir <worktree ui> --nota <arquivo> --titulo "<NNN WP-NN>"`. Sai com `--agent claude` e o modelo de `orca.tiers["claude/capaz"]` (na máquina do usuário, Opus); nunca `--agent codex`, e `--contingencia-claude` continua saindo 2 (o papel já é Claude). O nome de exibição segue o padrão real da 003: antes do `worker-start`, `orca worktree set --worktree path:<worktree ui> --display-name "<Nome> · UIUX Reviewer" --environment local`; falha aí só avisa no stderr. O `worker-start` não leva `--display-name` (recusa em worktree existente). Para o rótulo sair "UIUX Reviewer" e não a chave, a entrada `uiux-reviewer` de `orca.papeis` ganha `"rotulo": "UIUX Reviewer"`, e o `recrutar.sh` usa o rótulo (ou a chave, sem rótulo) no `--display-name` e no `--task-title`. A nota da WP vai por `delegar.sh` a cada revisão, como a do Reviewer.
- **Subagente:** subagente Claude no `.worktrees/ui`.
- **Maestri** (congelado): o Maestri não ganha o papel. `recrutar.sh uiux-reviewer ...` no modo Maestri sai 2, sem chamar o `maestri`, com uma mensagem que diz que no Maestri o UIUX Reviewer roda como subagente. Num andar Maestri, o UIUX Reviewer roda como subagente da sessão do Orchestrator, e a folha diz isso na primeira linha, como as outras degradações. A tabela de ícone e cor do ramo Maestri não muda.

**O que lê:** a nota da WP (bloco da WP, seção `## UI` literal, `DESIGN.md`, comando para rodar ou para gerar o relatório ou o e-mail, viewports, clientes de e-mail, diretório das capturas), o diff contra a base e os tokens, componentes e templates citados. Não lê a spec inteira nem `decisoes.md`, como o Reviewer.

**Como verifica:** pelo método do `principios-ui.md`, seção 5. Juízo próprio primeiro, depois ferramentas. Com app: sobe o servidor em segundo plano, abre no navegador embutido do Orca ou no Playwright, nos viewports da spec, percorre os estados pelas rotas e fixtures da seção `## UI`, testa teclado, zoom de 200%, reflow a 320 px, `reduced-motion` e axe-core, e para o servidor ao terminar. Relatório e e-mail: gera com os dados de teste da seção `## UI`, abre o HTML a 600 px e a 375 px, em tema escuro simulado e com imagens desligadas, e confere a parte em texto puro (`principios-ui.md`, bloco O). Sem render: `método: só código`, e o que exige render fica como "não verificado"; se a seção `## UI` exige render, o parecer sai `bloqueado`.

**Formato do parecer:** o bloco de retorno do role (`proposta-agent.md`), que resume a seção 9 do `principios-ui.md` (`status`, `evidência` com o método, `defeitos` em linhas `issue (blocking)` e `observações` com até cinco `suggestion (non-blocking)`) [F41]. No modo Orca, o canal é o do `references/orca.md` da 003 (`worker_done` com o bloco fixo).

**Quando reprova:**
- `falha` volta ao Builder com os defeitos anotados no `- Evidência:` da WP (rodada e defeitos).
- Na rodada seguinte, o UIUX Reviewer confere **só o que reprovou**, não a WP inteira de novo.
- Depois de **duas rodadas sem resolver**, a WP não volta ao Builder pela terceira vez: vira entrada em `bloqueios.md` com o usuário como dono, que decide (aceitar, mudar o contrato, trocar o Builder).
- Disputa de gosto (o Builder discorda e o defeito não é B1 a B5) vai direto ao usuário, em `bloqueios.md`.
- Contrato de UI ambíguo: o Architect emenda a seção `## UI`, como nas outras ambiguidades.
- `bloqueado` por falta de render exigido: o Orchestrator abre bloqueio, e o Git Manager ou o usuário resolve o ambiente.

**Oráculo da feature do usuário** (não o desta spec): a parte objetiva vira teste em `tests/aceite/` quando dá: sem violações do axe nas rotas da WP, sem rolagem horizontal nos viewports, estados exigidos presentes; no e-mail, `lang`, `role="presentation"` nas tabelas de layout, `alt` nas imagens e parte em texto puro presente. `toHaveScreenshot` só se a spec pedir [F43]. Quem escreve é o Architect, como os outros oráculos. O UIUX Reviewer cobre o julgamento que o teste não pega.

### D3. Papel, arquivo, prefixo e pool

- Nome do papel: **UIUX Reviewer** (badge, folha, `equipe.md` e o `--display-name` do `orca worktree set`). Chave em `orca.papeis` e argumento do `recrutar.sh`: **`uiux-reviewer`** (fixada pelo usuário em 2026-12-08, na 003). Arquivo: `skills/sdd-karazhan/agents/uiux-reviewer.md`, texto em `proposta-agent.md` (dentro do limite de 250 palavras, citando Orca, Maestri e subagente, como o oráculo da 003 exige de todo role).
- Família e tier: **Claude, `capaz` (Opus)**. Nunca Codex. Não é o mesmo worker do Builder: contexto limpo, `worker-start` próprio. Quem produz continua não aprovando.
- Referências novas: `references/principios-ui.md` e `references/revisao-ui.md` (D1 e D2). O `convocacao.md` ganha só uma linha apontando para `revisao-ui.md`, com corte de prosa equivalente, porque os limites de palavras do `test_docs.sh` continuam.
- Prefixo do `pick-name.sh`: **`ui`**.
- Guarda: papel novo `ui` com a regra do `rev`: todo commit bloqueado, nenhuma escrita pelas ferramentas de edição nem pelo shell no worktree, temporários livres (`guardrails.md`). Cuidado: hoje **qualquer papel que não seja `rev` cai na regra do Builder**. Conferido no código em 2026-12-09, os pontos são:
  - `hooks/pre-commit`, `if [ "$role" = "rev" ]` (e o comentário acima dele);
  - `hooks/path-guard.sh`, `if [ "$(guard_role "$role_file")" = "rev" ]`;
  - `hooks/bash-guard.sh`, em `bloqueia()` (`[ "$role" = "rev" ]`), em `verifica_glob()` (`[ "$role" = "rev" ] && bloqueia 3`) e em `verifica_um()` (`elif [ "$role" != "rev" ]`);
  - `lib/guard.sh`, o comentário de `guard_role` ("qualquer role que não seja rev segue as regras do Builder");
  - `scripts/guard-install.sh`, `case "$role" in bld|rev)` e o `uso:` (hoje recusa `ui`);
  - `references/guardrails.md`, a linha de compatibilidade ("hooks tratam qualquer role que não seja `rev` como Builder") e as listas `role=bld`/`role=rev` de cada hook.
  Sem mudar isso, um `.sdd-role` com `role=ui` e `paths` preenchido deixaria o revisor editar e commitar dentro dos paths. A WP-02 troca cada teste para "`rev` ou `ui`", e as mensagens dizem "UIUX Reviewer" quando o papel é `ui`.
- Nota: `nota.sh ui WP-NN --tasks <tasks.md> --orch <Nome> --git <Nome>` gera a nota do UIUX Reviewer. É a nota `reviewer` com estas linhas antes da linha final `Base:`, nesta ordem:
  ```
  UI: <S>, seção "## UI"
  <seção ## UI literal da spec, do título até antes do próximo "## ", sem as linhas em branco finais>
  DESIGN.md: <raiz do repo>/DESIGN.md        (ou "DESIGN.md: ausente", se o arquivo não existe)
  Capturas: $TMPDIR/sdd-ui/<slug>/WP-NN     ($TMPDIR literal; o revisor expande)
  ```
  A raiz do repo é o diretório acima de `.claude/specs/`, sem resolver links, como os outros caminhos da nota. Spec sem `## UI`: sai 2, sem stdout. O `uso:` passa a listar `builder|reviewer|ui|pouso`.
- Inventário: o `inventario.sh` mapeia pool para papel na linha `conectados:` (`papel["bld"] = "Builder"`...). Com o pool `ui` no `roster.json`, um nome dele em `equipe.md` sairia `Cenarius (, equipe.md)`. A WP-02 acrescenta `papel["ui"] = "UIUX Reviewer"`, e nada mais muda no `inventario.sh`.
- Ícone e cor do Maestri: fora do escopo (Maestri congelado).
- Pool no `roster.json`, chave `ui`: os **Ancestrais**, deuses selvagens de Azeroth, no tema de equilíbrio e harmonia, escolhidos pelo usuário.

```json
"ui": ["cenarius", "aviana", "goldrinn", "ashamane", "ursoc", "aessina", "malorne", "tortolla", "agamaggan", "ohnahra"]
```

Conferido em 2026-12-08 e de novo em 2026-12-09, no `roster.json` do `main`: dez nomes distintos, todos de uma palavra sem hífen, e nenhum aparece, como palavra inteira, em outro pool (`orch`, `arch`, `rec`, `bld`, `rev`, `git`). A 003 não mudou o `roster.json`.

## Princípios em dez linhas

1. Ver o resultado, não a intenção: julgar a tela, o relatório ou o e-mail renderizados nos tamanhos da spec; sem render, dizer `só código`.
2. O contrato vence o gosto: seção `## UI` → `DESIGN.md` e tokens → padrões vizinhos → WCAG 2.2 AA → princípios → skills.
3. Bloqueio só em cinco casos com regra e reprodução: WCAG A/AA, P0/P1, contrato de UI, deriva do sistema do projeto, conteúdo falso ou enganoso.
4. Todo o resto é sugestão, no máximo cinco, rotulada `non-blocking`; nunca reprovar por gosto ou fora do diff.
5. O modo da tela (Operate, Read, Persuade, Experience) decide o que pesa; em Operate e em relatório, familiar é virtude.
6. Estados são parte da entrega: carregando, vazio (com o tipo de vazio), erro com saída, sucesso, desabilitado, conteúdo extremo.
7. Texto da tela: verbo + objeto, mesmo nome no fluxo, erro que diz o que houve e como sair, sem culpa e sem código.
8. Acessibilidade verificada também à mão (teclado, foco, zoom, leitor de tela), porque o automático pega cerca de metade. E-mail tem regras próprias: tabelas de layout, texto puro, tema escuro, imagens desligadas.
9. Anti-template: os tells de IA são sugestão; só bloqueiam quando a spec marca `anti-template: estrito`.
10. Parecer direto: local, regra, o que falhou, por que importa, como reproduzir; um defeito por linha; na nova rodada, só o que reprovou.

## Dentro

Paths que as WPs desta spec vão mudar:

- skills/sdd-karazhan/scripts/toca-ui.sh
- tests/test_toca_ui.sh
- skills/sdd-karazhan/roster.json
- skills/sdd-karazhan/scripts/pick-name.sh
- tests/test_pick_name.sh
- skills/sdd-karazhan/scripts/guard-install.sh
- skills/sdd-karazhan/lib/guard.sh
- skills/sdd-karazhan/hooks/**
- tests/test_guard.sh
- tests/test_bash_guard.sh
- skills/sdd-karazhan/scripts/nota.sh
- tests/test_nota.sh
- skills/sdd-karazhan/scripts/inventario.sh (só o mapa pool → papel da linha `conectados:`)
- tests/test_inventario.sh
- skills/sdd-karazhan/scripts/worktree.sh
- tests/test_worktree_orca.sh
- tests/test_worktrees.sh
- skills/sdd-karazhan/scripts/recrutar.sh
- skills/sdd-karazhan/config.json (só o `rotulo` da entrada `uiux-reviewer` de `orca.papeis`)
- tests/test_recrutar.sh
- skills/sdd-karazhan/agents/uiux-reviewer.md
- skills/sdd-karazhan/agents/git-manager.md (só o worktree `ui`, a limpeza depois do pouso da WP, o caminho completo do `worktree.sh` e a menção aos três modos)
- skills/sdd-karazhan/references/principios-ui.md
- skills/sdd-karazhan/references/revisao-ui.md
- skills/sdd-karazhan/references/guardrails.md
- skills/sdd-karazhan/references/convocacao.md
- skills/sdd-karazhan/references/ciclo.md
- skills/sdd-karazhan/references/recrutamento.md
- skills/sdd-karazhan/references/orca.md
- skills/sdd-karazhan/SKILL.md
- tests/test_docs.sh
- README.md
- CHANGELOG.md
- .claude-plugin/**
- tests/test_manifests.sh
- tests/aceite/test_wp01_toca_ui.py, test_wp02_ui_guarda_nota.py, test_wp03_ui_worktree_recrutar.py, test_wp04_ui_role_refs.py e test_wp05_ui_prosa_versao.py (dono: o Architect)

## Fora

- skills/sdd-karazhan/agents/ (os roles existentes), exceto `agents/git-manager.md` pelos pontos do `## Dentro`
- skills/sdd-karazhan/lib/maestri.sh, skills/sdd-karazhan/scripts/espera.sh e a tabela `maestri` do `config.json` (Maestri congelado); a tabela de ícone e cor do ramo Maestri do `recrutar.sh` também não muda
- skills/sdd-karazhan/scripts/wp-check.sh
- skills/sdd-karazhan/lib/common.sh e skills/sdd-karazhan/lib/orca.sh (o gatilho fica num script próprio; o `worktree.sh` usa o `o_worktree_create` como está)
- skills/sdd-karazhan/scripts/delegar.sh (usado como está)
- tests/aceite/** de outras features
- .worktrees/**

## Regras comuns

- As da 002 e da 003: Bash 3.2, `lib/common.sh`, `usage`/`die`/`need`, `--help` sai 0; nenhum teste roda o `orca` real nem o `maestri` real; texto multilinha para o Orca só por arquivo; toda chamada do Orca com `--environment local`.
- Nenhum teste sobe navegador, servidor ou envia e-mail: o `toca-ui.sh` é testado com repos de fixture; o método de revisão com render é prosa do role, não código da skill.
- Limites do `test_docs.sh` continuam: role ≤ 250 palavras, `SKILL.md` ≤ 400, `convocacao.md` ≤ 1050. O `test_docs.sh` passa a conferir o role novo (arquivo, `## Retorno`, `B1`, `principios-ui.md`, `observações` e a linha que aponta para `references/orca.md`).
- Os oráculos das outras features continuam verdes: o `wp-check.sh WP-NN` roda todo `tests/aceite/test_wp<NN>_*.py`, então a WP-01 desta spec roda também os `test_wp01_*` da 001, 002 e 003, e assim por diante. Em especial, todo role de `agents/` cita Orca, Maestri e subagente e aponta para `references/orca.md` (`test_wp04_roles_orca_md.py`, da 003), e o `git-manager.md` mantém `worktree.sh wp`, `worktree.sh rev` e o `git worktree add` só fora do Orca (`test_wp07_ajustes.py`, da 003).
- Contrato fechado: os casos listados em cada WP são o contrato.

## Aceite

- Cada WP: o comando de aceite dela (seção da WP) sai 0, com o arquivo exato do oráculo desta spec.
- Feature inteira: `python3 -m pytest tests/aceite/test_wp01_toca_ui.py tests/aceite/test_wp02_ui_guarda_nota.py tests/aceite/test_wp03_ui_worktree_recrutar.py tests/aceite/test_wp04_ui_role_refs.py tests/aceite/test_wp05_ui_prosa_versao.py` sai 0, e o pouso roda `tests/aceite/` inteiro (`wp-check.sh --tudo`).
- `bash tests/run.sh` sai 0.

## Oráculo

Um arquivo por WP em `tests/aceite/`, com nome único. Os `test_wp0N_*` da 001, 002 e 003 continuam lá e entram na regressão pelo número. Os desta spec reutilizam o `tests/aceite/orca_falso.py` da 003; nenhum teste chama `orca`, `maestri`, `codex`, navegador, servidor ou rede reais.

- `test_wp01_toca_ui.py`, `test_wp02_ui_guarda_nota.py`, `test_wp03_ui_worktree_recrutar.py`, `test_wp04_ui_role_refs.py` e `test_wp05_ui_prosa_versao.py`.
- Estado em 2026-12-09: todos falham pelo motivo certo (script, chave, role ou texto ainda ausente), salvo os poucos que conferem comportamento que já vale e que precisa continuar valendo. Os números por arquivo estão em `tasks.md`.

## Integração com a 003-orca (pousada)

A 003 pousou no `main` antes da 004 (decisão do usuário). Estado herdado, conferido no código em 2026-12-09:

- **`pick-name.sh`:** a 003 trocou a detecção de modo e lê nomes em uso do `worker-list`; a 004 só acrescenta `ui` ao `case` de prefixos e ao `uso:`.
- **Roles:** o role novo nasce com a regra neutra de modo da 003 (cita Orca, Maestri e subagente) e com a linha que aponta para `references/orca.md`.
- **`recrutar.sh`:** o ramo Orca já aceita qualquer chave de `orca.papeis`, inclusive `uiux-reviewer`; faltam o role e o rótulo. O ramo Maestri só ganha a recusa clara do papel.
- **Worktrees:** o `worktree.sh` da 003 ganha o tipo `ui`, com o nome `<repo>-NNN-slug-ui` no Orca; no modo Orca, nada de `.worktrees/ui`.
- **Git Manager subagente (Claude, Haiku):** cria e posiciona o worktree `ui` e instala as dependências ali, como faz com o `rev`; depois do pouso de cada WP, remove o worktree e a branch dela (emenda 9).
- **Navegador:** no modo Orca, o navegador embutido do Orca é o primeiro meio de render e captura; o Playwright fica como alternativa.
- **Versão:** a 003 levou a 0.2.0; a 004 sobe depois.
- **Numeração:** 004 porque a 003 já existia.

## WPs

Tamanho proposto: Média (três áreas: gatilho e guarda, recrutamento e worktree, documentação), nível 2. O Orchestrator confirma na folha. Ondas em `tasks.md`: WP-01, WP-02 e WP-04 em paralelo; depois WP-03; depois WP-05. Os títulos das WPs são `## WP-NN` porque o `nota.sh` recorta a seção da WP por esse título.

## WP-01 — gatilho `toca-ui.sh`

- Objetivo: script da D1, com `ui: sim|não` na primeira linha e `motivos:` na segunda, nas fontes e com os rótulos do contrato da D1; sai 0 nos dois casos e 2 em argumento inválido.
- Possui: `skills/sdd-karazhan/scripts/toca-ui.sh`, `tests/test_toca_ui.sh`.
- Aceite (um teste por item, em `tests/aceite/test_wp01_toca_ui.py`):
  - Python com `MIMEText(..., "html")` dá `sim`, com "e-mail HTML" nos motivos; `MIMEText(..., "plain")` sozinho não conta;
  - Python com `.to_html(` dá `sim`, com "relatório HTML"; template `.j2` dá `sim`;
  - cada extensão de front e de template, cada caminho e cada arquivo de sistema da D1 dá `sim`;
  - Python com `streamlit` dá `sim`, com "streamlit"; repo só Python sem tela, sem HTML e sem e-mail dá `não`, com `motivos: nenhum`;
  - palavra na spec dá `sim` (sem diferenciar maiúsculas e acento), com "palavra"; seção `## UI` dá `sim`, com "## UI";
  - `--base` lê o diff (`<base>...HEAD`), e só ele: arquivo de UI fora do diff não conta;
  - sem opção, varre o `git ls-files`;
  - `app/` sem `package.json` não conta; com `package.json`, conta;
  - argumento inválido sai 2 sem stdout; `--help` sai 0; `tests/test_toca_ui.sh` existe e passa.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp01_toca_ui.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: nenhuma.

## WP-02 — pool, prefixo, guarda, nota e inventário

- Objetivo: chave `ui` no `roster.json` (D3); `pick-name.sh ui`; papel `ui` com a regra do `rev` em cada ponto listado na D3 (`guard-install.sh`, `lib/guard.sh`, `hooks/pre-commit`, `hooks/path-guard.sh`, `hooks/bash-guard.sh`); `nota.sh ui` no formato da D3; `papel["ui"]` no `inventario.sh`; o papel `ui` em `references/guardrails.md`.
- Possui: `skills/sdd-karazhan/roster.json`, `skills/sdd-karazhan/scripts/pick-name.sh`, `skills/sdd-karazhan/scripts/guard-install.sh`, `skills/sdd-karazhan/lib/guard.sh`, `skills/sdd-karazhan/hooks/**`, `skills/sdd-karazhan/scripts/nota.sh`, `skills/sdd-karazhan/scripts/inventario.sh`, `skills/sdd-karazhan/references/guardrails.md`, `tests/test_pick_name.sh`, `tests/test_guard.sh`, `tests/test_bash_guard.sh`, `tests/test_nota.sh`, `tests/test_inventario.sh`.
- Aceite (em `tests/aceite/test_wp02_ui_guarda_nota.py`):
  - `roster.json` com a chave `ui` e os dez Ancestrais, sem colisão com outro pool; `pick-name.sh ui` sorteia dos dez; prefixo inválido continua saindo 2;
  - `guard-install.sh <wt> ui - ""` sai 0 e grava `role=ui`;
  - com `role=ui` e `paths` preenchido, o `pre-commit` barra todo commit (mesmo com `SDD_GIT_MANAGER=1` e arquivo dentro dos paths), o `path-guard.sh` barra Edit e Write dentro dos paths, e o `bash-guard.sh` barra escrita no worktree e deixa temporários livres (os três casos que hoje cairiam nas regras do Builder);
  - nota `ui` exata (golden) com a seção `## UI`, o `DESIGN.md` (presente e ausente) e o diretório das capturas; spec sem `## UI` sai 2, sem stdout;
  - inventário com um Ancestral em `equipe.md` mostra `(UIUX Reviewer, equipe.md)`;
  - `guardrails.md` cita `role=ui`; os testes de shell da WP passam.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp02_ui_guarda_nota.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: nenhuma.

## WP-03 — worktree e recrutamento no Orca

- Objetivo: `worktree.sh ui NNN-slug` (D2, worktree); papel `uiux-reviewer` no ramo Orca do `recrutar.sh`, com `--agent claude`, tier `claude/capaz` e o rótulo "UIUX Reviewer" (D2, recrutamento); recusa clara no ramo Maestri.
- Possui: `skills/sdd-karazhan/scripts/worktree.sh`, `skills/sdd-karazhan/scripts/recrutar.sh`, `skills/sdd-karazhan/config.json`, `tests/test_worktree_orca.sh`, `tests/test_worktrees.sh`, `tests/test_recrutar.sh`.
- Aceite (em `tests/aceite/test_wp03_ui_worktree_recrutar.py`):
  - argv do `orca worktree create` com `--name <repo>-NNN-slug-ui`, `--branch feat/NNN-slug-ui`, `--base-branch feat/NNN-slug` e `--environment local`; caminho na primeira linha; termina desanexado; `.sdd-role` com `role=ui`; `setup.sh` rodado;
  - modos subagente e Maestri criam `.worktrees/ui` desanexado, com `role=ui`, sem chamar o `orca` nem o `maestri`; `worktree.sh ui NNN-slug --paths <csv>` sai 2 sem criar nada;
  - `recrutar.sh uiux-reviewer <Nome>` no modo Orca: `orca worktree set --worktree path:<dir> --display-name "<Nome> · UIUX Reviewer" --environment local` antes do `worker-start`; `worker-start` com `--agent claude`, sem `--display-name`, com o modelo de `orca.tiers["claude/capaz"]` e `--task-title` com "UIUX Reviewer"; nunca `--agent codex` nem consulta ao `codex`; falha do `worktree set` só avisa;
  - `--contingencia-claude` sai 2 sem subir worker;
  - a spec-file começa pelo role `uiux-reviewer.md` com `<SK>` trocado pelo link e traz o bloco de `references/orca.md`;
  - no modo Maestri, `recrutar.sh uiux-reviewer ...` sai 2 sem chamar o `maestri`, e o stderr diz "subagente";
  - os testes de shell da WP passam.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp03_ui_worktree_recrutar.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: WP-02 (o `worktree.sh ui` chama `guard-install.sh ... ui`) e WP-04 (o role).

## WP-04 — role e referências

- Objetivo: `agents/uiux-reviewer.md` (de `proposta-agent.md`), `references/principios-ui.md` (de `principios-ui.md`, sem o parágrafo de rascunho do topo), `references/revisao-ui.md` (D1 e D2).
- Possui: `skills/sdd-karazhan/agents/uiux-reviewer.md`, `skills/sdd-karazhan/references/principios-ui.md`, `skills/sdd-karazhan/references/revisao-ui.md`.
- Aceite (em `tests/aceite/test_wp04_ui_role_refs.py`):
  - role ≤ 250 palavras, com `## Retorno` (com `observações`), `B1`, `principios-ui.md`, Claude, a regra neutra de modo da 003 (cita Orca, Maestri e subagente) e a linha para `references/orca.md`;
  - `principios-ui.md` com os casos B1 a B5, o bloco O (O1 a O11), a seção 7 com o modelo `## UI` e a seção 9 (parecer), sem o parágrafo de rascunho;
  - `revisao-ui.md` com o gatilho (`toca-ui.sh`), os três momentos (spec só conselho, WP e pouso), o worktree `ui` (`worktree.sh ui`), o recrutamento por modo (`recrutar.sh uiux-reviewer`, subagente, Maestri como subagente), a regra de re-revisão (só o que reprovou; duas rodadas e escala ao usuário) e o pouso só com `ui: sim`.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp04_ui_role_refs.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: nenhuma.

## WP-05 — prosa, folha, limpeza de worktree e versão

- Objetivo: tabela de papéis do `SKILL.md`; uma linha no `convocacao.md` apontando para `revisao-ui.md` (com corte equivalente) no lugar de "só ponto de integração da 004"; passos 3, 5, 6 e 7 do `ciclo.md`; o papel na seção Modo Orca do `recrutamento.md` (sem "ponto de integração da spec 004", com o exemplo `recrutar.sh uiux-reviewer`); uma linha sobre o UIUX Reviewer em `references/orca.md`; a regra de limpeza depois do pouso da WP (emenda 9) em `ciclo.md` e em `agents/git-manager.md`, que também ganha o `worktree.sh ui`, o caminho completo `<SK>/scripts/worktree.sh` no `rev` (emenda 10) e a menção aos três modos (Orca, Maestri, subagente); `test_docs.sh`; README; CHANGELOG; versão.
- Possui: `skills/sdd-karazhan/SKILL.md`, `skills/sdd-karazhan/references/convocacao.md`, `skills/sdd-karazhan/references/ciclo.md`, `skills/sdd-karazhan/references/recrutamento.md`, `skills/sdd-karazhan/references/orca.md`, `skills/sdd-karazhan/agents/git-manager.md`, `tests/test_docs.sh`, `README.md`, `CHANGELOG.md`, `.claude-plugin/**`, `tests/test_manifests.sh`.
- Aceite (em `tests/aceite/test_wp05_ui_prosa_versao.py`):
  - os limites do `test_docs.sh` passam, e ele confere o role novo;
  - `SKILL.md` com a linha do UIUX Reviewer (prefixo `ui`); `convocacao.md` aponta para `revisao-ui.md` e não diz mais "só ponto de integração"; `recrutamento.md` com `recrutar.sh` e `uiux-reviewer`, sem "ponto de integração da spec 004"; `orca.md` cita o UIUX Reviewer;
  - `ciclo.md` cita o worktree `ui` (`worktree.sh ui`), o `toca-ui.sh`, a ordem Reviewer → UIUX Reviewer numa mesma linha e o pouso de UI só com `ui: sim`;
  - limpeza depois do pouso da WP, sem pedir ok: `ciclo.md` e `git-manager.md` trazem `orca worktree rm`, `git merge-base --is-ancestor` e `git branch -D`; a linha "Sem autorização" do `git-manager.md` não lista mais `branch -D` nem `worktree remove`;
  - `git-manager.md` com `<SK>/scripts/worktree.sh rev` e `worktree.sh ui`, ≤ 250 palavras, citando Orca, Maestri e subagente;
  - versão nova nos manifests, maior que 0.2.0 (proposta: 0.3.0; o Orchestrator confirma no pouso), no topo do CHANGELOG com "UIUX Reviewer"; README cita o UIUX Reviewer;
  - `bash tests/run.sh` sai 0.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp05_ui_prosa_versao.py` sai 0 e `bash tests/run.sh` sai 0. Atenção: o `wp-check.sh WP-05` também roda o `test_wp05_prosa_versao.py` da 003, que fixa a versão em 0.2.0 (ver "Perguntas em aberto").
- Depende de: WP-01 a WP-04.

## Respostas do usuário (2026-12-08)

1. **Nome:** "UIUX Reviewer". Prefixo `ui`. Pool: os Ancestrais (deuses selvagens), tema de equilíbrio e harmonia: cenarius, aviana, goldrinn, ashamane, ursoc, aessina, malorne, tortolla, agamaggan, ohnahra. Substitui a proposta dos Guardiões titânicos. Sem colisão com os pools existentes (conferido).
2. **Família:** Claude, tier capaz (Opus). Não é Codex.
3. **Relatório e e-mail HTML** contam como UI, e contam muito: entram no gatilho do `toca-ui.sh` como o primeiro grupo de sinais (D1) e ganham um bloco próprio no checklist (`principios-ui.md`, bloco O).
4. **Re-revisões:** na nova rodada, o revisor confere só o que reprovou; depois de duas rodadas sem resolver, escala para o usuário (D2).
5. **Anti-template:** por padrão, tells de template de IA são sugestão; só bloqueiam quando a spec pede `anti-template: estrito`.
6. **Ícone e cor no Maestri:** fora do escopo; o Maestri está congelado até a Fase 4.
7. **Parecer na fase de spec:** só conselho. Bloqueio só na WP e no pouso.
8. **Pouso de UI:** obrigatório só quando `ui: sim`.

Contexto passado com as respostas: a 003 está aprovada (16c0ee5), com Reviewer de código em Codex, Git Manager passando para Codex, worktrees do Orca no lugar de `.worktrees/`, versão 0.2.0 e Maestri congelado. A 003 pousa primeiro.

## Leituras adotadas

Decorrem das respostas, sem pergunta nova. Se alguma não servir, o usuário corrige no checkpoint:

- **Maestri:** num andar Maestri, o UIUX Reviewer roda como subagente; o modo Maestri não ganha papel novo (resposta 6 e congelamento da 003).
- **Duas rodadas:** a regra de escalar ao usuário depois de duas rodadas vale para as reprovações de UI no lugar da regra "dois erros, Builder novo". O usuário decide se troca o Builder.
- **Reviewer de código depois de uma correção de UI:** como todo commit novo, a correção passa de novo pelo `wp-check.sh --regressao` do Reviewer de código antes de voltar ao UIUX Reviewer.
- **Versão:** 0.3.0, por ser papel novo depois da 0.2.0 da 003.

## Perguntas em aberto

Nenhuma bloqueia as WP-01 a WP-04. Quem decide, e quando:

- O Orchestrator confirma o tamanho (Média) e o nível (2) na folha.
- **Versão versus oráculo da 003: resolvida em 2026-12-09 pelo Orchestrator, opção (a).** O oráculo da 003 passou a aceitar versão >= 0.2.0 e a 004 sobe para a 0.3.0. Texto original da pergunta: O `tests/aceite/test_wp05_prosa_versao.py` da 003 exige `version == "0.2.0"` nos manifests e `0.2.0` no topo do CHANGELOG, e o `wp-check.sh WP-05` desta spec roda esse arquivo (mesmo número). Subir para 0.3.0 reprova a regressão. Caminhos: (a) o usuário autoriza o Architect a emendar esse oráculo da 003 para "versão ≥ 0.2.0, com a 0.2.0 no CHANGELOG", como a 003 fez com o `test_wp04_docs_versao.py` da 002; ou (b) a 004 não sobe a versão. O oráculo desta spec assume (a) e exige versão maior que 0.2.0.

## Emendas de 2026-12-09

Feitas pelo Architect depois de a 003 pousar no `main`, conferindo a spec contra o código. Nenhuma muda as "Respostas do usuário"; a linha "Contexto passado com as respostas" daquela seção ficou como estava e vale com as correções abaixo.

1. **Base:** `main` com a 003 pousada (merge `358fc65`, arquivo `b53e125`), não "a feature da 003". Seção "Base e pré-condições" reescrita.
2. **Git Manager:** subagente do Orchestrator em Claude tier barato (Haiku) nos três modos e em todo tamanho, como decidiu a terceira rodada da 003. Saem "Git Manager passando para Codex" e "Git Manager em Codex".
3. **Nome do worktree no Orca:** `<repo>-NNN-slug-ui` (a convenção real do `worktree.sh` é `<repo>-NNN-slug-<sufixo>`), não `<repo>-NNN-ui`. O `worktree.sh ui` também perde o `--paths`: tem a forma do `rev` (worktree do andar, sem WP), e `--paths` sai 2.
4. **Nome de exibição:** o `worker-start` recusa `--display-name` em worktree existente. O padrão real do `recrutar.sh` é `orca worktree set --worktree path:<dir> --display-name "<Nome> · <Papel>" --environment local` antes do `worker-start`, e a falha só avisa. D2 e WP-03 trocadas.
5. **Testes de shell:** `tests/test_worktree_orca.sh` e `tests/test_worktrees.sh` (não existe `tests/test_worktree.sh`). `## Dentro` e o `Possui` da WP-03 trocados.
6. **Papel no `recrutar.sh`:** o ramo Orca não tem lista fixa; aceita qualquer chave de `orca.papeis`, e a chave do papel novo é `uiux-reviewer`, fixada pelo usuário em 2026-12-08 (`decisoes.md`). O argumento passa a ser `uiux-reviewer`, e o rótulo "UIUX Reviewer" vem de um campo novo, `rotulo`, nessa entrada do `config.json` (que entra no `## Dentro`). A lista `Architect|Builder|Reviewer|Git Manager` é a do ramo Maestri, com ícone e cor: o Maestri não ganha o papel, e `recrutar.sh uiux-reviewer` ali sai 2 dizendo que no Maestri o papel é subagente. `--contingencia-claude` já sai 2 para papel Claude e continua assim.
7. **Guarda:** os pontos onde "não é `rev`" cai na regra do Builder estão listados na D3 e na WP-02: `hooks/pre-commit`, `hooks/path-guard.sh`, três funções do `hooks/bash-guard.sh`, o comentário de `lib/guard.sh`, o `case` e o `uso:` do `guard-install.sh` e a linha de compatibilidade do `guardrails.md`. Achado a mais: o `inventario.sh` mapeia pool para papel e mostraria `Cenarius (, equipe.md)`; entra na WP-02 só com essa linha, e sai do `## Fora`.
8. **Aceite:** os oráculos têm nome único (`test_wp01_toca_ui.py`, `test_wp02_ui_guarda_nota.py`, `test_wp03_ui_worktree_recrutar.py`, `test_wp04_ui_role_refs.py`, `test_wp05_ui_prosa_versao.py`), e cada WP diz o comando exato. Seção "Oráculo" nova. Os títulos das WPs passam de `### WP-NN` para `## WP-NN`, porque o `nota.sh` só acha a seção da WP por esse título.
9. **Limpeza depois do pouso da WP** (decisão do usuário em 2026-12-09), na WP-05: depois do merge da WP em `feat/NNN-slug`, o Git Manager remove o worktree e a branch da WP, por padrão e sem pedir novo ok. No Orca: solta o worker do Builder da WP (`orca orchestration worker-stop` ou `worker-release`), `orca worktree rm`, confere com `git merge-base --is-ancestor <branch-da-WP> feat/NNN-slug` e só então `git branch -D <branch-da-WP>`; nos outros modos, `git worktree remove` no lugar do `orca worktree rm`. Se a conferência falhar, nada é apagado e o Git Manager devolve `bloqueado`. Exceção: o worktree da caracterização (WP-01) segue vivo até a WP seguinte do mesmo módulo pousar, porque as duas usam a mesma branch. Os worktrees do andar (`rev` e `ui`) continuam saindo só no pouso do andar, com o ok do usuário, como hoje. Entra em `references/ciclo.md` e em `agents/git-manager.md`: um rascunho de 249 palavras com essa regra, o `worktree.sh ui`, o caminho completo e os três modos (`rascunho-git-manager.md`, nesta pasta) provou que cabe no limite de 250. Por isso `agents/git-manager.md` sai do `## Fora` só para esses pontos.
10. **Caminho completo no `rev`:** em `agents/git-manager.md`, a chamada vira `<SK>/scripts/worktree.sh rev NNN-slug` (sugestão pendente do Reviewer da 003), junto da emenda 9.
11. **Achado a mais, já quebrado no `main`:** o `test_wp04_roles_orca_md.py` da 003 exige que todo role cite Orca, Maestri e subagente, e o `agents/git-manager.md` atual (depois da WP-07 da 003) não cita "Maestri" nem "subagente" em minúsculas. Hoje esse é o único teste vermelho de `tests/aceite/`. A WP-05 corrige isso junto, e o oráculo da WP-05 confere. O mesmo vale para o role novo: o `proposta-agent.md` ganhou "ou Maestri" (249 palavras).
12. **Nota do UIUX Reviewer:** formato exato na D3 (linhas `UI:`, seção literal, `DESIGN.md:` e `Capturas:` antes de `Base:`), para o oráculo ter um golden.
13. **Contrato do `toca-ui.sh`:** fontes de arquivos, rótulos dos motivos, varredura sem opção (`git ls-files`) e saídas de erro escritos na D1, para o oráculo. Nenhum sinal da lista do usuário mudou.
14. **Ondas:** WP-01, WP-02 e WP-04 em paralelo; WP-03 depois de WP-02 e WP-04; WP-05 por último (`tasks.md`).
13. **Regra de arquivo no gatilho de e-mail (D1), decisão do usuário em 2026-12-09.** A WP-01 foi reprovada três vezes pelo casamento de chamada com argumento em Bash (multilinha, parênteses aninhados, janela de cinco linhas). O usuário escolheu simplificar: chamada de e-mail e marcador de HTML no mesmo arquivo `.py` dão `ui: sim`.
