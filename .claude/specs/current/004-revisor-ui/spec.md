# Spec — 004-revisor-ui

> **Spec fechada com as respostas do usuário em 2026-12-08.** Ele respondeu às oito perguntas do rascunho (seção "Respostas do usuário", no fim). Nada foi implementado. A 004 assume a 003-orca pousada antes dela (aprovada no commit 16c0ee5 da branch `renanpchaves/karazhan-orca`). O oráculo `tests/aceite/test_wp*_*.py` é o próximo passo, do Architect.

Arquivos desta spec:
- `spec.md` (este): decisões, WPs, respostas e leituras adotadas.
- `principios-ui.md`: princípios do revisor, checklist e critério de bloqueio versus sugestão; vira `references/principios-ui.md`.
- `proposta-agent.md`: o arquivo de papel `agents/uiux-reviewer.md`.
- `fontes.md`: as três skills e as fontes web, com URL.

## Objetivo

Um papel novo, obrigatório sempre que a mudança tocar UI/UX: o **UIUX Reviewer**. Ele revisa a interface renderizada, os estados, o texto da tela, a acessibilidade e a coerência com o sistema do projeto, além do Reviewer de código, que continua revisando correção e requisito. Inclui relatórios e e-mails em HTML, que são a maior parte da interface dos projetos de TI do usuário. Pedido de 2026-12-08.

## Base e pré-condições

- **Base: a feature da 003 depois do pouso dela, não `main`.** A 003 é empilhada na `feat/002-licoes-em-script` e traz o que a 004 usa: `sdd_modo` (Orca, Maestri ou subagente), `scripts/worktree.sh`, o ramo Orca do `recrutar.sh`, `orca.tiers` no `karazhan.json`, `references/orca.md` com o bloco "Retorno no Orca", os roles com a regra neutra de modo e a versão 0.2.0.
- Da 003 valem também: Reviewer de código em Codex, Git Manager passando para Codex, worktrees do Orca no lugar de `.worktrees/` no modo Orca, e o Maestri congelado até a Fase 4 da migração (só correção, nenhuma feature nova).
- Hoje os papéis são Orchestrator, Architect, Recon, Builder, Reviewer e Git Manager, com pools `orch|arch|rec|bld|rev|git` no `roster.json`. O Reviewer de código não lê a spec inteira nem sobe a aplicação: ninguém olha a tela.

## Decisões

### D1. Gatilho: quando a mudança é de UI/UX

O Orchestrator decide sobre fatos. Um script novo, `scripts/toca-ui.sh`, imprime `ui: sim|não` e os motivos; o Orchestrator lê a saída, não adivinha.

```
toca-ui.sh [--spec <spec.md>] [--tasks <tasks.md>] [--base <branch>]
ui: sim
motivos: e-mail HTML (MIMEText "html" em envio.py) · ext .j2 (2 arquivos em Possui) · palavra "relatório" na spec
```

Qualquer um destes sinais basta para `ui: sim`:

1. **Relatório e e-mail HTML** (o sinal mais forte, por decisão do usuário). Vale para todo arquivo de código e template em `## Dentro`, nos `Possui` ou no diff:
   - Python que monta e-mail HTML: `MIMEText(` com `"html"`, `set_content(` ou `add_alternative(` com `subtype="html"`, `MIMEMultipart("alternative")`, `text/html`, envio pelo Graph com `contentType` `HTML`, bibliotecas `premailer`, `yagmail`, `redmail`, `mjml`.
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

**Worktree.** O UIUX Reviewer tem um worktree próprio, desanexado e único no andar, porque o `rev` é do Codex e é usado em série, e subir servidor ou gerar relatório nele misturaria artefatos com a revisão de código. O Git Manager cria esse worktree pelo `scripts/worktree.sh` da 003, que ganha o tipo `ui`:

```bash
scripts/worktree.sh ui NNN-slug --paths <csv>
# modo Orca: orca worktree create --name <repo>-NNN-ui --branch feat/NNN-slug-ui --base-branch feat/NNN-slug --parent-worktree active --setup skip --json, depois git checkout --detach
# modo subagente: git worktree add --detach .worktrees/ui feat/NNN-slug
# nos dois: guard-install.sh <worktree> ui ... e setup.sh, se existir
```

O Git Manager instala as dependências de front (ou do gerador de relatório) ali, como faz com o `setup.sh`. O UIUX Reviewer não instala nada.

