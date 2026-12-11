# Recrutamento

Carregue no passo 1 (no Orca, a seção Modo Orca) e no passo 5 do ciclo. A skill nunca escolhe modelo, comando ou flag de bypass: usa só o que o usuário gravou no `karazhan.json` (`orca.tiers` no Orca; `presets`, sobre `maestri preset list`, no Maestri).

Primeiro o modo Orca, o principal. Uma nota por agente vale para o Maestri e para o Orca (o texto sai do `nota.sh` nos dois); as duas últimas, para os subagentes de qualquer modo e para o modo subagente.

Modo Maestri (legado): `references/maestri.md`, lido só com `modo: maestri`.

## Modo Orca

Modo principal (`sdd_modo` imprime `orca`). O Orchestrator é a sessão do usuário no Orca, que coordena; todo terminal da folha vira worker do Orca, e o Git Manager é subagente. Retorno do worker, hooks, permissões e pré-requisitos: `references/orca.md`. Não há role global (o texto do role vai na spec do worker), `espera.sh`, tela a tratar nem nota no canvas.

Pré-requisitos do usuário, que a skill nunca grava: Codex em "Approve for me" (Settings > Agents), nunca full-access; a regra de execpolicy em `~/.codex/rules/default.rules`; as regras sugeridas de `/permissions`. Hooks ficam no padrão e nunca são confiados por padrão; o trust de pasta num worktree novo o usuário aceita na aba do worker.

### Pergunta única de `orca.tiers`

Uma vez por máquina, rode `orca agent installed` e `orca agent models` e pergunte ao usuário, numa só mensagem, o modelo e o esforço de cada `agente/tier` que as folhas usam. Grave em `orca.tiers` do `.claude/specs/karazhan.json` (o `scaffold.sh` já cria a chave vazia):

```json
{"orca": {"tiers": {"claude/capaz": {"model": "<id>", "effort": "high"}, "codex/capaz": {"model": "<id>", "effort": "high"}}}}
```

Tier sem entrada não passa `--model` e usa o padrão do agente. O Git Manager, subagente, não entra em `orca.tiers`. Na folha e em `equipe.md`, `agente/tier` (`codex/capaz`) fica no lugar do preset. Codex fora de `orca agent installed`: `Reviewer: NÃO CONVOCADO (sem Codex)` e pergunte.

### Papéis

Forma, agente e tier saem da tabela `orca.papeis` do `config.json`, não de código:

| Papel | Forma | Agente | Tier |
|---|---|---|---|
| Architect | worker | claude | capaz |
| Builder | worker | claude | capaz |
| Reviewer | worker | codex | capaz |
| Git Manager | subagente | claude | barato (Haiku) |
| UIUX Reviewer (`uiux-reviewer`) | worker | claude | capaz |

- `--tier` troca o tier da tabela (Builder `medio`, pela folha).
- Papel novo é uma linha nova nessa tabela, sem mudar script. O nome de exibição vem do campo `rotulo` da entrada (sem ele, a chave): a entrada `uiux-reviewer` tem `"rotulo": "UIUX Reviewer"`, usado no `--display-name` e no `--task-title`.
- UIUX Reviewer: só com `ui: sim` no `toca-ui.sh`, sempre Claude `capaz`, nunca Codex; `--contingencia-claude` sai 2, porque o papel já é Claude. Gatilho, momentos e rodadas: `references/revisao-ui.md`.
- Papel `subagente` não sobe worker: `recrutar.sh "Git Manager" ...` sai 2 e diz que é subagente. Convoque-o como na seção Subagentes.
- Reviewer: sempre Codex. Contingência, nunca padrão: só com o sim explícito do usuário, `--contingencia-claude` com um `--tier` de modelo diferente do Builder, e a degradação vai para `decisoes.md`.

### Recrutar

Ordem por andar, no checkout principal:

