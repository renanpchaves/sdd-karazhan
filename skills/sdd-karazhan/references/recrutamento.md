# Recrutamento

Carregue no passo 1 (no Orca, a seção Modo Orca; no Maestri, as seções Roles e Nome e role do Orchestrator) e no passo 5 do ciclo. A skill nunca escolhe modelo, comando ou flag de bypass: usa só o que o usuário gravou no `karazhan.json` (`orca.tiers` no Orca; `presets`, sobre `maestri preset list`, no Maestri).

Primeiro o modo Orca, o principal. Depois vêm as seções do modo Maestri (legado, ainda suportado), marcadas no título. Uma nota por agente vale para o Maestri e para o Orca (o texto sai do `nota.sh` nos dois); as duas últimas, para os subagentes de qualquer modo e para o modo subagente.

## Modo Orca

Modo principal (`sdd_modo` imprime `orca`). O Orchestrator é a sessão do usuário no Orca, que coordena; todo terminal da folha vira worker do Orca, e o Git Manager é subagente. Retorno do worker, hooks, permissões e pré-requisitos: `references/orca.md`. Não há role global (o texto do role vai na spec do worker), `espera.sh`, tela a tratar nem nota no canvas.

Pré-requisitos do usuário, que a skill nunca grava: Codex em "Approve for me" (Settings > Agents), nunca full-access; a regra de execpolicy em `~/.codex/rules/default.rules`; as regras sugeridas de `/permissions`. Hooks ficam no padrão e nunca são confiados por padrão; o trust de pasta num worktree novo o usuário aceita na aba do worker.

| Maestri | Orca |
|---|---|
| `maestri list` para escolher o modo | `sdd_modo`: variáveis `ORCA_*` e `orca status` |
| `You:` de `maestri list` e `arrange` | sem nome no Orca: `Orchestrator: <Nome>` em `equipe.md`, ou `pick-name.sh orch`; nada é renomeado |
| `maestri list` para nomes em uso | `pick-name.sh`, que lê `orca orchestration worker-list` e `equipe.md` |
| `maestri preset list` + `presets` | `orca agent installed` e `orca agent models`, traduzidos por `orca.tiers` |
| `maestri role create/write/delete` | nenhum: o role vai no início da `--spec-file` |
| `maestri recruit --icon --color` | `recrutar.sh`: `orca worktree set --display-name "<Nome> · <Papel>"` e `orca orchestration worker-start` |
| nota `tasks-<Nome>` + `connect` | a spec do Task do worker (role, nota e bloco "Retorno no Orca") |
| `maestri note write` (nota reescrita) | `delegar.sh`: `orca orchestration send --type handoff --body-file` |
| `maestri ask --raw` (trust, hooks) | nenhum: o usuário aprova na aba do worker |
| `espera.sh` e `maestri check` | sem polling: `worker_done`, `escalation` e `ask` acordam o Orchestrator |
| `maestri notify` e nota `painel-NNN-slug` | relatório no chat; `painel.sh --publicar` grava `painel.md` e comenta o worktree |
| `maestri note delete` + `dismiss` | `worker-stop` (ativo) ou `worker-release` (parado); não há nota a apagar |
| `.worktrees/WP-NN`, `.worktrees/rev` e `.worktrees/ui` | `worktree.sh`: `<repo>-NNN-slug-WP-NN`, `<repo>-NNN-slug-rev` e `<repo>-NNN-slug-ui`, em `~/orca/workspaces/<repo>/` |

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
- Nota reescrita (Reviewer e UIUX Reviewer a cada WP; Builder depois da caracterização): `"$SK/scripts/delegar.sh" <dispatchId> --wp WP-NN --nota <arquivo>`. Worker parado recebe como Task de continuação, no mesmo worktree. Saídas 0, 2 e 3, como o `recrutar.sh`.
- Sem polling: `worker_done`, `escalation` e `ask` acordam o Orchestrator. Saída do worker: `orca orchestration worker-read --dispatch <id>`; estado: `worker-show`. Retorno fora do bloco fixo: peça de novo no formato.
- Primeira escalação "Worker stopped without reporting" de um Codex recém-aberto: ignore se o worker seguir (`references/orca.md`).
- Worker parado esperando aprovação não é falha: diga ao usuário qual aba precisa dele.
- `Depende de` não vira `--deps`: só o `aprovado` do Reviewer libera a próxima onda.
- Dois erros: o Builder antigo recebe `orca orchestration send --interrupt` com "pare de editar"; o novo é outro `recrutar.sh` no mesmo worktree.
- Dispensar: `orca orchestration worker-stop --dispatch <id> --environment local` (ativo) ou `worker-release` (parado). O Builder de uma WP pousada sai sem pedir ok, com o worktree e a branch dela, na limpeza do `references/ciclo.md` §7 (com as exceções de lá); os outros workers (o Builder substituído no meio da WP, por exemplo) saem a qualquer momento, com o ok do usuário. Só os worktrees `rev` e `ui` esperam o pouso do andar, também com o ok.

