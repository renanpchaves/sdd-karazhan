# Modo Orca

Referência do modo Orca (`sdd_modo` imprime `orca`): como o worker devolve o trabalho e o que o usuário prepara antes, para que nenhum worker pare. A skill nunca grava settings, permissões, regras do Codex nem a configuração do Orca; tudo abaixo é pré-requisito do usuário.

## Retorno no Orca

O `recrutar.sh` copia o bloco abaixo, literalmente, no fim da `--spec-file` de cada worker. `--from`, `--task-id` e `--dispatch-id` são os do preâmbulo que o Orca põe antes do Task.

```
Retorno no Orca (o coordenador não vê este terminal; nada de pergunta local nem de polling):
- Fim: grave o bloco de Retorno do seu role (status, evidência, bloqueio, próximo) num arquivo fora do worktree e mande uma vez:
  orca orchestration send --from <terminal> --type worker_done --subject "<WP-NN> <status>" --body-file <arquivo> --task-id <task> --dispatch-id <dispatch> --outcome succeeded
  `--outcome failed` só quando não deu para terminar (sem acesso ao repo, por exemplo). `status: falha` ou `bloqueado` com o trabalho feito continua `succeeded`; o bloco diz o resto.
- Bloqueio que o coordenador precisa destravar antes de você seguir:
  orca orchestration send --from <terminal> --type escalation --subject "Blocked: <motivo>" --body-file <arquivo> --task-id <task> --dispatch-id <dispatch>
- Pergunta (contrato ambíguo, oráculo que parece errado): pergunte e encerre o turno; o Orca o acorda com a resposta.
  orca orchestration ask --from <terminal> --question "<pergunta>"
- Depois do worker_done, volte ao prompt e espere: nota nova chega como Task de continuação, no mesmo worktree.
```

## Reviewer no Orca

O Reviewer (e o UIUX Reviewer) é um worker novo por WP: a rodada 2 da mesma WP vai ao mesmo worker pelo `delegar.sh`; a WP seguinte recruta outro (`recrutar.sh`) e o anterior sai (`worker-stop`/`worker-release`) sem pedir ok, como o Builder de WP pousada. O worktree `rev` (e o `ui`) continua único no andar. Rodadas: `references/ciclo.md` §6.

## UIUX Reviewer no Orca

Com `ui: sim`, o UIUX Reviewer é worker Claude (`capaz`, nunca Codex) no worktree `<repo>-NNN-slug-ui`, recrutado com `recrutar.sh uiux-reviewer` e nomeado "<Nome> · UIUX Reviewer". Devolve pelo bloco acima, com as linhas `defeitos:` e `observações:` do role. Para render e captura, o navegador embutido do Orca vem primeiro; o Playwright fica como alternativa (`references/revisao-ui.md`).

## Hooks e trust

- Os workers sobem com os hooks no padrão. A skill nunca desliga hook, nunca passa `--dangerously-bypass-hook-trust` e nunca confia hook por ninguém.
- Trust de pasta num worktree novo: o usuário confia na aba do worker, na primeira vez. Ninguém aceita trust por tecla: nem o Orchestrator, nem script, nem `orca terminal send`.
- Worker parado esperando aprovação não é falha: o Orchestrator diz ao usuário qual aba precisa dele.

## Permissões do Claude (`/permissions`)

Para o Builder não parar, o usuário libera antes, no `/permissions` do Claude Code, estas seis regras (`<SK>` é o link estável da skill):

- `Bash(<SK>/scripts/wp-check.sh:*)`
- `Bash(orca orchestration send:*)`
- `Bash(orca orchestration ask:*)`
- `Bash(orca orchestration task-update:*)`
- `Bash(python3 -m pytest:*)`
- `Bash(bash tests/run.sh)`

O resto o usuário aprova na aba do worker. Nenhum worker Claude roda em full-access.

## Permissões do Codex: "Approve for me"

- No Orca, em Settings > Agents, o Codex fica em **"Approve for me"** (sandbox `workspace-write` com revisão automática dos pedidos). Nunca em full-access: nada de `--dangerously-bypass-approvals-and-sandbox`.
- O `worker-start` não tem flag de permissão; o worker segue essa configuração.

## Regra de execpolicy do Codex

Em "Approve for me", o sandbox do Codex só deixa o worker falar com o coordenador se esta regra estiver em `~/.codex/rules/default.rules`:

```
prefix_rule(pattern=["orca", ["orchestration", "status", "skills"]], decision="allow", justification="Worker do Orca falando com o coordenador.")
```

- Sem ela, todo `orca` falha com `runtime_access_denied ... (EPERM)`: o Reviewer não lê as mensagens nem manda o `worker_done`, e a orquestração fica em deadlock.
- A regra libera só `orca orchestration`, `orca status` e `orca skills`; o resto do `orca` (`terminal send`, `worktree rm`...) continua no sandbox.
- Conferir: `codex execpolicy check --rules ~/.codex/rules/default.rules orca orchestration check` responde `"decision":"allow"`. O `recrutar.sh` faz essa conferência antes de um worker Codex e avisa no stderr se a regra faltar.

## Escalação falsa na abertura do Codex

Todo Codex aberto pelo Orca recebe um `approv` digitado antes do brief (a seleção do modo de permissão). O agente gasta um turno nisso e o Orca dispara a escalação "Worker stopped without reporting"; o brief chega logo depois. O Orchestrator ignora essa primeira escalação de um Codex recém-aberto se o worker seguir trabalhando, e só a trata como bloqueio se ele continuar parado.
