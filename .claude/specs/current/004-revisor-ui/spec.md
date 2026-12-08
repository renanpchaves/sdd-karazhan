# Spec — 004-revisor-ui

Rascunho de 2026-12-08 para o usuário aprovar. Nada foi implementado: esta pasta só tem a spec e os arquivos de apoio. Número 004 porque a 003 (`003-orca`) está sendo escrita em paralelo no worktree `karazhan-orca`.

Arquivos desta spec:
- `spec.md` (este): decisões, WPs e perguntas.
- `principios-ui.md`: princípios do revisor, checklist e critério de bloqueio versus sugestão; vira `references/principios-ui.md`.
- `proposta-agent.md`: o arquivo de papel proposto.
- `fontes.md`: as três skills e as 43 fontes web, com URL.

## Objetivo

Um papel novo, obrigatório sempre que a mudança tocar UI/UX: o revisor de UI/UX (nome recomendado **Design Reviewer**; pergunta 1). Ele revisa a interface renderizada, os estados, o texto da tela, a acessibilidade e a coerência com o sistema do projeto, em paralelo ao Reviewer de código, que continua revisando correção e requisito. Pedido do usuário de 2026-12-08.

## Contexto

- Hoje os papéis são Orchestrator, Architect, Recon, Builder, Reviewer e Git Manager (`skills/sdd-karazhan/agents/*.md`), com pools `orch|arch|rec|bld|rev|git` no `roster.json`.
- O Reviewer de código não lê a spec inteira nem sobe a aplicação (`agents/reviewer.md`): ninguém hoje olha a tela.
- Os princípios saem de três skills instaladas (impeccable 4.9.0, design-taste-frontend e frontend-design 1.1.1) e de pesquisa web (WCAG 2.2, NN/g, GOV.UK, Baymard, Material, Apple, revisão de design do GitLab). Resumo na seção "Princípios em dez linhas"; tudo em `principios-ui.md`.

## Decisões propostas

### D1. Gatilho: quando a mudança é de UI/UX

O Orchestrator decide sobre fatos, como no resto da convocação. Um script novo, `scripts/toca-ui.sh`, imprime `ui: sim|não` e os motivos. O Orchestrator lê a saída, não adivinha.

```
toca-ui.sh [--spec <spec.md>] [--tasks <tasks.md>] [--base <branch>]
ui: sim
motivos: ext .tsx (4 arquivos em Possui) · path components/ · palavra "formulário" na spec
```

Sinais, em três grupos. Qualquer um basta para `ui: sim`:

1. **Arquivos** (no `## Dentro` da spec, nos `Possui` do `tasks.md` e, com `--base`, no diff):
   - Extensões: `.html .htm .css .scss .sass .less .styl .pcss .jsx .tsx .vue .svelte .astro .mdx .hbs .handlebars .njk .liquid .twig .jinja .jinja2 .j2 .ejs .pug .erb .razor .cshtml .xib .storyboard .xaml`.
   - Caminhos (segmento do path): `components/ ui/ pages/ views/ templates/ layouts/ styles/ theme/ themes/ screens/ widgets/ emails/ email/ public/ static/ assets/ fonts/ icons/ locales/ i18n/ messages/ app/` (este só em projeto web com `package.json`).
   - Arquivos: `tailwind.config.* postcss.config.* theme.* tokens.* *.tokens.json DESIGN.md PRODUCT.md *.stories.* .storybook/`.
   - Python que gera tela: arquivo que importa `streamlit`, `gradio`, `dash`, `flet`, `nicegui`, `textual`, `jinja2` com template HTML, ou que escreve HTML de relatório ou de e-mail. Os projetos de TI do usuário geram muito relatório e e-mail HTML (pergunta 3).