## Pergunta única do `karazhan.json` (modo Maestri)

Na primeira sessão do workspace, rode `maestri preset list` e, numa só mensagem, pergunte ao usuário a família (`claude` ou `codex`) e o tier (`barato`, `medio` ou `capaz`) de cada preset. Grave em `.claude/specs/karazhan.json`:

```json
{
  "presets": {
    "cc-opus": {"family": "claude", "tier": "capaz"},
    "cc-haiku": {"family": "claude", "tier": "barato"},
    "codex-high": {"family": "codex", "tier": "capaz"}
  },
  "config": {},
  "brain_dir": null
}
```

Nas sessões seguintes, pergunte só pelos nomes novos de `maestri preset list` que não estão em `presets`. Não reabra os já gravados.

## Antes de recrutar (modo Maestri)

```bash
maestri list          # agentes, notas e conexões
maestri role list     # roles por papel já criados (Global ou do workspace)
```

Nome de cada agente: o da folha, que já vem do `pick-name.sh` (o personagem, inicial maiúscula: `Grom`). Para papel extra: `scripts/pick-name.sh <orch|arch|rec|bld|rev|git>`. No canvas, o nome do terminal é o personagem e o badge é o papel.

## Roles: um por papel, criados uma vez por máquina (modo Maestri)

O role diz só o papel. Tudo que é do agente (WP, paths, Orchestrator, Git Manager, comando do `wp-check.sh`) vai na nota `tasks-<Nome>`. O único placeholder dos `agents/*.md` é `<SK>`, o mesmo para a máquina.

| Role (`--role`) | Arquivo |
|---|---|
| `Orchestrator` | `agents/orchestrator.md` |
| `Architect` | `agents/architect.md` |
| `Builder` | `agents/builder.md` |
| `Reviewer` | `agents/reviewer.md` |
| `Git Manager` | `agents/git-manager.md` |

Roles de versão anterior que `maestri role list` ainda mostrar (global `Engineer`; por agente, no formato antigo `<papel>-<nome>`, da v0.1.0): liste-os ao usuário e pergunte. Só com o ok dele, `maestri role delete "<Nome>"` (destrutivo; nunca sozinho, nunca com `--force` por conta própria).

Subagente (o Recon sempre) não usa role do Maestri. `SK` vale só na chamada do shell em que foi definido: defina-o junto com os comandos que o usam.

`SK` é o caminho do link estável da skill, `${SDD_SK_LINK:-$HOME/.claude/sdd-karazhan/sk}`, que o `inventario.sh` mantém (passo 1). Nunca o caminho do cache do plugin: ele leva a versão e some na atualização, e o role ficaria apontando para scripts que não existem mais. Crie e compare roles sempre com o link.

Para cada papel com terminal na folha (e `Orchestrator`) que `maestri role list` não lista:

```bash
SK="${SDD_SK_LINK:-$HOME/.claude/sdd-karazhan/sk}"   # link estável; o inventario.sh o mantém
maestri role create "Architect" "$(sed "s|<SK>|$SK|g" "$SK/agents/architect.md")" --scope global
maestri role create "Builder" "$(sed "s|<SK>|$SK|g" "$SK/agents/builder.md")" --scope global
```