1. Run, uma vez por andar: `orca orchestration run-create --environment local --objective "NNN-slug"`.
2. O Git Manager cria os worktrees com `worktree.sh` (`references/ciclo.md`, passo 5).
3. Nome: o da folha (`pick-name.sh <prefixo>`).
4. Nota: o texto sai do `nota.sh`, igual ao Maestri (seção Uma nota por agente), num arquivo.
5. `recrutar.sh`, um worker por vez:

```bash
SK="${SDD_SK_LINK:-$HOME/.claude/sdd-karazhan/sk}"
"$SK/scripts/nota.sh" builder WP-01 --tasks "<abs>/tasks.md" --orch "Antonidas" --git "Gazlowe" > "$TMPDIR/nota-WP-01"
"$SK/scripts/recrutar.sh" Builder "Grom" --dir "<worktree da WP>" --nota "$TMPDIR/nota-WP-01" --titulo "001 WP-01"
# com ui: sim, depois do ok do Reviewer de código na WP:
"$SK/scripts/nota.sh" ui WP-01 --tasks "<abs>/tasks.md" --orch "Antonidas" --git "Gazlowe" > "$TMPDIR/nota-ui-WP-01"
"$SK/scripts/recrutar.sh" uiux-reviewer "Cenarius" --dir "<worktree ui>" --nota "$TMPDIR/nota-ui-WP-01" --titulo "001 WP-01"
# stdout: o nome na primeira linha e o dispatchId na segunda; os dois vão para equipe.md
```

O script monta a `--spec-file` (role com `<SK>` trocado pelo link, a nota literal e o bloco "Retorno no Orca" de `references/orca.md`), dá o nome no worktree com `orca worktree set --worktree path:<dir> --display-name "Grom · Builder"` (o `worker-start` não leva `--display-name`; falha aqui só avisa no stderr) e sobe o worker:

```
orca orchestration worker-start --spec-file <arquivo> --agent claude --worktree path:<dir> --task-title "001 WP-01 Builder" [--model <id> --effort <esforço>] --environment local --json
```

Antes de um worker Codex, confere a regra de execpolicy (`codex execpolicy check`) e, se faltar, avisa no stderr com a linha a acrescentar; nunca grava em `~/.codex`. Nunca passa `--dangerously-bypass-approvals-and-sandbox` nem `--dangerously-bypass-hook-trust`.

- `--dir`: Builder no worktree da WP; Reviewer no `<repo>-NNN-slug-rev` e UIUX Reviewer no `<repo>-NNN-slug-ui`, os dois desanexados e únicos no andar; Architect na raiz do repo. O UIUX Reviewer sai com o nome "Cenarius · UIUX Reviewer" e o título "001 WP-01 UIUX Reviewer".
- Saídas: `0` ok; `2` argumento inválido ou papel subagente, sem chamar o `orca`; `3` o `orca` falhou, com a saída no stderr.
- `equipe.md`: `Orchestrator: <Nome>` acima da tabela (a linha do role Orchestrator não se aplica); por worker, `agente/tier` e o `dispatchId` na coluna Preset (`codex/capaz · <dispatchId>`).

### Delegar e acompanhar

