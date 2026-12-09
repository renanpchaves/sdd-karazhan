# Levantamento — usos de `maestri` e equivalentes no Orca

Apoio da spec `003-orca`. Levantado em 2026-12-08, com `git grep`, sobre duas bases:

- `main` (825d868, plugin 0.1.3): 22 arquivos e 131 ocorrências de "maestri", fora `.claude/specs/archive/`.
- `feat/002-licoes-em-script` (bdc23f3, plugin 0.1.4, pousada e ainda sem merge em main; este worktree foi rebaseado nela em 2026-12-08): 35 arquivos e 247 ocorrências. É a base real da 003, porque traz `recrutar.sh`, `espera.sh`, `nota.sh`, `lib/maestri.sh` e a tabela `maestri` do `config.json`.

A API do Orca foi conferida no help do CLI desta máquina (`orca orchestration <cmd> --help`, `orca worktree create --help`, `orca agent --help`) e nas skills `orchestration` e `orca-cli` (`orca skills get`). Nenhum comando abaixo foi inventado.

## Onde estão os usos (base 002)

Contagem de linhas com `maestri <subcomando>` em `skills/`, `tests/` e `README.md`. As outras ocorrências são prosa, nomes de arquivo, CHANGELOG, LICENSE e manifests.

| Arquivo | Linhas com comando | O que faz com o `maestri` |
|---|---|---|
| `references/recrutamento.md` | 33 | preset, role, recruit, note, connect, arrange, ask, check, notify, dismiss |
| `lib/maestri.sh` | 6 | `check` (lê a tela) e `ask --raw` (manda teclas) |
| `scripts/painel.sh` | 5 | `list`, `note write` e `note create` da nota `painel-NNN-slug` |
| `scripts/recrutar.sh` | 4 | `recruit`, `note create`, `connect` |
| `references/ciclo.md` | 4 | `list`, `preset list`, `arrange` |
| `scripts/inventario.sh` | 3 | `list` (agentes conectados) |
| `scripts/pick-name.sh` | 2 | `list` (nomes em uso) |
| `scripts/espera.sh` | 2 | `check` (via `lib/maestri.sh`) |
| `agents/*.md` (5 arquivos) | 6 | "seu nome está em `maestri list` (You:)"; nota `tasks-<seu nome>` |
| `SKILL.md` | 1 | "Rode `maestri list`" para escolher o modo |
| `tests/` (8 arquivos) | 15 | `maestri` falso no PATH; checagens de prosa em `test_docs.sh` |
| `tests/aceite/test_wp03_recrutar.py` | 3 | oráculo do `recrutar.sh` |

## Subcomandos (base 002)

| Subcomando | Usos | Para quê |
|---|---|---|
| `list` | 21 | escolher o modo; nome do Orchestrator (`You:`); agentes e notas conectados; nomes em uso |
| `note create` / `write` / `read` / `delete` | 8 / 4 / 1 / 2 | nota `tasks-<Nome>` de cada agente e nota `painel-NNN-slug` |
| `arrange` | 7 | renomear o Orchestrator; ícone e cor |
| `recruit` | 5 | criar o terminal com preset, role, dir, ícone e cor |
| `check` | 5 | ler a tela (polling do `espera.sh` e do `recrutar.sh`) |
| `role list` / `show` / `create` / `write` / `delete` | 4 / 1 / 2 / 3 / 2 | roles globais por papel |
| `preset list` | 4 | presets do workspace, traduzidos pelo `karazhan.json` |
| `connect` | 3 | ligar a nota ao agente |
| `ask` | 3 | delegar; `--raw` manda teclas para telas de trust, update e hooks |
| `dismiss` | 2 | dispensar o terminal |
| `notify` | 1 | avisar o usuário no fim da onda |

## Mapa maestri → Orca