2. **Palavras na spec ou no pedido** (sem diferenciar maiúsculas e acento): tela, página, interface, UI, UX, layout, botão, formulário, campo, modal, diálogo, menu, componente, painel, dashboard, relatório HTML, e-mail HTML, estilo, CSS, cor, tema, fonte, tipografia, ícone, responsivo, celular, mobile, acessibilidade, WCAG, leitor de tela, texto da tela, mensagem de erro, copy, onboarding, estado vazio, carregando.
3. **Componentes declarados** na seção `## UI` da spec (seção 7 do `principios-ui.md`). Seção `## UI` presente é `ui: sim`.

Regras:
- `ui: sim` convoca o revisor de UI/UX **sempre**, além do Reviewer de código. O Orchestrator não pode dispensá-lo; só o usuário, com linha em `decisoes.md` ("usuário dispensou o revisor de UI: <motivo>").
- `ui: não` com dúvida (só uma palavra solta, sem arquivo de UI): o Orchestrator pergunta ao usuário uma vez, na folha.
- Mudança só de backend que muda o que a tela mostra (ordenação, texto de erro vindo da API, tempo de resposta) conta como UI quando a spec diz que o usuário vê a diferença. É a regra do GitLab: revisão de design em toda mudança visível ou que muda o que o leitor de tela anuncia [F39].
- Folha: o papel entra na linha `Terminais:` com o motivo, e a folha continua com sete linhas. Exemplo: `Design Reviewer Algalon (claude/capaz) — ui: sim (.tsx, components/, "formulário")`.
- Chamada nominal: prefixo `ui`; `ui` exige `bld`, como `rev`.
- Não muda o tamanho do time: o revisor de UI não é área nem Builder.

### D2. Lugar no ciclo

Três momentos, do mais barato ao mais caro.

**(a) Spec, antes do checkpoint (passo 3).** Com `ui: sim`, o Architect escreve a seção `## UI` (campos na seção 7 do `principios-ui.md`). O revisor de UI, como subagente, lê só essa seção e o `DESIGN.md`, e devolve `spec-ui: ok` ou `spec-ui: lacunas` com a lista (estado não previsto, viewport faltando, sem como rodar, copy ambígua). O Architect incorpora antes de o usuário aprovar. Não é veto: o usuário decide no checkpoint.

**(b) Por WP com UI, depois do Reviewer de código (passo 6).** Sequência:
1. Builder `ok` → Git Manager commita → integra `feat/NNN-slug` (como hoje).
2. Reviewer de código no `.worktrees/rev`. Reprovou: volta ao Builder; o revisor de UI não roda (seria revisão de código que vai mudar).
3. Aprovado pelo código: o Git Manager posiciona `.worktrees/ui` no mesmo commit (`git -C .worktrees/ui checkout --detach feat/NNN-slug-WP-NN`), e o revisor de UI revisa.
4. Lane `aprovado` só com os dois `ok`.

O worktree `.worktrees/ui` é desanexado, único no andar, com guarda de papel novo `ui` (todo commit bloqueado, igual ao `rev`), e o Git Manager roda nele o `setup.sh` e a instalação de dependências do front (o revisor sobe o app ali). Worktree próprio porque o `rev` é do Codex, em série, e subir um servidor de desenvolvimento nele misturaria artefatos com a revisão de código.

O revisor de UI **lê**: a nota `tasks-<Nome>` (bloco da WP, seção `## UI` literal, `DESIGN.md`, comando para rodar, viewports, diretório das capturas), o diff contra a base e os tokens e componentes citados. Não lê a spec inteira nem `decisoes.md`, como o Reviewer.

**Verifica** pelo método do `principios-ui.md` seção 5: juízo próprio primeiro, depois ferramentas. Com app: sobe o servidor em segundo plano, Playwright nos viewports da spec, estados pelas rotas e fixtures da seção `## UI`, teclado, zoom de 200% e reflow a 320 px, `reduced-motion`, axe-core, e para o servidor ao terminar. Sem app: `método: só código`, e o que exige render fica como "não verificado"; se a seção `## UI` exige render, o parecer sai `bloqueado`.

