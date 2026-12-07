# Spec — 002-licoes-em-script

## Objetivo

Levar ao código três lições repetidas do Maestri. (A) Raiz da skill estável: um link simbólico, mantido pelo `inventario.sh`, que os roles e as notas usam no lugar do caminho da versão do cache. (B) `scripts/nota.sh` imprime a nota `tasks-<Nome>` com o bloco da WP e a seção da spec copiados literalmente. (C) `scripts/recrutar.sh` e `scripts/espera.sh` recrutam e acompanham o agente com uma tabela fechada de telas em `config.json`.

## Dentro
- skills/sdd-karazhan/scripts/inventario.sh
- skills/sdd-karazhan/lib/common.sh
- tests/lib.sh
- tests/test_inventario.sh
- skills/sdd-karazhan/scripts/nota.sh
- tests/test_nota.sh
- skills/sdd-karazhan/config.json
- skills/sdd-karazhan/lib/maestri.sh
- skills/sdd-karazhan/scripts/recrutar.sh
- skills/sdd-karazhan/scripts/espera.sh
- tests/test_recrutar.sh
- tests/test_espera.sh
- skills/sdd-karazhan/references/recrutamento.md
- skills/sdd-karazhan/references/ciclo.md
- README.md
- CHANGELOG.md
- .claude-plugin/**
- tests/test_manifests.sh
- tests/test_docs.sh

## Fora
- tests/aceite/**
- skills/sdd-karazhan/hooks/**
- hooks/**
- skills/sdd-karazhan/lib/tasks.sh
- skills/sdd-karazhan/lib/guard.sh
- skills/sdd-karazhan/agents/**
- skills/sdd-karazhan/SKILL.md
- skills/sdd-karazhan/scripts/wp-check.sh
- skills/sdd-karazhan/scripts/donos.sh
- skills/sdd-karazhan/roster.json
- .worktrees/**

## Regras comuns

- Bash 3.2 (`/bin/bash` do macOS): sem `mapfile`, `${x,,}` ou array associativo. Scripts novos carregam `lib/common.sh` e usam `usage`, `die` e `need`. `--help` sai 0 com a linha `uso: ...` no stdout.
- Nenhum teste nem script de teste roda o `maestri` real ou grava no `~/.claude` real: os testes usam `maestri` falso no PATH e `HOME`/`SDD_SK_LINK` temporários.
- Fora de escopo, como o usuário decidiu: Reviewer Codex sem terminal, Git Manager como script, métricas de custo, bash/Lovable e Codex no inventário, validação do `Possui` no `donos.sh`, mudança no `bash-guard.sh`/`path-guard.sh`.
- Contrato fechado: os casos listados em cada WP são o contrato. Caso fora da lista é fora de contrato e não reprova a WP.

## Aceite

- `python3 -m pytest tests/aceite/test_wp0{1,2,3,4}_*.py` sai com 0 (pytest e jq).
- `bash tests/run.sh` sai com 0.
- Pré-condição do pouso, resolvida no checkpoint: o teste de versão 0.1.3 saiu de `tests/aceite/test_wp01_guarda_bash.py` (o resto da guarda continua); a versão passa a ser coberta por `test_wp04_docs_versao.py`.

## WP-01 — raiz estável da skill no inventário

- Objetivo: `inventario.sh` cria ou corrige o link estável para a raiz da skill; `lib/common.sh` expõe o caminho do link para os outros scripts.
- Contrato:
  - `sk_link` (função nova em `lib/common.sh`): imprime `$SDD_SK_LINK` se definida e não vazia; senão `$HOME/.claude/sdd-karazhan/sk`.
  - Alvo do link: o caminho físico da raiz da skill (`pwd -P` do pai de `scripts/`). Invocado pelo próprio link, o alvo continua sendo o diretório físico, nunca o link.
  - Link ausente: cria os diretórios pais e o link.
  - Link que resolve para o mesmo diretório físico: não toca.
  - Link para outro lugar, inclusive quebrado (versão do cache que sumiu): troca para a raiz atual.
  - Caminho que existe e não é link (arquivo ou diretório): não toca e avisa em stderr.
  - Falha ao criar (sem permissão): avisa em stderr.
  - O stdout continua igual: as mesmas oito linhas, na mesma ordem. Exit 0 em todos os casos acima. Mensagens em stderr são livres.
  - `tests/lib.sh` exporta `SDD_SK_LINK` dentro do `$TMP`, para nenhum teste da suíte criar o link no `HOME` real (`test_inventario.sh` e `test_worktrees.sh` chamam o inventário).
- Possui:
  - `skills/sdd-karazhan/scripts/inventario.sh`
  - `skills/sdd-karazhan/lib/common.sh`
  - `tests/lib.sh`
  - `tests/test_inventario.sh`
- Aceite: `tests/aceite/test_wp01_raiz_estavel.py`, um teste por critério.
  - cria o link ausente, com os pais, apontando para a raiz física
  - stdout com as mesmas oito linhas na mesma ordem
  - não toca no link que já aponta para a raiz
  - troca o link que aponta para outro diretório
  - troca o link quebrado
  - invocado pelo link, não aponta o link para si mesmo
  - não toca em caminho que não é link e avisa em stderr
  - sem permissão, sai 0 com as oito linhas
  - sem `SDD_SK_LINK`, usa `$HOME/.claude/sdd-karazhan/sk`
  - `sk_link` com e sem a variável
  - `run.sh` sai 0 sem criar nada no `HOME`
- Evidência: saída do pytest do oráculo e linhas finais de `bash tests/run.sh`.
- Depende de: nenhuma.

## WP-02 — nota do agente por script

- Objetivo: `scripts/nota.sh` imprime no stdout o texto da nota `tasks-<Nome>`. O Orchestrator continua quem cria a nota no Maestri.
- Uso: `nota.sh <builder|reviewer|pouso> WP-NN --tasks <tasks.md> --orch <Nome> --git <Nome>`.
- Caminhos: `T` é o `--tasks` absoluto (relativo vira absoluto por `cd` + `pwd`, sem resolver links). `S` = diretório de `T` + `/spec.md`. `B` e `D` = `bloqueios.md` e `decisoes.md` três níveis acima de `T`, isto é, em `<repo>/.claude/specs/`. `slug` = nome do diretório de `T`. `L` = saída de `sk_link` (WP-01), como string, sem resolver.
- Bloco da WP: no `tasks.md` sem comentários HTML e sem CR (`tasks_sem_comentarios`), da linha cujos dois primeiros campos são `###` e `WP-NN` até antes da próxima linha que começa com `### ` ou `## `, ou o fim. Linhas em branco finais saem.
- Seção da spec: no `spec.md` tratado igual, da linha cujos dois primeiros campos são `##` e `WP-NN` até antes da próxima linha que começa com `## WP-`, ou o fim. Linhas em branco finais saem. `WP-01` não casa `WP-010`.
- Saída do builder, linha a linha:
  1. `Orchestrator: <orch> · Git Manager: <git>`
  2. o bloco da WP
  3. `Spec: <S>, seção "<linha do título da seção, inteira>"`
  4. a seção da spec
  5. `Bloqueios: <B>`
  6. `Decisões: <D>`
  7. `wp-check: <L>/scripts/wp-check.sh WP-NN --tasks <T>`
  8. `Base: feat/<slug>`
- Reviewer: igual, sem a linha `Decisões:` e com ` --regressao` no fim da linha `wp-check:`.
- Pouso: `Orchestrator: ...`, `WP: andar (pouso)`, `Spec: <S>`, `Bloqueios: <B>`, `wp-check: <L>/scripts/wp-check.sh WP-NN --tasks <T> --tudo`, `Critério: aprovar = aceite: ok com --tudo e testes: ok; diff vazio esperado`, `Base: feat/<slug>`. Sem bloco nem seção, mas a WP precisa existir no `tasks.md`.
- Sai 2, com mensagem em stderr e stdout vazio, quando: papel inválido; falta argumento; `tasks.md` ou `spec.md` não existe; a WP não está no `tasks.md`; a seção não está na spec (builder e reviewer); `<L>/scripts/wp-check.sh` não existe.
- Possui:
  - `skills/sdd-karazhan/scripts/nota.sh`
  - `tests/test_nota.sh`
- Aceite: `tests/aceite/test_wp02_nota.py`, um teste por critério.
  - nota do builder exata
  - nota do reviewer exata
  - nota do pouso exata
  - WP de exemplo dentro de comentário HTML é ignorada
  - seção termina no próximo `## WP-` e mantém `###` internos
  - `WP-01` não pega `WP-010`
  - `--tasks` relativo vira absoluto
  - WP inexistente sai 2 sem stdout
  - seção inexistente sai 2 sem stdout
  - link sem `wp-check.sh` sai 2 sem stdout
  - papel inválido e argumento faltando saem 2
  - `spec.md` ausente sai 2
  - `--help` sai 0
  - a suíte tem `tests/test_nota.sh` e `run.sh` sai 0
- Evidência: saída do pytest do oráculo e linhas finais de `bash tests/run.sh`.
- Depende de: WP-01.

## WP-03 — recrutar e esperar por script

- Objetivo: `scripts/recrutar.sh` e `scripts/espera.sh`, com a tabela de telas em `config.json` e as funções comuns em `lib/maestri.sh`.
- Tabela, chave nova `maestri` do `config.json`: `janela` 25, `intervalo` 2, `timeout_recrutar` 90, `timeout_espera` 900; `ocupado` com `esc to interrupt` e `Working`; `pronto` com `? for shortcuts`, `context left` e `shift+tab to cycle`; `telas`, nesta ordem, cada uma com `id`, `todos` (lista de trechos) e `teclas` (texto passado ao `--raw`, com a barra invertida literal, ou `null`):

  | id | todos | teclas |
  |---|---|---|
  | `hooks_codex` | `Hooks need review`, `Continue without trusting` | `\e[B\e[B\n` (opção 3, segue sem confiar nos hooks) |
  | `trust_claude` | `trust`, `No, exit` | `\e[B\n` |
  | `trust_codex` | `trust`, `No, quit` | `\n` |
  | `update_codex` | `Update available`, `Skip` | `\e[B\n` |

  Medido em 2026-12-07 no `maestri check`: a tela de hooks do Codex e as linhas de pronto do Codex (`? for shortcuts`) e do Claude Code (`shift+tab to cycle`, sem `? for shortcuts`). Os textos de trust e update não foram capturados: trechos conservadores. Tudo é configurável; mudar a tabela não exige código. Hooks nunca são aceitos: a tecla escolhe continuar sem confiar, e tela de hooks sem esse trecho cai como desconhecida.
- Leitura da tela: `maestri check "<Nome>"`, sem CR e sem as linhas em branco finais, só as últimas `janela` linhas. Trecho é substring literal, com maiúsculas. Classe, nesta prioridade: a primeira tela da tabela com todos os trechos; `ocupado` (algum trecho de `ocupado`); `pronto` (algum de `pronto`); `nada`. Ocioso = duas leituras seguidas em `pronto`.
- `recrutar.sh <Papel> <Nome> --preset <p> --dir <dir> --nota <arquivo> [--timeout s] [--intervalo s]`. Papel: `Architect`, `Builder`, `Reviewer` ou `Git Manager`. Segundos aceitam fração e zero. Passos, nesta ordem:
  1. Valida tudo (papel, `--nota` legível, `--dir` dentro de um repo git, números) antes de chamar o `maestri`.
  2. Garante a linha `.maestri/` uma vez no `info/exclude` comum do repo do `--dir` (`git rev-parse --git-path info/exclude`, também de worktree ligado), sem apagar o resto.
  3. `maestri recruit "<Nome>" --preset "<p>" --role "<Papel>" --dir "<dir>" --icon <ícone> --color <cor>`, nesta ordem, com ícone e cor da tabela de `recrutamento.md`.
  4. Nome final: a primeira ocorrência de `<Nome> #<n>` no stdout do recruit; senão `<Nome>`, se aparecer; senão sai 3.
  5. `maestri note create --name "tasks-<final>" "<conteúdo do arquivo, sem as quebras de linha finais>"`.
  6. `maestri connect "<final>" "tasks-<final>"`.
  7. Lê a tela a cada `intervalo` até o `timeout`. Tela com `teclas`: `maestri ask "<final>" --raw "<teclas>"`, uma vez por id. Tela com `teclas` nulo, ou tela já tratada que volta: sai 4. Ocioso: sai 0.
- `espera.sh <Nome> [--timeout s] [--intervalo s]`: lê a tela como acima e nunca manda tecla. Ocioso: sai 0 com as últimas `janela` linhas no stdout. Qualquer tela da tabela: sai 4.
- Timeout, nos dois: última classe `nada` sai 4 (tela desconhecida); `ocupado` ou `pronto` sai 5.
- Saídas: 0 ok; 2 argumento inválido, sem nenhuma chamada ao `maestri`; 3 comando do `maestri` falhou, com a saída dele em stderr; 4 tela que pede decisão; 5 timeout. Em 4 e 5, as últimas `janela` linhas vão para o stderr. O `recrutar.sh` imprime o nome final, sozinho, na primeira linha do stdout em 0, 4 e 5. Tecla só sai das `teclas` da tabela.
- Possui:
  - `skills/sdd-karazhan/config.json`
  - `skills/sdd-karazhan/lib/maestri.sh`
  - `skills/sdd-karazhan/scripts/recrutar.sh`
  - `skills/sdd-karazhan/scripts/espera.sh`
  - `tests/test_recrutar.sh`
  - `tests/test_espera.sh`
- Aceite: `tests/aceite/test_wp03_recrutar.py`, com `maestri` falso, um teste por critério.
  - tabela do `config.json` como acima
  - recruit com role, ícone e cor de cada papel
  - nome final com `#2` vale para nota, connect e check
  - nota com `--name` e o conteúdo do arquivo
  - ordem: exclude, recruit, note, connect, check
  - `.maestri/` uma vez no exclude comum, também de worktree
  - trust do Claude manda `\e[B\n` uma vez
  - update e trust do Codex mandam as teclas da tabela
  - hooks do Codex manda `\e[B\e[B\n` e segue sem confiar
  - tela de hooks sem `Continue without trusting` sai 4 sem tecla
  - Claude ocioso pelo `shift+tab to cycle`, com `ocupado` vencendo `pronto`
  - tela desconhecida sai 4 sem tecla, com as linhas
  - tela tratada que volta sai 4
  - ocupado até o timeout sai 5
  - tela velha acima da janela é ignorada
  - argumento inválido sai 2 sem chamar o `maestri`
  - recruit que falha sai 3 sem nota
  - espera: ocupado e depois pronto sai 0 sem tecla
  - espera: timeout ocupado sai 5
  - espera: tela da tabela ou desconhecida sai 4 sem tecla
  - `--help` dos dois sai 0
  - a suíte tem os dois testes e `run.sh` sai 0
- Evidência: saída do pytest do oráculo e linhas finais de `bash tests/run.sh`.
- Depende de: nenhuma (paths disjuntos das WP-01 e WP-02).

## WP-04 — documentação, migração e versão 0.1.4

- Objetivo: a prosa passa a usar os três scripts e a raiz estável; versão 0.1.4.
- `references/recrutamento.md`:
  - Roles: `SK` é o caminho do link (`${SDD_SK_LINK:-$HOME/.claude/sdd-karazhan/sk}`), nunca o caminho do cache; criar e comparar roles com ele.
  - Comandos: `recrutar.sh` como caminho padrão, com as telas, as teclas, os códigos de saída e a regra de nunca aceitar hooks; `espera.sh` antes de ler um retorno; os comandos `maestri` à mão ficam como alternativa.
  - Nota: `nota.sh` produz o texto; o Orchestrator cria a nota com `maestri note create --name` ou `note write`.
- `references/ciclo.md`: o passo 1 diz que o `inventario.sh` mantém o link e que os agentes recebem caminhos sob ele.
- README: cita os três scripts.
- CHANGELOG: `## 0.1.4` com seção de migração. Roles antigos com caminho de versão são reescritos uma vez, só com o ok do usuário (`maestri role write` continua só com o usuário).
- Versão 0.1.4 em `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json` e `tests/test_manifests.sh`.
- Os limites do `test_docs.sh` continuam valendo, inclusive `maestri recruit` antes de `maestri note create` no `recrutamento.md`.
- Possui:
  - `skills/sdd-karazhan/references/recrutamento.md`
  - `skills/sdd-karazhan/references/ciclo.md`
  - `README.md`
  - `CHANGELOG.md`
  - `.claude-plugin/**`
  - `tests/test_manifests.sh`
  - `tests/test_docs.sh`
- Aceite: `tests/aceite/test_wp04_docs_versao.py`, um teste por critério.
  - versão 0.1.4 nos manifests e no `test_manifests.sh`
  - CHANGELOG com `## 0.1.4`, migração, `role write`, o link e os três scripts
  - `recrutamento.md`: `SK=` com o link e sem caminho de cache
  - `recrutamento.md` cita `recrutar.sh`, `espera.sh`, `nota.sh`, `SDD_SK_LINK`, hooks e tela desconhecida
  - `ciclo.md` cita o link
  - README cita os três scripts
  - `run.sh` sai 0
- Evidência: saída do pytest do oráculo e linhas finais de `bash tests/run.sh`.
- Depende de: WP-01, WP-02, WP-03.
