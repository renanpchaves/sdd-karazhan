<p align="center">
  <img src="assets/banner.jpg" alt="sdd-karazhan" width="100%">
</p>

**Spec primeiro. Time mínimo. Revisão independente.**

Plugin do Claude Code para orquestrar times de agentes de IA. O modo principal é o Orca: os papéis que rodam em terminal (Builder, Reviewer e, quando a folha pede, Architect) viram workers do Orca, cada um na sua aba. O [Maestri](https://maestri.dev) é o modo legado, ainda suportado, com esses terminais no canvas. Sem nenhum dos dois, o subagente fica de reserva, num terminal comum. Detalhe em [Onde roda](#onde-roda).

---

## A ideia, em quatro frases

1. Arquiteto escreve contrato. Builder cumpre contrato. Ninguém implementa sem contrato.
2. Um Builder, um worktree, um dono por arquivo. Hook impede o resto.
3. Quem escreve código é Claude. Quem julga o código é Codex. Sempre. Quando a mudança toca a tela, um segundo revisor, em Claude, julga o que o usuário vê.
4. Convoca só quem a missão precisa. Script levanta os fatos, o Orchestrator decide, você vê o porquê.

## Por que existe

Time grande para feature pequena custa caro. Nota e painel escritos à mão gastam token. Pergunta de preset toda hora cansa. Orquestração assim dá preguiça de chamar.

A resposta: script inventaria o repo, script cria notas, script gera painel, script sorteia nome. O Orchestrator só decide.

## Quem vem à festa

| Papel | Prefixo | Faz |
|---|---|---|
| **Orchestrator** | `orch` | Rege. Não codifica. |
| **Architect** | `arch` | Descoberta, `spec.md`, `plan.md`, aceite como teste em `tests/aceite/`. |
| **Recon** | `rec` | Entra, mapeia o repo, sai. Subagente. |
| **Builder** | `bld` | Implementa no worktree dele. **Claude Code.** |
| **Reviewer** | `rev` | Roda teste, lê diff, aprova ou devolve. **Codex.** |
| **UIUX Reviewer** | `ui` | Só com `ui: sim`: revisa a tela, o relatório e o e-mail HTML renderizados, depois do Reviewer. **Claude** (tier capaz), nunca Codex. |
| **Git Manager** | `git` | Worktree, hook, commit, PR. Dono do git. Subagente em Haiku, nos três modos. |

Nome do agente: o personagem. No Orca, o worktree dele leva `Grom · Builder` como nome de exibição; no Maestri, o badge mostra o papel (`Grom`, badge `Builder`). O nome sai de um elenco de Warcraft (`roster.json`, editável; só letras). Papel diz o trabalho. Nome dá identidade. Não precisa saber lore. O prefixo da tabela é só a chave do pool no `pick-name.sh`.

## Como usar

```
/sdd-karazhan adicionar filtro por empresa no relatório
```

O `inventario.sh` imprime nove linhas de fatos: módulos, áreas, specs, mapa, presets, Codex, quem já está conectado e, na última, o modo (`orca`, `maestri` ou `subagente`). Não lê o pedido. O Orchestrator cruza pedido e fatos com a rubrica (`references/convocacao.md`) e monta a folha, com o porquê de cada papel:

```
Pedido: "adicionar filtro por empresa no relatório"
Sinais: áreas=1 (relatorio) · spec=não · mapa=ok · testes=sim · nível 1
Tamanho: Pequena — 1 área, sem regra de negócio nova
Terminais: Builder Grom (claude/medio) — relatorio · Reviewer Uther (codex/capaz) — Codex, contexto limpo
Subagentes: Architect Ysera — spec curta de 1 página · Git Manager Gazlowe (reaproveitado)
Não convocar: recon — mapa válido, esqueleto padrão
Presets: Grom=cc (medio → cc, sem preset medio) Uther=cx Ysera=cc Gazlowe=cc-mini
```

No Orca, a linha `Presets:` traz `Nome=agente/tier` (`Grom=claude/medio`), traduzido para modelo e esforço pela chave `orca.tiers` do `karazhan.json`.

Pequena: a folha aparece e o trabalho segue sem esperar; os terminais só nascem depois que você aprova a spec. Para mudar o time, responda `para`. Média e Grande: o time só é montado depois que você aprova a folha. Sem Codex, ou chamada nominal inválida: o Orchestrator pergunta antes.

Já sabe quem quer? Chama pelo nome:

```
/sdd-karazhan arch bld git
```

Vem só quem você chamou. Builder exige Git Manager; Reviewer e UIUX Reviewer exigem Builder. Faltou: o Orchestrator avisa e pergunta de novo. `/sdd-karazhan grande <pedido>` não é chamada nominal: só força o tamanho Grande.

## Tamanho e nível

Duas perguntas separadas: **quantas pessoas** (tamanho) e **quanto contrato** (nível).

**Área** é um grupo de arquivos que um Builder muda sozinho, no worktree dele, sem esbarrar no de outro Builder. Uma área = um Builder possível.

| Área | Arquivos |
|---|---|
| um módulo | `coleta.py` + `tests/test_coleta.py` (cada módulo do pacote é uma área) |
| `deploy` | `deploy/*.plist`, `run.sh`, `setup.sh` |
| `config` | `config/`, `.env.example` |
| `migracoes` | `alembic/` + `models`, `db`, `schemas` |

Arquivos que precisam mudar juntos contam como uma área só, mesmo em módulos diferentes: ler um campo novo do Graph mexe em `graph_client.py` e `coleta.py`, e isso é uma área. Conta o que o pedido **muda**, não o que ele só lê.

**Tamanho = o time.**

| Tamanho | Áreas | Builders | Architect | Git Manager | Aprovação do time |
|---|---|---|---|---|---|
| **Pequena** | 1 | 1 | subagente | subagente | automática |
| **Média** | 2 a `bld_max` (3) | 1 por área | terminal | subagente | você aprova |
| **Grande** | mais que `bld_max` | `bld_max`, áreas agrupadas | terminal | subagente | você aprova |

Terminal quer dizer worker no Orca e aba no Maestri. Reviewer: sempre um, em Codex. Pequena = 2 terminais executores (Builder + Reviewer) mais o seu. Quem orquestra não implementa. Quem implementa não revisa.

**UIUX Reviewer.** O `toca-ui.sh` diz se a mudança toca UI (`ui: sim` ou `ui: não`, com os motivos), olhando os arquivos da spec, do `tasks.md` ou do diff e a seção `## UI` da spec. As palavras de UI na spec saem à parte, em `indícios:`, e não decidem. E-mail e relatório HTML são o sinal mais forte: num `.py`, basta uma chamada de montagem de e-mail e um marcador de HTML no mesmo arquivo. Com `ui: sim`, o UIUX Reviewer entra sempre, e só você o dispensa. Ele dá conselho na spec, revisa cada WP de UI depois do Reviewer de código (a WP só fica `aprovado` com os dois `ok`) e confere a consistência no pouso do andar. Roda no worktree `ui` (`<repo>-NNN-slug-ui` no Orca), só de leitura. Rodadas: [`references/ciclo.md`](skills/sdd-karazhan/references/ciclo.md) §6. Detalhe em [`references/revisao-ui.md`](skills/sdd-karazhan/references/revisao-ui.md) e critérios em [`references/principios-ui.md`](skills/sdd-karazhan/references/principios-ui.md).

**Nível = o contrato.**

| Nível | Quando | Contrato |
|---|---|---|
| **0** | O diff cabe numa frase | Nenhum. O Orchestrator avisa que não vai usar a skill e para: você faz direto e roda pytest. |
| **1** | Pequena sem banco, integração nova nem auth | Spec de 1 página com comandos de aceitação |
| **2** | Média ou Grande; ou banco, integração nova, auth ou projeto novo em qualquer tamanho | Spec curta, testes de contrato e fixtures aprovados antes, ledger |

**Exemplos**

| Pedido | Áreas | Tamanho | Nível |
|---|---|---|---|
| "corrigir o texto do e-mail" | 1 | — | 0 |
| "filtro por empresa no relatório" | 1 | Pequena | 1 |
| "ler um campo novo da API do Graph no coletor" | 1 | Pequena | 2 |
| "coletor novo com plist no launchd" | 2 | Média | 2 |
| "migração + sincronização + relatório + envio" | 4 | Grande | 2 |

Projeto novo: duas folhas. A primeira (Git Manager faz `git init`, Architect escreve spec e plan) sempre espera sua palavra; a segunda sai do `plan.md`, e a onda 1 é o esqueleto, em série. Repo antigo com módulo sem teste: teste de caracterização antes de mexer.

## Regras que não se negociam

1. Um dono por path. Worktree por WP. As guardas barram o acidente; a barreira é a conferência do estado: `stop-guard.sh` no fim do turno, `pre-commit` no commit e `wp-check` antes do merge.
2. Git é só do Git Manager. `pre-commit` rejeita arquivo fora dos paths da WP.
3. Nada destrutivo ou externo sem você dizer sim. Merge, deploy, PR, dispensar worker, remover os worktrees do andar (`rev` e `ui`), deletar nó do canvas. Exceção já autorizada: depois do pouso de cada WP, o Git Manager dispensa o Builder dela e remove o worktree e a branch da WP sem perguntar, com as exceções de [`references/ciclo.md`](skills/sdd-karazhan/references/ciclo.md) §7 (a caracterização espera a WP seguinte do módulo). Também sai sem pedir ok o worker do Reviewer (e o do UIUX Reviewer) de uma WP terminada, quando a WP seguinte recruta um novo, conforme [`references/ciclo.md`](skills/sdd-karazhan/references/ciclo.md) §6.
4. Handoff é por arquivo. Chat não é contrato.
5. Quem produz não aprova. Reviewer em Codex, em outro terminal, lendo diff.
6. Teste de aceite é do Architect, em `tests/aceite/`, um arquivo por WP. Builder não toca. Hook, `pre-commit` e `wp-check` garantem.

## Ciclo que não gera retrabalho

- Reviewer só reprova por correção ou requisito. Estilo vai em `observações` e não reprova.
- No máximo duas rodadas de revisão por WP, para código e UI. Regra em [`references/ciclo.md`](skills/sdd-karazhan/references/ciclo.md) §6.
- Mesmo erro em duas features: vira teste, linha no `mapa-padrao.md` ou no `CLAUDE.md` do repo. Registrado como `lição`.
- Cada WP deixa a branch mergeável. 30 a 90 minutos. Maior que isso, divide.
- Antes de cada revisão, o Git Manager integra a feature na branch da WP. Regressão das WPs prontas roda no Reviewer.

Por que assim: [`docs/pesquisa/2026-10-24-praticas-agentes.md`](docs/pesquisa/2026-10-24-praticas-agentes.md), levantamento de campo com fontes.

## Scripts (o que não gasta token)

| Script | Faz |
|---|---|
| `inventario.sh` | Lista fatos do repo, com o modo na nona linha. O Orchestrator decide o time. Mantém o link estável `~/.claude/sdd-karazhan/sk` (`$SDD_SK_LINK`) na versão instalada: roles e notas levam caminhos sob ele. |
| `pick-name.sh bld` | Sorteia nome livre do elenco. No Orca, lê os nomes em uso do `equipe.md` e dos workers vivos. |
| `worktree.sh wp 003-slug WP-03 --paths csv` | Só o Git Manager roda. No Orca, cria pelo `orca worktree create` o worktree `<repo>-NNN-slug-WP-NN`, na branch `feat/NNN-slug-WP-NN`; `worktree.sh rev 003-slug` cria o `<repo>-NNN-slug-rev`, desanexado. Ficam fora do repo, em `~/orca/workspaces/<repo>/`. `worktree.sh ui 003-slug` cria o do UIUX Reviewer, `<repo>-NNN-slug-ui`, também desanexado. No Maestri e no subagente, `.worktrees/WP-NN`, `.worktrees/rev` e `.worktrees/ui`. Nos dois casos roda `guard-install.sh` e, se existir, o `setup.sh` do worktree. Depois do pouso da WP, o Git Manager remove o worktree e a branch dela sem pedir ok (`orca worktree rm`, `git merge-base --is-ancestor`, `git branch -D`). |
| `recrutar.sh Builder Grom --dir wt --nota arq --titulo "003 WP-03"` | No Orca: monta a spec do worker (role, nota e o bloco "Retorno no Orca"), dá o nome ao worktree com `orca worktree set --display-name "Grom · Builder"` e sobe o worker com `orca orchestration worker-start` (que não aceita `--display-name`). Imprime nome e `dispatchId`. Antes de um worker Codex, confere a regra de execpolicy e avisa se faltar. Nunca passa flag de bypass. |
| `recrutar.sh uiux-reviewer Cenarius --dir wt-ui --nota arq --titulo "003 WP-03"` | No Orca: sobe o UIUX Reviewer em Claude, com o nome "Cenarius · UIUX Reviewer". No Maestri sai 2: lá o UIUX Reviewer roda como subagente. |
| `recrutar.sh Builder Grom --preset p --dir wt --nota arq` | No Maestri: recruta com role, ícone e cor; cria e conecta a nota `tasks-<nome final>`; trata as telas da tabela do `config.json` (trust, update, hooks sem confiar) e espera ocioso. Sai 4 em tela desconhecida, 5 em timeout. |
| `delegar.sh <dispatchId> --wp WP-03 --nota arq` | Só no Orca: manda a nota reescrita ao worker (`orca orchestration send --type handoff`). Worker parado recebe como Task de continuação, no mesmo worktree. |
| `espera.sh Grom` | Só no Maestri: lê a tela até o agente ficar ocioso, sem mandar tecla. Rode antes de ler um retorno. |
| `nota.sh builder WP-03 --tasks t --orch O --git G` | Imprime a nota do agente (`builder`, `reviewer`, `ui` ou `pouso`). A do `ui` leva também a seção `## UI` da spec, o `DESIGN.md` e a pasta das capturas. Builder e Reviewer levam o bloco da WP e a seção da spec copiados literalmente; o pouso não leva nenhum dos dois, só o `wp-check` com `--tudo` e o critério. O Orchestrator cria a nota. |
| `scaffold.sh 003-slug` | Cria specs e tasks, e `.claude/specs/.gitignore`: equipe, painel, mapa, bloqueios e `karazhan.json` ficam locais; spec, plan, tasks e decisões vão para o git, com papel no lugar do nome do agente. |
| `mapa-check.sh` | Mapa ainda vale? Idade e impressão digital da árvore. |
| `donos.sh 003-slug` | Arquivo no escopo sem dono? Lista. |
| `wp-check.sh WP-03` | Lint, pytest, `aceite` (oráculo da WP), `--dry-run` real, diff restrito aos paths, arquivo fora do path, `aceite-intacto`. `--regressao` soma o aceite das WPs prontas; `--tudo`, o `tests/aceite/` inteiro. |
| `painel.sh 003-slug` | Gera o painel do `tasks.md`. Com `--publicar` no Orca, grava `.claude/specs/painel.md` e põe `003-slug: X/Y pronto` no card do worktree. |
| `toca-ui.sh --spec s --tasks t` | Diz se a mudança toca UI: `ui: sim` ou `ui: não`, os motivos e os indícios (palavras da spec, que não decidem). Sem opção, olha os arquivos rastreados. |
| `guard-install.sh` | Grava o papel em `<git-dir>/sdd-role`, fora da árvore, marca o worktree em `sdd-guardados` e instala o `pre-commit`. |

## Onde roda

A skill escolhe o modo sozinha (`sdd_modo`, em `lib/common.sh`), nesta ordem, e avisa na primeira linha do relatório qual está ativo. `SDD_MODO=orca|maestri|subagente` força um deles.

- **Orca (principal):** vale quando a sessão foi aberta pelo Orca e `orca status` responde. Sua sessão é o Orchestrator, que coordena. Antes de recrutar, ele abre o Run do andar, uma vez: `orca orchestration run-create --environment local --objective "NNN-slug"`. Só os papéis que rodam em terminal viram workers do Orca, cada um na sua aba: o Builder (Claude), no worktree da WP, e o Reviewer (Codex), no worktree `rev`. O Architect terminal também vira worker, mas no checkout do Orchestrator (`--worktree current`), sem worktree próprio. O retorno chega por mensagem do Orca (`worker_done`, `escalation`, `ask`), sem ler tela. Não há role global nem nota no canvas: o role vai na spec do worker. Tudo do modo em [`skills/sdd-karazhan/references/orca.md`](skills/sdd-karazhan/references/orca.md).
- **Maestri (modo legado, ainda suportado):** congelado, só recebe correção. Cada papel que roda em terminal é uma aba no canvas, com nota própria; Builder e Reviewer têm worktree próprio. Reviewer em Codex. Os worktrees ficam em `.worktrees/` dentro do repo (escondidos pelo `info/exclude`), não ao lado dele.
- **Terminal comum, subagente como reserva:** sem Orca nem Maestri, os papéis viram subagentes do Claude Code; Reviewer em Claude com preset diferente; guard de path vira só checagem de diff.

Nos três modos, o Git Manager é subagente do Orchestrator, em Haiku, sem aba nem worktree próprio. Recon também é sempre subagente.

## Requisitos

- `git` e `jq`. `coreutils` no macOS (`brew install coreutils`) para o timeout.
- Claude Code 2.1.295 ou mais novo, para o `onFailure: block` das guardas.
- `orca` para o modo principal.
- `maestri` para o modo legado.
- `codex` para o Reviewer. Sem ele, o Orchestrator pergunta antes de pôr o Reviewer em Claude.

Para o modo Orca, você prepara três coisas antes. A skill nunca grava nenhuma delas.

1. **Codex em "Approve for me"**, no Orca, em Settings > Agents. Nunca em full-access: o `worker-start` não tem flag de permissão, e o worker segue essa configuração. O `recrutar.sh` nunca passa `--dangerously-bypass-approvals-and-sandbox`.
2. **Regra de execpolicy** em `~/.codex/rules/default.rules`, para o Reviewer Codex falar com o coordenador:

   ```
   prefix_rule(pattern=["orca", ["orchestration", "status", "skills"]], decision="allow", justification="Worker do Orca falando com o coordenador.")
   ```

   Sem ela, o sandbox bloqueia todo `orca` e o Reviewer não manda o `worker_done`. A regra libera só `orca orchestration`, `orca status` e `orca skills`. Para conferir: `codex execpolicy check --rules ~/.codex/rules/default.rules orca orchestration check` responde `"decision":"allow"`.
3. **Regras de `/permissions` no Claude Code**, para o Builder não parar a cada passo: `wp-check.sh`, `python3 -m pytest`, `bash tests/run.sh` e `orca orchestration send`, `ask` e `task-update`. A lista exata está em `references/orca.md`. Nenhum worker Claude roda em full-access.

Hooks ficam no padrão e nunca são confiados por padrão: a skill não desliga hook nem confia hook por ninguém. O trust de pasta num worktree novo você aceita na aba do worker, na primeira vez. Worker parado esperando aprovação não é falha: o Orchestrator diz qual aba precisa de você.

## Instalar

```
claude plugin marketplace add renanpchaves/sdd-karazhan
claude plugin install sdd-karazhan@sdd-karazhan
```

Dentro do Claude Code: `/plugin marketplace add renanpchaves/sdd-karazhan` e `/plugin install sdd-karazhan@sdd-karazhan`.

Ou, para Claude Code, Codex, Cursor e outros agentes:

```
npx skills add renanpchaves/sdd-karazhan
```

Instala a skill (roles, referências, scripts). Não registra os hooks `path-guard`, `bash-guard` e `stop-guard`: a guarda de paths fica só no `pre-commit` e no `wp-check`. Para o Reviewer em Codex é o caminho normal.

Requisitos de cada modo: seção [Requisitos](#requisitos).

Outro plugin com os mesmos gatilhos (Maestri, partitura, andar)? Desative um deles com `claude plugin disable <nome>`.

Primeira sessão num workspace cria `.claude/specs/karazhan.json` com uma única pergunta: família e tier de cada preset. No Orca, a pergunta é sobre `orca agent models` e vai para `orca.tiers`, uma vez por máquina; tier sem entrada usa o modelo padrão do agente.

No Orca não há role global: o texto do role vai na spec de cada worker. No Maestri, o plugin cria na máquina até cinco roles globais, um por papel: `Architect`, `Builder`, `Reviewer`, `Git Manager` e `Orchestrator`. Valem para todos os projetos. O Orchestrator se renomeia sozinho (`maestri arrange`), mas o Maestri não deixa um terminal atribuir role a si mesmo: ele pede, uma vez, que você atribua `Orchestrator` ao terminal dele pelo app ("Editar responsabilidade"), de preferência entre sessões, porque reinicia o terminal. Os terminais que ele recruta ganham ícone e cor por papel. Para remover um role (de versão anterior, por exemplo): `maestri role list` e `maestri role delete "<Nome>"`. Cuidado: é destrutivo, e o Orchestrator só pergunta, nunca apaga sozinho.

Testes: `bash tests/run.sh`

## Créditos

- Referência para a criação deste plugin: [SDD-Maestri](https://github.com/AndreRenatoMenezes/SDD-Maestri), de Andre Renato Menezes, MIT. Metodologia, cinco regras e estrutura de specs vêm de lá.
- Nomes dos personagens: Warcraft, © Blizzard Entertainment. Uso nominal, sem afiliação.

MIT. Veja [LICENSE](LICENSE).