**(c) Pouso do andar (passo 7), antes do merge em main.** Com todas as WPs de UI em `pronto`, o revisor de UI percorre o caminho inteiro em `feat/NNN-slug` (`.worktrees/ui` posicionado nela): consistência entre as WPs (mesmo termo, mesmo componente, mesmo estado), que a revisão por WP não vê. Os critérios de bloqueio são os mesmos; achado novo de outra WP é bloqueio do pouso, não reprovação retroativa.

**Formato do parecer:** o bloco de retorno da seção 9 do `principios-ui.md` (`status`, `evidência` com método, `defeitos` em linhas `issue (blocking)`, `observações` com até cinco `suggestion (non-blocking)`) [F41].

**Quando reprova:**
- `falha` volta ao Builder como hoje, com os defeitos anotados no `- Evidência:` da WP (rodada e defeitos).
- Depois da correção, o Reviewer de código roda de novo o `wp-check` (`--regressao`) e o revisor de UI confere os defeitos apontados e a regressão dos estados exigidos (pergunta 4).
- A reprovação de UI conta na regra dos dois erros da WP: duas reprovações por motivos diferentes, de qualquer revisor, trazem Builder novo.
- Disputa de gosto ou de direção (o Builder discorda e o defeito não é B1 a B5) não volta ao Builder: vira entrada em `bloqueios.md` com o usuário como dono.
- Contrato de UI ambíguo: o Architect emenda a seção `## UI`, como nas outras ambiguidades de contrato.
- `bloqueado` por falta de render exigido: o Orchestrator abre bloqueio; o Git Manager ou o usuário resolve o ambiente.

**Oráculo:** a parte objetiva pode e deve virar teste em `tests/aceite/` quando o repo tem front web: sem violações do axe nas rotas da WP, sem rolagem horizontal nos viewports, estados exigidos presentes, e `toHaveScreenshot` só se a spec pedir [F43]. Quem escreve é o Architect, como os outros oráculos. O revisor de UI cobre o julgamento que o teste não pega.

### D3. Papel, prefixo e pool

- Arquivo: `skills/sdd-karazhan/agents/design-reviewer.md` (nome conforme a pergunta 1), texto em `proposta-agent.md` (249 palavras, limite 250).
- Referências novas: `references/principios-ui.md` e `references/revisao-ui.md` (D1 e D2). O `convocacao.md` está com 1049 das 1050 palavras: ganha só uma linha apontando para `revisao-ui.md`, à custa de cortar prosa equivalente.
- Família e tier: `claude/capaz`. Motivo: precisa de visão de imagem e do Playwright, que o Claude Code já tem como plugin; e não é o mesmo agente do Builder (contexto limpo, preset próprio). Quem produz continua não aprovando (pergunta 2).
- Prefixo novo do `pick-name.sh`: **`ui`**. Curto, como os outros, e não colide com os existentes.
- Guarda: `guard-install.sh <worktree> ui ...`, papel novo `ui` com a regra do `rev`: todo commit bloqueado, nenhuma escrita pelo shell ou pelas ferramentas de edição, temporários livres (`guardrails.md`). Cuidado: hoje o `pre-commit`, o `path-guard.sh`, o `bash-guard.sh` e o `lib/guard.sh` tratam **qualquer papel que não seja `rev` como Builder**. Sem mudar essa regra, um `.sdd-role` com `role=ui` deixaria o revisor editar e commitar dentro dos paths. A WP-02 troca o teste para "`rev` ou `ui`". As dependências do front são instaladas pelo Git Manager antes da revisão, como o `setup.sh`; o revisor só sobe o servidor, com log em temporário.
- Nota: `nota.sh ui WP-NN ...` gera a nota do revisor de UI (a do Reviewer mais a seção `## UI` literal, o `DESIGN.md` e o diretório de capturas).
- Recrutamento: `recrutar.sh "Design Reviewer" <Nome> ...`, ícone `paintpalette`, cor `pink` (a confirmar no `maestri`; pergunta 6), `--dir` no `.worktrees/ui`.
- Pool no `roster.json`, chave `ui` (seção D4).

### D4. Nomes

**Nome do papel** (o usuário escolhe; os papéis de hoje são nomes funcionais em inglês, de uma ou duas palavras):