| Maestri | Orca | Situação |
|---|---|---|
| `maestri list` para escolher o modo | variáveis `ORCA_*` + `orca status` (ver spec, Detecção) | equivalente |
| `maestri list` (`You:`) para o nome do Orchestrator | não há nome de agente no Orca; o nome fica em `equipe.md` | **sem equivalente**: o nome vive só no `equipe.md` |
| `maestri list` para agentes conectados e nomes em uso | `orca orchestration worker-list --json` do Run + `equipe.md` | equivalente |
| `maestri preset list` + `karazhan.json` | `orca agent installed` (ids `claude`, `codex`) e `orca agent models` (modelos para `--model`) | parcial: o tier vira `agent` + `model` + `effort` em `karazhan.json` |
| `maestri role create/write/show/list/delete` | o texto do role vai no início da spec do worker (`worker-start --spec-file`) | **sem equivalente, e não precisa**: some o role global e a migração de roles |
| `maestri recruit --preset --role --dir` | `orca orchestration worker-start --environment local --spec-file <f> --agent <claude\|codex> --worktree path:<wt> --task-title <t> --display-name <d>` | equivalente |
| `--icon` / `--color` | nenhum; `--display-name "<Nome> · <Papel>"` identifica a aba | **sem equivalente**: o papel vai no nome de exibição |
| `maestri note create` + `connect` (`tasks-<Nome>`) | a nota é a spec do Task do worker; lê-se com `orca orchestration brief --dispatch <id>` | equivalente |
| `maestri note write` (nota reescrita: Reviewer a cada WP, Builder depois da caracterização) | `orca orchestration send --to dispatch:<id> --type handoff --subject <s> --body-file <nota>` (worker parado recebe como Task de continuação e responde com `worker_done`) | equivalente |
| `maestri note delete` | nada: o Task fica no histórico do Run | não precisa |
| `maestri ask "<Nome>" "<4 linhas>"` | já vai na spec do `worker-start` ou no `send --type handoff` | equivalente |
| `maestri ask --raw "<teclas>"` (trust, update, hooks) | nenhum. `orca orchestration deny` só nega pedido de permissão; a skill do Orca proíbe pilotar o worker pelo terminal | **sem equivalente**: conferir no piloto se o Orca já resolve trust e update; se não, bloqueio para o usuário |
| `maestri check` + `espera.sh` (polling da tela) | sem polling: `worker_done`, `question` e `escalation` acordam o Orchestrator; saída com `orca orchestration worker-read --dispatch <id>`; estado com `worker-show` | equivalente melhor: `espera.sh` e a tabela de telas saem do modo Orca |
| Retorno do bloco fixo lido na tela | `worker_done` com o bloco fixo no `--body` (ou `--report-path`) | equivalente |
| Bloqueio do agente | `send --type escalation`; pergunta: `orca orchestration ask` | equivalente |
| `maestri notify` | nenhum para o usuário; o Orchestrator é a sessão do usuário e reporta no chat | **sem equivalente**: status de uma linha com `orca worktree set --worktree current --comment "<status>"` |
| nota `painel-NNN-slug` | `.claude/specs/painel.md` (como no modo subagente) + `worktree set --comment` | parcial |
| `maestri arrange --name` | `orca terminal rename` renomeia só a aba de terminal; chat não tem | **sem equivalente** útil: não renomear; nome em `equipe.md` |
| `maestri dismiss` | `orca orchestration worker-stop --dispatch <id>` (ativo) ou `worker-release` (parado) | equivalente |
| `.worktrees/WP-NN` com `git worktree add` | `orca worktree create --branch feat/NNN-slug-WP-NN --base-branch feat/NNN-slug --parent-worktree active --setup skip --json` | equivalente (decisão na spec) |
| remover worktree no pouso | `orca worktree rm --worktree <selector>` | equivalente |
| checkpoint da spec (palavra do usuário) | `orca orchestration gate-create` existe, mas o checkpoint segue no chat com o usuário | não usar por ora |