**Recrutamento por modo:**
- **Orca** (principal): worker do `recrutar.sh`, ramo Orca da 003, com `--agent claude`, tier `claude/capaz` (o modelo vem de `orca.tiers`; na máquina do usuário, Opus), `--display-name "<Nome> · UIUX Reviewer"` e `--worktree path:<worktree ui>`. A nota da WP vai por `delegar.sh` a cada revisão, como a do Reviewer.
- **Subagente:** subagente Claude no `.worktrees/ui`.
- **Maestri** (congelado): nenhuma mudança no modo Maestri. Num andar Maestri, o UIUX Reviewer roda como subagente da sessão do Orchestrator, e a folha diz isso na primeira linha, como as outras degradações.

**O que lê:** a nota da WP (bloco da WP, seção `## UI` literal, `DESIGN.md`, comando para rodar ou para gerar o relatório ou o e-mail, viewports, clientes de e-mail, diretório das capturas), o diff contra a base e os tokens, componentes e templates citados. Não lê a spec inteira nem `decisoes.md`, como o Reviewer.

**Como verifica:** pelo método do `principios-ui.md`, seção 5. Juízo próprio primeiro, depois ferramentas. Com app: sobe o servidor em segundo plano, abre no navegador embutido do Orca ou no Playwright, nos viewports da spec, percorre os estados pelas rotas e fixtures da seção `## UI`, testa teclado, zoom de 200%, reflow a 320 px, `reduced-motion` e axe-core, e para o servidor ao terminar. Relatório e e-mail: gera com os dados de teste da seção `## UI`, abre o HTML a 600 px e a 375 px, em tema escuro simulado e com imagens desligadas, e confere a parte em texto puro (`principios-ui.md`, bloco O). Sem render: `método: só código`, e o que exige render fica como "não verificado"; se a seção `## UI` exige render, o parecer sai `bloqueado`.

**Formato do parecer:** o bloco de retorno da seção 9 do `principios-ui.md` (`status`, `evidência` com o método, `defeitos` em linhas `issue (blocking)` e `observações` com até cinco `suggestion (non-blocking)`) [F41]. No modo Orca, o canal é o do `references/orca.md` da 003 (`worker_done` com o bloco fixo).

**Quando reprova:**
- `falha` volta ao Builder com os defeitos anotados no `- Evidência:` da WP (rodada e defeitos).
- Na rodada seguinte, o UIUX Reviewer confere **só o que reprovou**, não a WP inteira de novo.
- Depois de **duas rodadas sem resolver**, a WP não volta ao Builder pela terceira vez: vira entrada em `bloqueios.md` com o usuário como dono, que decide (aceitar, mudar o contrato, trocar o Builder).
- Disputa de gosto (o Builder discorda e o defeito não é B1 a B5) vai direto ao usuário, em `bloqueios.md`.
- Contrato de UI ambíguo: o Architect emenda a seção `## UI`, como nas outras ambiguidades.
- `bloqueado` por falta de render exigido: o Orchestrator abre bloqueio, e o Git Manager ou o usuário resolve o ambiente.

**Oráculo:** a parte objetiva vira teste em `tests/aceite/` quando dá: sem violações do axe nas rotas da WP, sem rolagem horizontal nos viewports, estados exigidos presentes; no e-mail, `lang`, `role="presentation"` nas tabelas de layout, `alt` nas imagens e parte em texto puro presente. `toHaveScreenshot` só se a spec pedir [F43]. Quem escreve é o Architect, como os outros oráculos. O UIUX Reviewer cobre o julgamento que o teste não pega.

### D3. Papel, arquivo, prefixo e pool

- Nome do papel: **UIUX Reviewer** (badge e `--display-name`). Arquivo: `skills/sdd-karazhan/agents/uiux-reviewer.md`, texto em `proposta-agent.md` (dentro do limite de 250 palavras).
- Família e tier: **Claude, `capaz` (Opus)**. Nunca Codex. Não é o mesmo worker do Builder: contexto limpo, `worker-start` próprio. Quem produz continua não aprovando.
- Referências novas: `references/principios-ui.md` e `references/revisao-ui.md` (D1 e D2). O `convocacao.md` ganha só uma linha apontando para `revisao-ui.md`, com corte de prosa equivalente, porque os limites de palavras do `test_docs.sh` continuam.
- Prefixo do `pick-name.sh`: **`ui`**.
- Guarda: papel novo `ui` com a regra do `rev`: todo commit bloqueado, nenhuma escrita pelas ferramentas de edição nem pelo shell no worktree, temporários livres (`guardrails.md`). Cuidado: hoje o `pre-commit`, o `path-guard.sh`, o `bash-guard.sh` e o `lib/guard.sh` tratam **qualquer papel que não seja `rev` como Builder**. Sem mudar isso, um `.sdd-role` com `role=ui` deixaria o revisor editar e commitar dentro dos paths. A WP-02 troca o teste para "`rev` ou `ui`".
- Nota: `nota.sh ui WP-NN ...` gera a nota do UIUX Reviewer: a do Reviewer mais a seção `## UI` literal, o `DESIGN.md` e o diretório das capturas.
- Ícone e cor do Maestri: fora do escopo (Maestri congelado).
- Pool no `roster.json`, chave `ui`: os **Ancestrais**, deuses selvagens de Azeroth, no tema de equilíbrio e harmonia, escolhidos pelo usuário.