- A delegação já vai na spec do worker: não mande mensagem à parte.
- Reviewer e UIUX Reviewer: um worker novo a cada WP (`recrutar.sh`, no worktree `rev` ou `ui`, que continua único no andar); o da WP anterior sai sem pedir ok.
- Nota reescrita (rodada 2 da mesma WP, ao mesmo worker; Builder depois da caracterização): `"$SK/scripts/delegar.sh" <dispatchId> --wp WP-NN --nota <arquivo>`. Worker parado recebe como Task de continuação, no mesmo worktree. Saídas 0, 2 e 3, como o `recrutar.sh`.
- Sem polling: `worker_done`, `escalation` e `ask` acordam o Orchestrator. Saída do worker: `orca orchestration worker-read --dispatch <id>`; estado: `worker-show`. Retorno fora do bloco fixo: peça de novo no formato.
- Primeira escalação "Worker stopped without reporting" de um Codex recém-aberto: ignore se o worker seguir (`references/orca.md`).
- Worker parado esperando aprovação não é falha: diga ao usuário qual aba precisa dele.
- `Depende de` não vira `--deps`: só o `aprovado` do Reviewer libera a próxima onda.
- Reprovou na rodada 1: a devolução ao mesmo Builder é a nota de `nota.sh builder WP-NN ... --rodada 2 --defeitos <arquivo> --sha <SHA>`, pelo `delegar.sh`; ao mesmo Reviewer, `nota.sh reviewer WP-NN ... --rodada 2 --defeitos <arquivo> --sha <SHA2> --desde <SHA1>`. Regra de rodadas: `references/ciclo.md` §6, "Rodadas de revisão".
- Dispensar: `orca orchestration worker-stop --dispatch <id> --environment local` (ativo) ou `worker-release` (parado). O Builder de uma WP pousada sai sem pedir ok, com o worktree e a branch dela, na limpeza do `references/ciclo.md` §7 (com as exceções de lá), e o Reviewer de WP terminada também; os outros workers (o Builder trocado pelo usuário, por exemplo) saem a qualquer momento, com o ok do usuário. Só os worktrees `rev` e `ui` esperam o pouso do andar, também com o ok.

## Uma nota por agente

Todo terminal recrutado tem a nota `tasks-<Nome>`, conectada a ele. É a única fonte do que é do agente. Primeira linha, em todas: `Orchestrator: <nome> · Git Manager: <nome>`. Depois, por papel:

- Builder: o bloco da WP copiado de `tasks.md` (objetivo, possui, fora de escopo, aceite, evidência), com `Possui:` como os paths; o caminho absoluto de `spec.md` e a âncora `## WP-NN — título` (só essa seção); os caminhos absolutos de `bloqueios.md` e `decisoes.md`; o comando exato `<SK>/scripts/wp-check.sh WP-NN --tasks <abs>/tasks.md`, sem flag (só o aceite da WP); a base do diff (`feat/NNN-slug`).
- Reviewer: o mesmo, sem `decisoes.md`, com `--regressao` no comando, rodado depois do merge de integração do Git Manager.
- Architect: o slug `NNN-slug`, o caminho do mapa e os de `bloqueios.md` e `decisoes.md`.
- Git Manager: o slug e as WPs da onda, cada uma com paths (csv) e worktree.

Builder, Reviewer e pouso: o texto sai do `scripts/nota.sh`, nunca montado à mão. Para Builder e Reviewer, ele copia o bloco da WP de `tasks.md` e a seção da WP de `spec.md` literalmente; a nota do pouso não leva bloco nem seção, só o cabeçalho, `WP: andar (pouso)`, Spec, Bloqueios, o `wp-check` com `--tudo`, o critério e a Base. Nos três, o `wp-check` vai sob o link (`<link>/scripts/wp-check.sh`). Só imprime no stdout; quem cria a nota é o Orchestrator: pelo `recrutar.sh --nota <arquivo>` (que roda `maestri note create --name`), à mão com `maestri note create --name "tasks-<Nome>" "<texto>"`, ou, para nota que já existe, `maestri note write "tasks-<Nome>" "<texto>"`.

```bash
SK="${SDD_SK_LINK:-$HOME/.claude/sdd-karazhan/sk}"
"$SK/scripts/nota.sh" builder WP-01 --tasks "<abs>/tasks.md" --orch "Antonidas" --git "Gazlowe"    # sem flag no wp-check
"$SK/scripts/nota.sh" reviewer WP-01 --tasks "<abs>/tasks.md" --orch "Antonidas" --git "Gazlowe"   # --regressao, sem Decisões
"$SK/scripts/nota.sh" pouso WP-01 --tasks "<abs>/tasks.md" --orch "Antonidas" --git "Gazlowe"      # --tudo, sem bloco nem seção
```