Listado: reaproveite, não crie de novo. Antes de recrutar, confira se o texto está em dia: compare o `maestri role show "<Papel>"` inteiro com a saída de `sed "s|<SK>|$SK|g" "$SK/agents/<arquivo>.md"` (texto diferente: plugin atualizado, role gravado com o caminho de versão do cache, ou de outra origem). O role é global, então nunca rode `maestri role write` sem o usuário: mostre o diff dos dois textos e pergunte. Recomende reescrever só quando `maestri list` não mostrar recruta vivo com aquele role, porque reescrever pode reiniciá-lo. Com o sim do usuário: `maestri role write "<Papel>" "$(sed "s|<SK>|$SK|g" "$SK/agents/<arquivo>.md")"`. Sem o sim, não recrute com esse role: o usuário decide (entrada em `bloqueios.md`).

Exceção, o role `Orchestrator`: reescrevê-lo reinicia o terminal do próprio Orchestrator se ele tiver esse role. Mostre o diff, pergunte, e prefira reescrever entre sessões. A cláusula "não recrute com esse role" não vale para ele: sem o sim do usuário, siga com o role como está.

## Nome e role do Orchestrator (modo Maestri)

Só no modo Maestri. O nome do Orchestrator é estável entre sessões: se o `You:` de `maestri list` já é um nome do pool `orch` de `roster.json` (sem diferenciar maiúsculas), use-o. Senão sorteie com `pick-name.sh orch` e renomeie o próprio terminal, sem reinício:

```bash
maestri arrange "<nome atual do You:>" --name "Antonidas"
```

Avise o usuário numa linha. Se a resposta disser que o nome foi trocado (`Antonidas #2`, nome tomado), use o nome devolvido. Só `--name`: ícone e cor do terminal do Orchestrator são do usuário.

O Maestri recusa `role assign` em si mesmo (`Cannot perform this action on yourself`). Garanta o role global `Orchestrator` (seção Roles). Não dependa do formato de `maestri list` para saber se o seu terminal já o tem: a fonte é `.claude/specs/equipe.md`, numa linha logo abaixo do título, acima da tabela:

```
Orchestrator: <Nome> — role Orchestrator: atribuído (usuário, <data>)
Orchestrator: <Nome> — role Orchestrator: recusado (usuário, <data>)
```

- Com qualquer das duas linhas para o seu nome atual, nunca pergunte.
- Sem elas, pergunte ao usuário, uma vez: peça que atribua o role pelo app ("Editar responsabilidade"), de preferência antes de começar o trabalho ou entre sessões, porque reinicia o terminal.
- Respondeu que vai atribuir agora: registre `atribuído` na hora, antes do reinício. Recusou: registre `recusado`. Só "depois" ou "mais tarde": não registre e pergunte de novo na próxima sessão.
- `equipe.md` ainda não existe (o passo 1 vem antes do `scaffold.sh`): crie-o com o mesmo conteúdo do `scaffold.sh`, com a linha de registro acima da tabela. O `scaffold.sh` nunca sobrescreve.

```
# Equipe

Orchestrator: <Nome> — role Orchestrator: atribuído (usuário, <data>)

Uma linha por agente: nome, papel, preset, paths possuídos e andar.

| Nome | Papel | Preset | Possui | Andar |
|---|---|---|---|---|
```

Sem o role, siga normalmente. A linha do Orchestrator fica em `equipe.md` ao liberar nomes no pouso.

## Comandos (modo Maestri)

Caminho padrão: `scripts/recrutar.sh`. Por agente, ele recruta com o role, ícone e cor do papel; lê o nome final no stdout do `recruit` (pode vir `<Nome> #2`); garante `.maestri/` no `info/exclude` do repo; cria a nota `tasks-<nome final>` com o conteúdo do arquivo `--nota` (o texto sai do `nota.sh`, seção Uma nota por agente); conecta; e lê a tela (`maestri check`) até o agente ficar ocioso, isto é, duas leituras seguidas em pronto.

```bash
SK="${SDD_SK_LINK:-$HOME/.claude/sdd-karazhan/sk}"
"$SK/scripts/nota.sh" builder WP-01 --tasks "<abs>/tasks.md" --orch "Antonidas" --git "Gazlowe" > "$TMPDIR/nota-WP-01"
"$SK/scripts/recrutar.sh" Builder "Grom" --preset "<preset>" --dir "<worktree da WP>" --nota "$TMPDIR/nota-WP-01"
# primeira linha do stdout: o nome final (Grom, ou Grom #2); use-o em equipe.md e na delegação
```

