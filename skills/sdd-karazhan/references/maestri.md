# Modo Maestri (legado)

Lido só com `modo: maestri`. A nota por agente, os subagentes e o modo subagente ficam em `references/recrutamento.md`.

Equivalências com o Orca:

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

## Pergunta única do `karazhan.json`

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

## Antes de recrutar

```bash
maestri list          # agentes, notas e conexões
maestri role list     # roles por papel já criados (Global ou do workspace)
```

Nome de cada agente: o da folha, que já vem do `pick-name.sh` (o personagem, inicial maiúscula: `Grom`). Para papel extra: `scripts/pick-name.sh <orch|arch|rec|bld|rev|git>`. No canvas, o nome do terminal é o personagem e o badge é o papel.

## Roles: um por papel, criados uma vez por máquina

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

## Nome e role do Orchestrator

No passo 1 do ciclo: se o `You:` de `maestri list` já é um nome do pool `orch` (sem diferenciar maiúsculas), use-o; senão sorteie com `pick-name.sh orch` e renomeie-se com `maestri arrange "<nome atual>" --name "<Nome>"` (sem reinício), avisando o usuário numa linha e usando o nome devolvido se vier `#2`. Garanta o role global `Orchestrator` (criação: seção Roles). Sem a linha `Orchestrator: <Nome> — role Orchestrator: atribuído|recusado (usuário, <data>)` em `.claude/specs/equipe.md` (acima da tabela; crie o arquivo como o `scaffold.sh` se faltar), pergunte uma vez: o role só se atribui pelo app (o Maestri recusa em si mesmo; reinicia o terminal). Registre `atribuído` assim que ele disser que vai atribuir, `recusado` se negar; "depois" não registra. Com a linha, não pergunte. Sem o role, siga. Modo subagente: só o sorteio. Em detalhe:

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

## Comandos

Caminho padrão: `scripts/recrutar.sh`. Por agente, ele recruta com o role, ícone e cor do papel; lê o nome final no stdout do `recruit` (pode vir `<Nome> #2`); garante `.maestri/` no `info/exclude` do repo; cria a nota `tasks-<nome final>` com o conteúdo do arquivo `--nota` (o texto sai do `nota.sh`, `references/recrutamento.md`, seção Uma nota por agente); conecta; e lê a tela (`maestri check`) até o agente ficar ocioso, isto é, duas leituras seguidas em pronto.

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

## Dispensar agente

Dispensar sai em par: terminal e nota `tasks-<Nome>`. O ok do usuário para dispensar vale para os dois, sem pergunta à parte. A nota sai primeiro: depois do `dismiss` ela fica órfã, fora do alcance do CLI, e só o usuário consegue tirar do canvas.

```bash
maestri list                          # nome exato do agente e da nota
maestri note delete "tasks-Grom"      # a nota do agente, antes do terminal
maestri dismiss "Grom"
```

- Só a `tasks-<Nome>` do agente dispensado. Ficam a nota de quem continua (Reviewer até o pouso, Builder que segue na WP depois da caracterização), a `painel-NNN-slug` e qualquer nota que o usuário criou.
- Nota que não aparece em `maestri list` ou `note delete` com erro: siga com o `dismiss` e diga no retorno qual nota ficou para o usuário apagar.
- Builder trocado (decisão do usuário, `references/ciclo.md` §6): o antigo sai com a nota dele; o novo já tem a própria `tasks-<Nome>`.
- Modo subagente não tem nota: nada a apagar.

## Delegar e acompanhar

```bash
maestri ask "Grom" "Objetivo: ... | WP: WP-01 | Fronteira: só os paths da nota | Retorno: bloco fixo do role"
"$SK/scripts/espera.sh" "Grom"   # antes de ler o retorno: ocioso, com as últimas linhas da tela
maestri check "Grom"
maestri notify "Onda 1 pronta para checkpoint"
```

`espera.sh` saiu 4 ou 5: leia o stderr, não tome a tela como retorno. Case cada resposta pelo nome do agente. Retorno fora do bloco fixo: peça de novo no formato.