```json
"ui": ["cenarius", "aviana", "goldrinn", "ashamane", "ursoc", "aessina", "malorne", "tortolla", "agamaggan", "ohnahra"]
```

Conferido em 2026-12-08: dez nomes distintos, todos de uma palavra sem hífen, e nenhum aparece, como palavra inteira, em outro pool do `roster.json` (`orch`, `arch`, `rec`, `bld`, `rev`, `git`). A 003 não muda o `roster.json`.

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
- skills/sdd-karazhan/scripts/worktree.sh
- tests/test_worktree.sh
- skills/sdd-karazhan/scripts/recrutar.sh
- tests/test_recrutar.sh
- skills/sdd-karazhan/agents/uiux-reviewer.md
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

## Fora

- skills/sdd-karazhan/agents/ (os roles existentes)
- skills/sdd-karazhan/lib/maestri.sh, skills/sdd-karazhan/scripts/espera.sh e a tabela `maestri` do `config.json` (Maestri congelado)
- skills/sdd-karazhan/scripts/wp-check.sh
- skills/sdd-karazhan/scripts/inventario.sh e skills/sdd-karazhan/lib/common.sh (o gatilho fica num script próprio)
- skills/sdd-karazhan/scripts/delegar.sh (usado como está)
- tests/aceite/** de outras features
- .worktrees/**

## Regras comuns

- As da 002 e da 003: Bash 3.2, `lib/common.sh`, `usage`/`die`/`need`, `--help` sai 0; nenhum teste roda o `orca` real nem o `maestri` real; texto multilinha para o Orca só por arquivo; toda chamada do Orca com `--environment local`.
- Nenhum teste sobe navegador, servidor ou envia e-mail: o `toca-ui.sh` é testado com repos de fixture; o método de revisão com render é prosa do role, não código da skill.
- Limites do `test_docs.sh` continuam: role ≤ 250 palavras, `SKILL.md` ≤ 400, `convocacao.md` ≤ 1050. O `test_docs.sh` passa a conferir o role novo (arquivo, `## Retorno`, `B1`, `principios-ui.md`, `observações` e a linha que aponta para `references/orca.md`).
- Contrato fechado: os casos listados em cada WP são o contrato.

## Aceite

- `python3 -m pytest tests/aceite/test_wp0{1,2,3,4,5}_*.py` sai 0.
- `bash tests/run.sh` sai 0.

## WPs

Tamanho proposto: Média (três áreas: gatilho e guarda, recrutamento e worktree, documentação), nível 2. O Orchestrator confirma na folha.

### WP-01 — gatilho `toca-ui.sh`

- Objetivo: script da D1, com `ui: sim|não` na primeira linha e `motivos:` na segunda; sai 0 nos dois casos e 2 em argumento inválido.
- Possui: `skills/sdd-karazhan/scripts/toca-ui.sh`, `tests/test_toca_ui.sh`.
- Aceite (um teste por item):
  - Python com `MIMEText(..., "html")` dá `sim`, com "e-mail HTML" nos motivos;
  - Python com `.to_html(` ou template `.j2` dá `sim`, com "relatório HTML";
  - cada extensão de front, cada caminho e cada arquivo de sistema dá `sim`;
  - Python com `streamlit` dá `sim`; repo só Python sem tela, sem HTML e sem e-mail dá `não`;
  - palavra na spec dá `sim`; seção `## UI` dá `sim`;
  - `--base` lê o diff;
  - `app/` sem `package.json` não conta;
  - `--help` sai 0; `run.sh` sai 0.
- Depende de: nenhuma.

### WP-02 — pool, prefixo, guarda e nota

- Objetivo: chave `ui` no `roster.json` (D3); `pick-name.sh ui`; papel `ui` no `guard-install.sh`, no `lib/guard.sh` e nos hooks com a regra do `rev`; `nota.sh ui` com a seção `## UI` literal; a linha do papel `ui` em `references/guardrails.md`.
- Possui: `roster.json`, `pick-name.sh`, `guard-install.sh`, `lib/guard.sh`, `hooks/**`, `nota.sh`, `references/guardrails.md` e os testes deles.
- Aceite:
  - `pick-name.sh ui` sorteia dos dez Ancestrais; prefixo inválido continua saindo 2;
  - com `role=ui`, o `pre-commit` barra todo commit, o `path-guard.sh` barra Edit e Write, e o `bash-guard.sh` barra escrita no worktree e deixa temporários livres (os três casos que hoje cairiam nas regras do Builder);
  - nota `ui` exata (golden) com a seção `## UI` e o diretório das capturas;
  - `run.sh` sai 0.
- Depende de: nenhuma.

### WP-03 — worktree e recrutamento no Orca

- Objetivo: `worktree.sh ui NNN-slug` (D2, worktree); papel `UIUX Reviewer` no ramo Orca do `recrutar.sh`, com `--agent claude` e tier `claude/capaz`.
- Possui: `skills/sdd-karazhan/scripts/worktree.sh`, `skills/sdd-karazhan/scripts/recrutar.sh`, `tests/test_worktree.sh`, `tests/test_recrutar.sh`.
- Aceite:
  - argv do `orca worktree create` com `--name <repo>-NNN-ui`, `--branch feat/NNN-slug-ui`, `--base-branch feat/NNN-slug` e `--environment local`; termina desanexado; `guard-install.sh` com `ui`;
  - modo subagente cria `.worktrees/ui` desanexado; modo Maestri não chama o `orca` nem muda nada no Maestri;
  - `recrutar.sh "UIUX Reviewer"` no modo Orca sai com `--agent claude`, `--display-name "<Nome> · UIUX Reviewer"` e o modelo de `orca.tiers["claude/capaz"]`; nunca `--agent codex`;
  - a spec-file começa pelo role `uiux-reviewer.md` com `<SK>` trocado e traz o bloco de `references/orca.md`;
  - `run.sh` sai 0.
- Depende de: a 003 pousada (`worktree.sh`, ramo Orca do `recrutar.sh`, `orca.tiers`) e WP-04 (o role).

### WP-04 — role e referências

- Objetivo: `agents/uiux-reviewer.md` (de `proposta-agent.md`), `references/principios-ui.md` (de `principios-ui.md`, sem a introdução de rascunho), `references/revisao-ui.md` (D1 e D2).
- Possui: os três arquivos.
- Aceite:
  - role ≤ 250 palavras, com `## Retorno`, a regra neutra de modo da 003 e a linha para `references/orca.md`;
  - `principios-ui.md` com os casos B1 a B5, o bloco O (e-mail e relatório) e a seção `## UI`;
  - `revisao-ui.md` com o gatilho, os três momentos, a regra de re-revisão (só o que reprovou; duas rodadas e escala ao usuário) e o pouso só com `ui: sim`.
- Depende de: nenhuma.

### WP-05 — prosa, folha e versão

- Objetivo: tabela de papéis do `SKILL.md`; uma linha no `convocacao.md` (com corte equivalente); passos 3, 5, 6 e 7 do `ciclo.md`; o papel na seção Modo Orca do `recrutamento.md`; uma linha sobre o UIUX Reviewer em `references/orca.md`; `test_docs.sh`; README; CHANGELOG; versão.
- Possui: os arquivos de documentação, `tests/test_docs.sh`, manifests.
- Aceite:
  - os limites do `test_docs.sh` passam;
  - `ciclo.md` cita o worktree `ui`, o `toca-ui.sh`, a ordem Reviewer → UIUX Reviewer e o pouso só com `ui: sim`;
  - versão nova nos manifests (proposta: 0.3.0, depois da 0.2.0 da 003; o Orchestrator confirma no pouso);
  - `run.sh` sai 0.
- Depende de: WP-01 a WP-04.

## Integração com a 003-orca

A 003 pousa primeiro (decisão do usuário). A 004 assume o estado dela:

- **`pick-name.sh`:** a 003 troca a detecção de modo e lê nomes em uso do `worker-list`; a 004 só acrescenta `ui` ao `case` de prefixos.
- **Roles:** o role novo nasce com a regra neutra de modo da 003 e com a linha que aponta para `references/orca.md`.
- **`recrutar.sh`:** só o ramo Orca ganha o papel novo. O ramo Maestri não muda.
- **Worktrees:** o `worktree.sh` da 003 ganha o tipo `ui`; no modo Orca, nada de `.worktrees/ui`.
- **Git Manager em Codex:** cria e posiciona o worktree `ui` e instala as dependências ali, como faz com o `rev`.
- **Navegador:** no modo Orca, o navegador embutido do Orca é o primeiro meio de render e captura; o Playwright fica como alternativa.
- **Versão:** a 003 leva a 0.2.0; a 004 sobe depois.
- **Numeração:** 004 porque a 003 já existia.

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

Nenhuma bloqueia a spec. Quem decide, e quando:

- O Orchestrator confirma o tamanho (Média) e o nível (2) na folha.
- O Architect escreve o oráculo das WP-01 a WP-05.