Telas que pedem decisão, da tabela `maestri.telas` do `config.json` (lida só nas últimas `maestri.janela` linhas da tela). O script manda as teclas de cada tela uma vez; se a mesma tela volta, sai 4:

| Tela | Trechos (todos) | Teclas |
|---|---|---|
| `hooks_codex` | `Hooks need review`, `Continue without trusting` | `\e[B\e[B\n` (opção 3, segue sem confiar) |
| `trust_claude` | `trust`, `No, exit` | `\e[B\n` |
| `trust_codex` | `trust`, `No, quit` | `\n` |
| `update_codex` | `Update available`, `Skip` | `\e[B\n` |

- Hooks nunca são aceitos: a tecla escolhe continuar sem confiar. Tela de hooks sem `Continue without trusting` é tela desconhecida, sem tecla. Não edite a tabela para aceitar hooks.
- Tela desconhecida (nem tabela, nem ocupado, nem pronto até o prazo): o script não manda tecla e sai 4. Leia as linhas no stderr, decida com o usuário e trate à mão (`maestri ask "<Nome>" --raw "<teclas>"`); depois, `espera.sh`.
- Texto de tela mudou de versão: corrija os trechos ou as teclas no `config.json`, sem código.

Códigos de saída do `recrutar.sh`:

| Saída | Significado | Stdout / stderr |
|---|---|---|
| `0` | ocioso | nome final |
| `2` | argumento inválido; o `maestri` nem é chamado | mensagem em stderr |
| `3` | um comando do `maestri` falhou | saída do `maestri` em stderr |
| `4` | tela que pede decisão: desconhecida, sem tecla ou repetida | nome final; últimas linhas da tela em stderr |
| `5` | timeout (`--timeout`, padrão `maestri.timeout_recrutar`) | nome final; últimas linhas da tela em stderr |

Em 4 e 5 o agente já está recrutado, com a nota conectada: não recrute de novo, resolva a tela e rode `espera.sh`.

Antes de ler um retorno (depois de `recruit` à mão, de um `ask` de delegação ou de tratar uma tela), espere o agente ficar ocioso:

```bash
"$SK/scripts/espera.sh" "Grom"            # --timeout s (padrão maestri.timeout_espera), --intervalo s
```

O `espera.sh` nunca manda tecla. Sai 0 ocioso, com as últimas linhas da tela no stdout; 2 argumento inválido; 3 `maestri` falhou; 4 tela da tabela ou tela desconhecida; 5 timeout. Em 4 e 5, as linhas vão para o stderr.

Alternativa à mão, quando o script não serve (depuração, ou saída 3 que exige olhar passo a passo): recrute com o role, ícone e cor do papel; leia o nome final na resposta; crie a nota com o nome final; conecte; trate as telas como na tabela acima, nunca aceitando hooks; e rode `espera.sh`. Architect `Alexstrasza` (terminal) e Builder `Grom`:

```bash
maestri recruit "Alexstrasza" --preset "<preset>" --role "Architect" --dir "<raiz do repo>" --icon pencil.and.ruler --color purple
# nome final na resposta (ex.: Alexstrasza, ou Alexstrasza #2): use-o abaixo
maestri note create --name "tasks-Alexstrasza" "<conteúdo da nota>"
maestri connect "Alexstrasza" "tasks-Alexstrasza"

maestri recruit "Grom" --preset "<preset>" --role "Builder" --dir "<worktree da WP>" --icon hammer --color orange
maestri note create --name "tasks-Grom" "<conteúdo da nota>"
maestri connect "Grom" "tasks-Grom"
```

Ícone e cor por papel, só no terminal que o plugin cria (regra do Maestri: estilize o que você cria):

| Papel | `--icon` | `--color` |
|---|---|---|
| Architect | `pencil.and.ruler` | `purple` |
| Builder | `hammer` | `orange` |
| Reviewer | `shield.checkered` | `red` |
| Git Manager | `gearshape` | `cyan` |
| Recon (só se um dia for terminal; hoje é subagente) | `eye` | `green` |

Nunca reestilize terminal que já estava no canvas (nem o seu) sem pedido do usuário; se pedir: `maestri arrange "<Nome>" --icon <ícone> --color <cor>`. O nome final (com `#2`, se tomado) vale para `tasks-<nome>`, `connect`, `equipe.md` e a delegação.