| Opção | Badge | Por quê |
|---|---|---|
| **Design Reviewer** (recomendado) | `Design Reviewer` | No tom dos outros (Code → Reviewer, design → Design Reviewer); é o nome que times como o GitLab usam para a mesma função [F39]; não confunde com o Reviewer na folha |
| UI/UX Reviewer | `UI/UX Reviewer` | O mais literal; a barra pode atrapalhar em nome de arquivo e no `--role` do `maestri` |
| Curator | `Curator` | Uma palavra, como Architect e Builder; "quem zela pela forma"; menos óbvio para quem lê a folha pela primeira vez |

**Pool de personagens.** Os pools de hoje seguem Warcraft, cada papel com um grupo: magos do Kirin Tor (`orch`), Aspectos dragônicos (`arch`), ladinos e patrulheiros (`rec`), guerreiros e líderes (`bld`), paladinos da Mão de Prata (`rev`), goblins e gnomos engenhoqueiros (`git`). Para o revisor de UI, proposta: os **Guardiões titânicos de Ulduar e os Titãs**, que moldaram e vigiam a forma do mundo. Algalon, o Observador, é literalmente quem julga se a obra está certa.

```json
"ui": ["algalon", "freya", "mimiron", "hodir", "thorim", "tyr", "odyn", "archaedas", "ironaya", "eonar", "loken"]
```

Onze nomes, todos de uma palavra sem hífen (o `pick-name.sh` compara palavra inteira), nenhum repetido de outro pool. Alternativa, se o usuário preferir outro grupo: magísteres e regentes quel'dorei (`rommath`, `lorthemar`, `halduron`, `kaelthas`, `anasterian`, `vereesa`). O grupo é menor, e Liadrin, que seria o nome óbvio, já está no pool `rev`.

## Princípios em dez linhas

1. Ver o resultado, não a intenção: julgar a tela renderizada nos viewports da spec; sem render, dizer `só código`.
2. O contrato vence o gosto: seção `## UI` → `DESIGN.md` e tokens → padrões vizinhos → WCAG 2.2 AA → princípios → skills.
3. Bloqueio só em cinco casos com regra e reprodução: WCAG A/AA, P0/P1, contrato de UI, deriva do sistema do projeto, conteúdo falso ou enganoso.
4. Todo o resto é sugestão, no máximo cinco, rotulada `non-blocking`; nunca reprovar por gosto ou fora do diff.
5. O modo da tela (Operate, Read, Persuade, Experience) decide o que pesa; em Operate, familiar é virtude.
6. Estados são parte da entrega: carregando, vazio (com o tipo de vazio), erro com saída, sucesso, desabilitado, conteúdo extremo.
7. Texto da tela: verbo + objeto, mesmo nome no fluxo, erro que diz o que houve e como sair, sem culpa e sem código.
8. Acessibilidade verificada à mão também (teclado, foco, zoom, leitor de tela): o automático pega cerca de metade.
9. Anti-template: os tells de IA são sugestão no padrão e bloqueio com `anti-template: estrito`; remover tells sem pôr uma ideia no lugar não resolve.
10. Parecer direto: local, regra, o que falhou, por que importa, como reproduzir; um defeito por linha.

## Dentro