Sai 2, com stdout vazio, se o papel é inválido, falta argumento, `tasks.md` ou `spec.md` não existe, a WP não está no `tasks.md`, a seção da WP não está na spec (só para `builder` e `reviewer`; o `pouso` exige `spec.md` e a WP no `tasks.md`, mas dispensa a seção) ou `<link>/scripts/wp-check.sh` não existe (rode o `inventario.sh` para criar o link). Não crie nota com saída vazia.

Exemplo, `tasks-Grom` (saída do `nota.sh builder`):

```
Orchestrator: Antonidas · Git Manager: Gazlowe
### WP-01 — filtro por empresa
- Possui: pkg/relatorio.py, tests/test_relatorio.py
- Objetivo: ... · Fora de escopo: ... · Aceite: ... · Evidência: ...
Spec: /abs/repo/.claude/specs/current/001-filtro/spec.md, seção "## WP-01 — filtro por empresa"
## WP-01 — filtro por empresa
...
Bloqueios: /abs/repo/.claude/specs/bloqueios.md
Decisões: /abs/repo/.claude/specs/decisoes.md
wp-check: /Users/<você>/.claude/sdd-karazhan/sk/scripts/wp-check.sh WP-01 --tasks /abs/repo/.claude/specs/current/001-filtro/tasks.md
Base: feat/001-filtro
```

- Builder: uma WP por Builder por andar. Nova WP é novo agente, novo worktree, novo `.sdd-role` e nova nota. Exceção: depois da caracterização (WP-01), o mesmo Builder segue com a WP do módulo no mesmo worktree e branch; o Git Manager reinstala a guarda com os paths da nova WP e só a nota é reescrita (`maestri note write "tasks-<Nome>" "$("$SK/scripts/nota.sh" builder WP-NN ...)"`). Role, terminal e worktree continuam (`references/ciclo.md`, passo 5).
- Reviewer: um worker novo a cada WP, com a nota da WP; a da rodada 2 vai ao mesmo worker (`nota.sh reviewer WP-NN ... --rodada 2 --defeitos <arquivo> --desde <SHA1>`). No Maestri: `references/maestri.md`.
- Pouso do andar: a nota do Reviewer sai do `nota.sh pouso`: `WP: andar (pouso)`, o comando `wp-check.sh WP-NN --tasks <abs> --tudo` (qualquer WP), diff vazio esperado, e o critério: aprovar = `aceite: ok` com `--tudo` e `testes: ok`.
- Leitura: `maestri note read "tasks-<Nome>"`.

## Subagentes (Git Manager e Recon sempre; Architect conforme a folha)

Vale nos três modos. No Maestri e no modo subagente, o UIUX Reviewer também é subagente (Claude `capaz`, no worktree `ui`): o Maestri não ganha o papel, e `recrutar.sh uiux-reviewer` ali sai 2 sem chamar o `maestri`. Prompt do subagente = role com `<SK>` preenchido (`sed "s|<SK>|$SK|g" "$SK/agents/<arquivo>.md"`) + mensagem de delegação com o nome sorteado, o conteúdo que iria na nota e as quatro linhas. Use o tier da folha (Git Manager: claude/barato, Haiku); registre em `equipe.md` igual a um terminal. O Git Manager roda no checkout do Orchestrator, com as permissões da sessão dele, e continua o único dono do git.

## Modo subagente (sem Orca nem `maestri`)

- Descoberta: a sessão principal conversa com o usuário e passa as respostas ao subagente Architect, que só escreve a spec.
- Builder e Git Manager: subagentes do Claude Code, com o role como prompt. O Builder recebe o caminho absoluto do worktree e edita só ali.
- Reviewer: não há Codex. Subagente Claude em modelo diferente do Builder; registre em `decisoes.md` como degradação.
- Guardrails: só `pre-commit` e `wp-check.sh`; o `path-guard` não se aplica, porque subagentes compartilham o cwd da sessão.
- Nomes em uso: `equipe.md`. Painel: `.claude/specs/painel.md` (o `painel.sh --publicar` decide sozinho).
- Anuncie o modo e as degradações na primeira linha do relatório.