- `--dir`: Builder no worktree da WP; Reviewer no worktree desanexado `.worktrees/rev` (caminho absoluto), único no andar; Architect na raiz do repo. O Git Manager não tem terminal em nenhum tamanho: é subagente.
- Preset: o da linha `Presets:` da folha. Builder sempre em preset `claude`; Reviewer sempre em preset `codex`.
- `--role` é sempre o papel exato da tabela, com maiúscula e espaço (`"Git Manager"`), nunca o nome do agente.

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
- Reviewer: um por andar, então a nota dele é reescrita a cada WP: `maestri note write "tasks-<Nome>" "$("$SK/scripts/nota.sh" reviewer WP-NN ...)"`.
- Pouso do andar: a nota do Reviewer sai do `nota.sh pouso`: `WP: andar (pouso)`, o comando `wp-check.sh WP-NN --tasks <abs> --tudo` (qualquer WP), diff vazio esperado, e o critério: aprovar = `aceite: ok` com `--tudo` e `testes: ok`.
- Leitura: `maestri note read "tasks-<Nome>"`.

## Dispensar agente (só modo Maestri)

Dispensar sai em par: terminal e nota `tasks-<Nome>`. O ok do usuário para dispensar vale para os dois, sem pergunta à parte. A nota sai primeiro: depois do `dismiss` ela fica órfã, fora do alcance do CLI, e só o usuário consegue tirar do canvas.

```bash
maestri list                          # nome exato do agente e da nota
maestri note delete "tasks-Grom"      # a nota do agente, antes do terminal
maestri dismiss "Grom"
```

- Só a `tasks-<Nome>` do agente dispensado. Ficam a nota de quem continua (Reviewer até o pouso, Builder que segue na WP depois da caracterização), a `painel-NNN-slug` e qualquer nota que o usuário criou.
- Nota que não aparece em `maestri list` ou `note delete` com erro: siga com o `dismiss` e diga no retorno qual nota ficou para o usuário apagar.
- Dois erros: o Builder antigo sai com a nota dele; o novo já tem a própria `tasks-<Nome>`.
- Modo subagente não tem nota: nada a apagar.

## Delegar e acompanhar (modo Maestri)

```bash
maestri ask "Grom" "Objetivo: ... | WP: WP-01 | Fronteira: só os paths da nota | Retorno: bloco fixo do role"
"$SK/scripts/espera.sh" "Grom"   # antes de ler o retorno: ocioso, com as últimas linhas da tela
maestri check "Grom"
maestri notify "Onda 1 pronta para checkpoint"
```

`espera.sh` saiu 4 ou 5: leia o stderr, não tome a tela como retorno. Case cada resposta pelo nome do agente. Retorno fora do bloco fixo: peça de novo no formato.

## Subagentes (Git Manager e Recon sempre; Architect conforme a folha)

Vale nos três modos. No Maestri e no modo subagente, o UIUX Reviewer também é subagente (Claude `capaz`, no worktree `ui`): o Maestri não ganha o papel, e `recrutar.sh uiux-reviewer` ali sai 2 sem chamar o `maestri`. Prompt do subagente = role com `<SK>` preenchido (`sed "s|<SK>|$SK|g" "$SK/agents/<arquivo>.md"`) + mensagem de delegação com o nome sorteado, o conteúdo que iria na nota e as quatro linhas. Use o tier da folha (Git Manager: claude/barato, Haiku); registre em `equipe.md` igual a um terminal. O Git Manager roda no checkout do Orchestrator, com as permissões da sessão dele, e continua o único dono do git.

## Modo subagente (sem Orca nem `maestri`)

- Descoberta: a sessão principal conversa com o usuário e passa as respostas ao subagente Architect, que só escreve a spec.
- Builder e Git Manager: subagentes do Claude Code, com o role como prompt. O Builder recebe o caminho absoluto do worktree e edita só ali.
- Reviewer: não há Codex. Subagente Claude em modelo diferente do Builder; registre em `decisoes.md` como degradação.
- Guardrails: só `pre-commit` e `wp-check.sh`; o `path-guard` não se aplica, porque subagentes compartilham o cwd da sessão.
- Nomes em uso: `equipe.md`. Painel: `.claude/specs/painel.md` (o `painel.sh --publicar` decide sozinho).
- Anuncie o modo e as degradações na primeira linha do relatório.