Paths que as WPs desta spec vão mudar, depois de aprovada:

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
- skills/sdd-karazhan/references/guardrails.md
- skills/sdd-karazhan/scripts/nota.sh
- tests/test_nota.sh
- skills/sdd-karazhan/scripts/recrutar.sh
- tests/test_recrutar.sh
- skills/sdd-karazhan/agents/design-reviewer.md
- skills/sdd-karazhan/references/principios-ui.md
- skills/sdd-karazhan/references/revisao-ui.md
- skills/sdd-karazhan/references/convocacao.md
- skills/sdd-karazhan/references/ciclo.md
- skills/sdd-karazhan/references/recrutamento.md
- skills/sdd-karazhan/SKILL.md
- tests/test_docs.sh
- README.md
- CHANGELOG.md
- .claude-plugin/**
- tests/test_manifests.sh

## Fora

- skills/sdd-karazhan/agents/reviewer.md, builder.md e os demais roles existentes (a 003 é dona deles)
- skills/sdd-karazhan/scripts/wp-check.sh
- skills/sdd-karazhan/scripts/inventario.sh (a 003 muda; o gatilho fica num script próprio)
- skills/sdd-karazhan/lib/common.sh (idem)
- tests/aceite/** de outras features
- .worktrees/**

## Regras comuns

- Bash 3.2, `lib/common.sh`, `usage`/`die`/`need`, `--help` sai 0 (mesmas regras da 002).
- Nenhum teste sobe navegador nem servidor: `toca-ui.sh` é testado com repos de fixture; o método de revisão com render é prosa do role, não código da skill.
- Limites do `test_docs.sh` continuam: role ≤ 250 palavras, `SKILL.md` ≤ 400, `convocacao.md` ≤ 1050. O `test_docs.sh` passa a conferir o novo role (arquivo, `## Retorno`, as palavras `B1`, `principios-ui.md` e `observações`).
- Contrato fechado: os casos listados em cada WP são o contrato.

## Aceite

- `python3 -m pytest tests/aceite/test_wp0{1,2,3,4}_*.py` sai 0.
- `bash tests/run.sh` sai 0.

## WPs propostas

Tamanho proposto: Média (três áreas: scripts de convocação, guarda e recrutamento, documentação), nível 2. O Orchestrator confirma na folha.

### WP-01 — gatilho `toca-ui.sh`

- Objetivo: script da D1, com `ui: sim|não` na primeira linha e `motivos:` na segunda; sai 0 nos dois casos e 2 em argumento inválido.
- Possui: `skills/sdd-karazhan/scripts/toca-ui.sh`, `tests/test_toca_ui.sh`.
- Aceite (um teste por item): cada grupo de sinal sozinho dá `sim`; repo só Python sem tela dá `não`; Python com `streamlit` dá `sim`; palavra na spec dá `sim`; seção `## UI` dá `sim`; `--base` lê o diff; caminho `app/` sem `package.json` não conta; `--help` sai 0; `run.sh` sai 0.
- Depende de: nenhuma.

### WP-02 — pool, prefixo, guarda, nota e recrutamento

- Objetivo: chave `ui` no `roster.json` (D4); `pick-name.sh ui`; papel `ui` no `guard-install.sh` e no hook com a regra do `rev`; `nota.sh ui` com a seção `## UI` literal; `recrutar.sh "Design Reviewer"` com ícone e cor.
- Possui: `roster.json`, `pick-name.sh`, `guard-install.sh`, `lib/guard.sh`, `hooks/**`, `nota.sh`, `recrutar.sh`, a linha do papel `ui` em `references/guardrails.md` e os testes deles.
- Aceite: `pick-name.sh ui` sorteia do pool novo; prefixo inválido continua saindo 2; com `role=ui`, o `pre-commit` barra todo commit, o `path-guard.sh` barra Edit/Write e o `bash-guard.sh` barra escrita no worktree, deixando temporários livres (os três casos que hoje cairiam nas regras do Builder); nota `ui` exata (golden) com a seção `## UI` e o diretório de capturas; recruit com role, ícone e cor do papel; `run.sh` sai 0.
- Depende de: nenhuma. Conflita com a 003 em `pick-name.sh` e `recrutar.sh` (I1, I3).

### WP-03 — role e referências

- Objetivo: `agents/design-reviewer.md` (de `proposta-agent.md`), `references/principios-ui.md` (de `principios-ui.md`), `references/revisao-ui.md` (D1 e D2).
- Possui: os três arquivos.
- Aceite: role ≤ 250 palavras com `## Retorno`; `principios-ui.md` com os casos B1 a B5 e a seção `## UI`; `revisao-ui.md` com o gatilho, os três momentos e a regra de reprovação.
- Depende de: nenhuma.

### WP-04 — prosa, folha e versão

- Objetivo: tabela de papéis do `SKILL.md`; uma linha no `convocacao.md` (com corte equivalente); passos 3, 5, 6 e 7 do `ciclo.md`; seção do papel no `recrutamento.md`; `test_docs.sh`; README; CHANGELOG; versão.
- Possui: os arquivos de documentação, `tests/test_docs.sh`, manifests.
- Aceite: os limites do `test_docs.sh` passam; `ciclo.md` cita `.worktrees/ui`, `toca-ui.sh` e a ordem Reviewer → revisor de UI; versão nova nos manifests; `run.sh` sai 0.
- Depende de: WP-01, WP-02, WP-03.

## Pontos de integração com a 003-orca

A 003 está em rascunho no worktree `karazhan-orca` (lida em 2026-12-08, sem alteração). Os dois rascunhos mexem nos mesmos pontos:

- **I1. `pick-name.sh`:** a 003 troca a detecção de modo (`sdd_modo`) e lê nomes em uso do `worker-list`; esta spec só acrescenta `ui` ao `case` de prefixos. Merge simples, mas a 003 tem o `roster.json` no seu `## Fora`: quem pousar depois rebaseia.
- **I2. `agents/**`:** a 003 é dona de todos os roles (regra neutra de modo: nome e nota vêm da nota, da spec do Task no Orca ou da mensagem). O role novo nasce com a frase do Maestri; quando a 003 pousar, ganha a mesma regra neutra, dentro das 250 palavras.
- **I3. `recrutar.sh`:** a 003 cria o ramo Orca (`worker-start --agent <família>`). O papel novo precisa estar nos dois ramos: no Orca, `--agent claude` e `--display-name "<Nome> · Design Reviewer"`.
- **I4. Lista de papéis** em `SKILL.md`, `convocacao.md`, `ciclo.md`, `recrutamento.md` e `painel.md`: as duas specs mudam essas listas e os limites de palavras do `test_docs.sh` valem para a soma.
- **I5. Worktrees:** a 003 cria o worktree do Reviewer com `orca worktree create` no modo Orca; o `.worktrees/ui` precisa do mesmo tratamento.
- **I6. Captura de tela no Orca:** o navegador embutido do Orca pode substituir o Playwright no modo Orca.
- **I7. Versão:** as duas sobem a versão do plugin; a ordem de pouso decide os números.
- **I8. Numeração:** esta é a 004 porque a 003 já existe no outro worktree.

Recomendação: pousar a 003 primeiro (ela muda a base de todos os roles e do recrutamento) e rebasear esta spec antes da WP-02.

## Perguntas em aberto

1. **Nome do papel:** Design Reviewer (recomendado), UI/UX Reviewer ou Curator? E o pool: Guardiões titânicos (proposto) ou outro grupo?
2. **Família do revisor de UI:** Claude capaz (recomendado: visão e Playwright já disponíveis) ou Codex, para ter outro modelo além do Builder? Se Codex, é preciso confirmar que ele sobe navegador e lê captura no sandbox.
3. **Escopo do gatilho:** relatório HTML e e-mail HTML gerados por Python contam como UI (proposta: sim)? E saída de CLI ou TUI (proposta: não; Textual conta)?
4. **Ordem e custo:** revisor de UI depois do Reviewer de código (proposto) ou os dois em paralelo? Depois de reprovar na UI, o Reviewer de código roda de novo só o `wp-check` (proposto) ou a revisão completa?
5. **Anti-template:** a régua padrão deve ser `padrão` em Operate e `estrito` em Persuade/Experience (proposto), ou `estrito` sempre?
6. **Ícone e cor no Maestri:** `paintpalette` e `pink` existem na versão instalada? (o `maestri` não estava no PATH deste worker para conferir).
7. **Revisão da spec (momento a):** o parecer `spec-ui` é só conselho ao Architect (proposto) ou precisa estar `ok` antes do checkpoint?
8. **Pouso (momento c):** obrigatório em todo andar com UI (proposto) ou só em Média e Grande?
