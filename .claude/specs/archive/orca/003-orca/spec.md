# Spec — 003-orca

> **Spec aprovada pelo usuário em 2026-12-08.** Ele respondeu às 8 perguntas do rascunho e aprovou D1 a D4 como estavam ("de resto: concordo"); as respostas estão em "Respostas do usuário", no fim. Nada foi implementado. Todas as perguntas (A a F) estão respondidas; a A fechou em 2026-12-08 com o teste do coordenador (D5). Oráculo escrito e aprovado pelo usuário em 2026-12-08 (seção "Oráculo", abaixo). Nenhuma WP começou.

## Objetivo

Fazer o sdd-karazhan rodar o time completo dentro do Orca: Builder em Claude e Reviewer em Codex como workers do Orca (`orca orchestration worker-start`), com mensagens, tarefas e worktrees nativos do Orca no lugar do canvas, das notas e do polling de tela do Maestri. O Orca passa a ser o modo principal, e a documentação o põe em primeiro lugar. O Maestri continua suportado como modo legado, e o modo subagente continua como reserva quando não há nenhum dos dois. Fase 3 de `~/Projetos/_orca-migracao/PLANO.md`.

## Base e pré-condições

- **Base: `feat/002-licoes-em-script` (bdc23f3, plugin 0.1.4), não `main`.** A 002 está pousada e ainda sem merge em main. Ela traz `recrutar.sh`, `espera.sh`, `nota.sh`, `lib/maestri.sh`, o link estável `SDD_SK_LINK` e a tabela `maestri` do `config.json`, e esta spec depende de tudo isso. Decisão do usuário: a 003 fica empilhada na `feat/002-licoes-em-script`, sem esperar o merge da 002 em main. Este worktree já está rebaseado nela.
- Levantamento dos usos e mapa completo: `levantamento.md`, nesta pasta. Resumo: 35 arquivos e 247 ocorrências de "maestri" na base 002. Os subcomandos mais usados são `list` (21), `note` (15), `role` (12), `arrange` (7), `recruit` (5), `check` (5) e `preset list` (4).
- O Reviewer **tem** de ser Codex, por decisão do usuário. Para isso, um worker Codex precisa conseguir rodar `orca orchestration send` dentro do sandbox; sem isso o Reviewer não manda o `worker_done`. O Reviewer de código é o único papel em Codex: o Git Manager é subagente Claude (D3). Teste do coordenador em 2026-12-08 (pergunta A, fechada): o Codex em "Approve for me" roda o `orca` sem aprovação, desde que exista uma regra de execpolicy em `~/.codex/rules/default.rules` (D5). Essa regra é pré-requisito do modo Orca.

## Dentro
- skills/sdd-karazhan/lib/common.sh
- skills/sdd-karazhan/lib/orca.sh
- skills/sdd-karazhan/scripts/inventario.sh
- skills/sdd-karazhan/scripts/pick-name.sh
- skills/sdd-karazhan/scripts/painel.sh
- skills/sdd-karazhan/scripts/worktree.sh
- skills/sdd-karazhan/scripts/recrutar.sh
- skills/sdd-karazhan/scripts/delegar.sh
- skills/sdd-karazhan/scripts/scaffold.sh
- skills/sdd-karazhan/config.json
- skills/sdd-karazhan/agents/**
- skills/sdd-karazhan/SKILL.md
- skills/sdd-karazhan/references/orca.md
- skills/sdd-karazhan/references/ciclo.md
- skills/sdd-karazhan/references/recrutamento.md
- skills/sdd-karazhan/references/convocacao.md
- skills/sdd-karazhan/references/painel.md
- tests/lib.sh
- tests/test_inventario.sh
- tests/test_pick_name.sh
- tests/test_worktree_orca.sh
- tests/test_recrutar.sh
- tests/test_delegar.sh
- tests/test_painel.sh
- tests/test_docs.sh
- tests/test_manifests.sh
- tests/test_scaffold.sh
- README.md
- CHANGELOG.md
- .claude-plugin/**

## Fora
- tests/aceite/**
- skills/sdd-karazhan/hooks/**
- hooks/**
- skills/sdd-karazhan/lib/guard.sh
- skills/sdd-karazhan/lib/tasks.sh
- skills/sdd-karazhan/lib/maestri.sh
- skills/sdd-karazhan/scripts/espera.sh
- skills/sdd-karazhan/scripts/nota.sh
- skills/sdd-karazhan/scripts/wp-check.sh
- skills/sdd-karazhan/scripts/donos.sh
- skills/sdd-karazhan/scripts/guard-install.sh
- skills/sdd-karazhan/roster.json

`lib/maestri.sh`, `espera.sh` e `nota.sh` ficam como estão: o modo Maestri continua usando-os, e o modo Orca reaproveita o `nota.sh` sem mudança.

## Decisões

### D1. Detecção do ambiente (aprovada)

Uma função `sdd_modo` em `lib/common.sh` imprime `orca`, `maestri` ou `subagente`. A ordem é esta, e a primeira regra que vale decide:

1. `SDD_MODO` definida e com valor válido: usa o valor. Serve para forçar o modo e para os testes.
2. **Orca**: `ORCA_TERMINAL_HANDLE` ou `ORCA_WORKSPACE_ID` não vazia, `orca` no PATH e `orca status` saindo 0. As variáveis provam que a sessão foi aberta pelo Orca, e o `status` prova que o runtime responde.
3. **Maestri**: `maestri` no PATH e `maestri list` saindo 0 (a regra de hoje).
4. **Subagente**: os demais casos.

- O Orca vem antes do Maestri porque, numa sessão aberta pelo Orca com o Maestri também instalado, o `maestri list` de hoje recrutaria no canvas errado. Hoje isso não acontece nesta máquina só porque o `maestri` não está no PATH das sessões do Orca (conferido em 2026-12-08).
- `inventario.sh` ganha a nona linha, `modo: <orca|maestri|subagente>`. O contrato das "oito linhas" da 002 muda para nove; a nova linha entra no fim, e as oito primeiras não mudam.
- O relatório do Orchestrator continua com o modo e as degradações na primeira linha, agora com três valores.
- Por conferir no piloto: se uma sessão de **chat** do Orca (sem terminal) também exporta `ORCA_WORKSPACE_ID`. Esta sessão de terminal exporta os dois.

### D2. Maestri na transição (aprovada)

- O modo Maestri continua suportado e congelado: nada de feature nova, só correção. Os testes com `maestri` falso continuam.
- O usuário confirmou: o Maestri fica congelado até a Fase 4 da migração e não sai na 003. A remoção é outra feature, depois da Fase 4 do PLANO. Ela leva `lib/maestri.sh`, `espera.sh`, a tabela `maestri` do `config.json`, os roles globais e as seções Maestri de `recrutamento.md`.
- Alternativa rejeitada: remover o Maestri já na 003. Seria mais barato de manter, mas o PLANO deixa o Maestri como reserva até o piloto passar.
- Na documentação, o Maestri aparece como "modo legado, ainda suportado", depois do Orca (WP-06).

### D3. Builder em Claude e Reviewer em Codex como workers do Orca; Git Manager subagente (aprovada; Git Manager revisto em 2026-12-08)

- O Orchestrator é a sessão do usuário no Orca, que vira coordenador. Cada andar abre um Run: `orca orchestration run-create --environment local --objective "NNN-slug"`, no passo 5 do ciclo.
- Todo terminal da folha vira um worker: `orca orchestration worker-start --environment local --spec-file <arquivo> --agent <claude|codex> --worktree path:<worktree> --task-title "NNN WP-NN <Papel>" --json`. O `dispatchId` da resposta vai para `equipe.md`.
- Nome de exibição: o `worker-start` recusa `--display-name` em worktree que já existe (`--worktree path:`), confirmado pelo Reviewer Codex na WP-01 em 2026-12-09. Por decisão do usuário em 2026-12-09, cada agente tem worktree próprio (Builder no da WP, Reviewer no `rev` desanexado da D4), e o `recrutar.sh` chama `orca worktree set --worktree path:<worktree> --display-name "<Nome> · <Papel>" --environment local` antes do `worker-start`. Falha nesse passo só avisa no stderr, porque o nome é cosmético; nome e `dispatchId` ficam no `equipe.md`.
- O arquivo da `--spec-file` é montado pelo `recrutar.sh` em três blocos, nesta ordem:
  1. o role do papel (`agents/<papel>.md` com `<SK>` preenchido pelo link estável);
  2. a nota da WP (saída do `nota.sh`, sem mudança);
  3. o bloco "Retorno no Orca", copiado literalmente de `references/orca.md`. Por decisão do usuário, o bloco fica em `references/` e não nos `agents/*.md`, por causa do limite de 250 palavras; cada role leva só uma linha apontando para ele.
- O role deixa de ser global. **Não há `role create/write/delete` no Orca**, e a pergunta e a migração de roles globais somem neste modo.
- Builder: sempre `--agent claude`. Reviewer: sempre `--agent codex`. Para o usuário, o Reviewer em Codex é requisito, não preferência.
- Git Manager: **subagente do Orchestrator em todos os modos** (Orca, Maestri e subagente) e em todos os tamanhos, sem aba e sem worktree próprio, em Claude tier barato (Haiku). Decisão do usuário em 2026-12-08: ele não precisa ver o Git Manager. Isso reverte a mudança anterior, que punha o Git Manager como worker Codex. O Codex fica só com o Reviewer de código.
  - No modo Maestri, a Grande deixa de ter Git Manager terminal (`convocacao.md` muda a coluna para "subagente" nos três tamanhos). É a única mudança no comportamento do modo Maestri e é só de prosa, na WP-05; nenhum script do Maestri muda (D2).
  - Como subagente, o Git Manager roda no checkout do Orchestrator e com as permissões da sessão dele, e continua dono do git: só ele roda `worktree.sh`, commit e merge.
- O papel define o agente por uma tabela em `config.json` (`orca.papeis`: papel → forma, família e tier), e não por código. A forma é `worker` ou `subagente`. Por exemplo: Builder `worker`/`claude`, Reviewer `worker`/`codex`, Git Manager `subagente`/`claude`/`barato`. O `recrutar.sh` não sobe worker para papel marcado `subagente`.
- Ponto de integração com a spec 004 (outro worker; a 003 não mexe nela): o UIUX Reviewer roda como **subagente no modo Maestri**, para reduzir a quantidade de terminais, e como **worker Claude capaz no modo Orca**. Na 003 isso é só uma linha em `orca.papeis`, com a chave `uiux-reviewer` (`worker`/`claude`/`capaz`); o lado Maestri é da 004.
- Contingência, nunca padrão: se o Codex não estiver em `orca agent installed`, ou se não conseguir rodar `orca` no sandbox, a folha mostra `Reviewer: NÃO CONVOCADO (sem Codex)` e pergunta ao usuário. Só com o sim explícito dele o Reviewer sobe como `--agent claude`, em modelo diferente do Builder, e a degradação vai para `decisoes.md`. O `recrutar.sh` nunca troca o agente do Reviewer sozinho.
- Modelo e esforço: a skill nunca escolhe sozinha. `karazhan.json` ganha a chave `orca.tiers`, com a mesma pergunta única do `preset list`, feita uma vez por máquina sobre `orca agent models`. Por exemplo, `{"claude/capaz": {"model": "<id>", "effort": "high"}}`. Vale só para workers; o Git Manager, subagente, não entra em `orca.tiers`. Tier sem entrada não passa `--model` e usa o padrão do agente. O nome do preset é trocado por `agente/tier` em `equipe.md`. Aprovado pelo usuário.
- Retorno: o worker termina com `orca orchestration send --type worker_done --outcome succeeded --body-file <bloco fixo>`. O bloco fixo de cada role não muda; o que muda é o canal. Bloqueio vai por `--type escalation` e pergunta por `orca orchestration ask`. O Orchestrator não faz polling: o Orca o acorda.
- Nota reescrita (Reviewer a cada WP, Builder depois da caracterização): `scripts/delegar.sh` manda a nova nota com `orca orchestration send --to dispatch:<id> --type handoff --subject "WP-NN" --body-file <nota>`. Worker já parado recebe isso como Task de continuação, no mesmo worker e no mesmo worktree.
- Dependências entre WPs: o campo `Depende de` **não** vira `--deps`. O Orca libera o dependente mesmo quando a WP volta com defeito, e aqui só o `aprovado` do Reviewer libera a próxima onda. O Orchestrator inicia a onda seguinte sozinho, como hoje.
- Dispensar: com o ok do usuário, `worker-stop --dispatch <id>` (worker ativo) ou `worker-release --dispatch <id>` (parado). Não há nota a apagar. Regra dos dois erros: o Builder antigo recebe `send --interrupt` com "pare de editar"; o novo é outro `worker-start` no mesmo worktree.
- Architect terminal (`--agent claude`): worker com `--worktree current`, que é o checkout do Orchestrator. O Git Manager não é worker (subagente, acima). A descoberta com o Architect acontece na aba do worker, que o usuário abre no Orca.
- Painel: `painel.sh --publicar` no modo Orca grava `.claude/specs/painel.md` (como no modo subagente) e põe uma linha de status no card com `orca worktree set --worktree current --comment "<NNN-slug>: X/Y pronto"`.
- Nome do Orchestrator: no Orca não há `You:` nem `arrange`. O nome sai do `equipe.md` ou do `pick-name.sh orch`, sem renomear nada. A linha `role Orchestrator: atribuído|recusado` não se aplica.
- Hooks, trust e permissões: o usuário respondeu "hooks no worker é sempre o padrão, dont trust, com /permissions pra permitir approve for me". Leitura adotada, a do coordenador:
  - Os workers sobem com os hooks padrão. A skill nunca desliga hook e nunca aceita trust apertando teclas. Não há equivalente do `ask --raw`, e a skill do Orca também proíbe pilotar o worker pelo terminal.
  - O que o worker precisa fazer sem parar fica liberado antes, nas permissões do usuário (`/permissions` do Claude Code). A skill documenta as regras sugeridas em `references/orca.md`, mas nunca grava settings nem permissões.
  - O que não estiver liberado, o usuário aprova na aba do worker. Um worker parado esperando aprovação não é falha: o Orchestrator avisa o usuário qual aba precisa dele.
  - `espera.sh` e a tabela `maestri.telas` não são usados no modo Orca.
  - Esta leitura não muda D1 a D4. As perguntas que ela abriu (B, C e D) estão respondidas no fim.
  - Trust de pasta do Claude num worktree novo (pergunta C): o usuário confia na pasta na aba do worker, na primeira vez. Se isso virar atrito, o coordenador configura; a skill não automatiza.
  - Regras sugeridas de `/permissions` (pergunta D, lista aprovada): `wp-check.sh`, `pytest`, `tests/run.sh` e `orca orchestration send`, `ask` e `task-update`. Ficam documentadas em `references/orca.md`.

### D4. Worktrees do Orca com a branch da convenção (aprovada)

- Hoje o Git Manager cria `.worktrees/WP-NN` e `.worktrees/rev` com `git worktree add`, dentro do repo e escondidos pelo `info/exclude`.
- No modo Orca, o Git Manager cria os worktrees pelo Orca, com o novo `scripts/worktree.sh`:
  - WP: `orca worktree create --name <repo>-NNN-slug-WP-NN --branch feat/NNN-slug-WP-NN --base-branch feat/NNN-slug --parent-worktree active --setup skip --json`. O script imprime o caminho e roda `setup.sh` e `guard-install.sh` nele, como hoje.
  - Reviewer: `orca worktree create --name <repo>-NNN-slug-rev --branch feat/NNN-slug-rev --base-branch feat/NNN-slug --parent-worktree active --setup skip --json`, seguido de `git checkout --detach`. Os posicionamentos seguintes continuam com `git -C <rev> checkout --detach <branch da WP>`.
- Por que esta opção:
  - `--branch` mantém a convenção `feat/NNN-slug-WP-NN`, de que o `wp-check.sh` depende para achar a base. Sem `--branch`, o Orca usa o prefixo do usuário, como em `renanpchaves/karazhan-orca`.
  - Os worktrees aparecem no Orca (`worktree ps`, diff, comentários) e ficam fora do repo, em `~/orca/workspaces/<repo>/`. Por isso a linha `.worktrees/` no `info/exclude` deixa de ser necessária nesse modo.
  - O `worker-start --worktree path:<caminho>` aponta o worker para o worktree certo.
- Alternativas:
  - (b) Manter `.worktrees/` com `git worktree add` e passar `--worktree path:<.worktrees/WP-NN>`. Rejeitada pelo usuário: no modo Orca, o `.worktrees/` é abandonado. Ele continua só nos modos Maestri e subagente.
  - (c) `worker-start --worktree new-child`. Rejeitada: o nome da branch não é controlável pelo `worker-start` (não tem `--branch`), o que quebra o `wp-check.sh`.
- Guardas: `path-guard` e `bash-guard` valem para o Builder Claude no Orca, porque o worker Claude usa `~/.claude` (`ORCA_CLAUDE_CONFIG_DIR`) e carrega o plugin. Isso foi conferido nesta sessão, que lista a skill `sdd-karazhan`. O `.sdd-role` e o `pre-commit` não dependem do caminho do worktree.
- Pouso: remover worktree só com o ok do usuário, com `orca worktree rm --worktree <selector>`, no lugar de `git worktree remove`.
- O Git Manager continua dono do git: só ele roda `worktree.sh`.

### D5. Permissões dos workers: nunca full-access (mudança do usuário, 2026-12-08)

- Nenhum worker roda em YOLO/full-access. O Orca abria o Codex, por padrão, com `--dangerously-bypass-approvals-and-sandbox`. O modo de permissão é escolhido por agente em Settings > Agents, com três opções: own, Approve for me e full-access.
- Regra: o Codex roda sempre em **"Approve for me"**. O `codex --help` desta máquina descreve o `--approve-for-me` como sandbox `workspace-write` com revisão automática dos pedidos de aprovação.
- O `worker-start` não tem flag de permissão (conferido no help): o worker segue a configuração do usuário no Orca. Por isso a regra é **pré-requisito do usuário**, documentado em `references/orca.md` (WP-04) e no README (WP-06). A skill nunca grava essa configuração.
- O `recrutar.sh` nunca passa `--dangerously-bypass-approvals-and-sandbox` nem `--dangerously-bypass-hook-trust`, nem por `--model` nem por nenhum outro argumento.
- Claude: também nunca full-access. O que o Builder precisa fazer sem parar é liberado por `/permissions` (D3, pergunta D).
- Hooks: continua valendo "nada de confiar automaticamente". Os dois hooks do impeccable o usuário já confiou à mão. A skill não confia hook por ninguém, nem com `--dangerously-bypass-hook-trust`.
- Regra de execpolicy do Codex (pergunta A, teste do coordenador em 2026-12-08):
  - Resultado: o Codex 0.174.0 em "Approve for me" (sandbox `workspace-write`, `approvals_reviewer=auto_review`) roda `orca status`, `orca skills get`, `orca orchestration ask`, `check` e `worker_done` direto, sem aprovação, desde que exista esta regra em `~/.codex/rules/default.rules`:

    ```
    prefix_rule(pattern=["orca", ["orchestration", "status", "skills"]], decision="allow", justification="Worker do Orca falando com o coordenador.")
    ```

  - Sem a regra, o sandbox bloqueia tudo com `runtime_access_denied ... (EPERM)`, e o worker não consegue nem ler as mensagens do coordenador: é um deadlock.
  - A regra libera só `orca orchestration`, `orca status` e `orca skills`. O resto do `orca` (`terminal send`, `worktree rm` etc.) continua no sandbox, conferido com `codex execpolicy check`.
  - É **pré-requisito do usuário** para o modo Orca, junto com "Approve for me" em Settings > Agents. Fica documentada em `references/orca.md` (WP-04) e no README (WP-06). A skill nunca grava `~/.codex/rules`.
  - O `recrutar.sh`, antes de subir um worker Codex, confere a regra com `codex execpolicy check --rules ~/.codex/rules/default.rules orca orchestration check` e avisa no stderr se ela faltar, dizendo o arquivo e a linha a acrescentar.
- Escalação falsa na abertura do Codex: todo Codex aberto pelo Orca recebe um `approv` digitado antes do brief, provavelmente a seleção do modo de permissão. O agente gasta um turno respondendo a isso, e o Orca dispara uma escalação falsa "Worker stopped without reporting"; o brief chega logo depois. O Orchestrator ignora essa primeira escalação de um worker Codex recém-aberto se o worker seguir trabalhando, e só trata como bloqueio se ele continuar parado. Isso vai para `references/orca.md` (WP-04).
- O risco de sandbox no merge e no `.git` comum, registrado antes para o Git Manager Codex, deixa de valer: o Git Manager é subagente Claude na sessão do Orchestrator. No modo Orca, o único worker Codex é o Reviewer, que só lê o código e manda mensagens.

## Regras comuns

- Bash 3.2 (`/bin/bash` do macOS): sem `mapfile`, `${x,,}` ou array associativo. Scripts novos carregam `lib/common.sh` e usam `usage`, `die` e `need`. `--help` sai 0 com a linha `uso: ...`.
- Nenhum teste roda o `orca` real nem o `maestri` real. `tests/lib.sh` põe um `orca` falso no PATH, que grava os argv num arquivo e responde JSON fixo, e define `SDD_MODO` em cada teste.
- Texto multilinha para o Orca vai sempre por arquivo (`--spec-file`, `--body-file`), nunca por heredoc ou argumento longo. É a lição do Maestri: texto longo virando "[Pasted Content]".
- Toda chamada do Orca usa `--environment local`, conforme a skill `orchestration`.
- Limites do `test_docs.sh`: `agents/*.md` até 250 palavras, `SKILL.md` até 400 e `convocacao.md` até 1050. Por isso o bloco "Retorno no Orca" fica em `references/orca.md`, e os roles levam só uma linha apontando para ele.
- Contrato fechado: só os casos listados em cada WP são contrato.

## Aceite

- `python3 -m pytest tests/aceite/` sai com 0 (os oráculos da 003 e os da 001 e da 002, como regressão).
- `bash tests/run.sh` sai com 0.
- Piloto real, fora da suíte e com o usuário: um andar Pequeno num repo de teste, com um Builder Claude e um Reviewer Codex no Orca, até o `aprovado`. O resultado vai para `decisoes.md`.

## WP-01 — detecção do modo

- Objetivo: `sdd_modo` em `lib/common.sh` (D1); `inventario.sh` com a nona linha `modo:`; `pick-name.sh` e `painel.sh` decidem pelo `sdd_modo`, e não mais por `command -v maestri`.
- Possui: `skills/sdd-karazhan/lib/common.sh`, `skills/sdd-karazhan/scripts/inventario.sh`, `skills/sdd-karazhan/scripts/pick-name.sh`, `tests/lib.sh`, `tests/test_inventario.sh`, `tests/test_pick_name.sh`.
- Aceite (um teste por item):
  - `SDD_MODO` válida vence;
  - variáveis `ORCA_*` com `orca status` 0 dão `orca`, mesmo com `maestri` no PATH;
  - `ORCA_*` sem `orca` no PATH, ou com o `status` falhando, caem para a regra seguinte;
  - `maestri list` 0 sem `ORCA_*` dá `maestri`;
  - sem nada, dá `subagente`;
  - a nona linha é `modo:`, e as oito primeiras não mudam;
  - `pick-name.sh` no modo Orca lê os nomes em uso de `equipe.md` e do `worker-list`;
  - `SDD_MODO` com valor inválido é ignorada; `ORCA_*` vazias não valem; `orca status` e `worker-list` levam `--environment local`;
  - `bash tests/run.sh` rodado dentro de uma sessão do Orca (`ORCA_*` definidas, `orca` real no PATH) sai 0 sem chamar o `orca` do PATH: `tests/lib.sh` põe um `orca` falso e `SDD_MODO=maestri` por padrão, o que mantém os testes de hoje no ramo Maestri.
- Depende de: nenhuma.

## WP-02 — worktrees do Orca

- Objetivo: `scripts/worktree.sh wp NNN-slug WP-NN --paths <csv>` e `scripts/worktree.sh rev NNN-slug` (D4), rodado no checkout principal. No modo Orca, cria pelo `orca worktree create` com `--branch` e `--base-branch` e imprime o caminho. Nos outros modos, faz o `git worktree add` em `.worktrees/` de hoje. Nos dois casos, roda `guard-install.sh` e `setup.sh`, se existir.
- Possui: `skills/sdd-karazhan/scripts/worktree.sh`, `skills/sdd-karazhan/lib/orca.sh`, `tests/test_worktree_orca.sh`.
- Aceite:
  - argv do `orca worktree create` com `--name <repo>-NNN-slug-WP-NN` (`<repo>` = nome da pasta do checkout principal), `--branch feat/NNN-slug-WP-NN`, `--base-branch feat/NNN-slug`, `--parent-worktree active`, `--setup skip`, `--json` e `--environment local`; o caminho sai de `result.worktree.path` do JSON;
  - `.sdd-role` gravado pelo `guard-install.sh` (`bld` com WP e paths; `rev` no do Reviewer) e `setup.sh` rodado no worktree novo;
  - `rev` termina desanexado;
  - caminho impresso na primeira linha;
  - o modo Maestri não chama o `orca`;
  - falha do `orca` sai 3 com a saída em stderr;
  - argumento inválido sai 2 sem chamar nada.
- Depende de: WP-01.

## WP-03 — recrutar e delegar no Orca

- Interface no modo Orca, rodado no checkout principal (lê `.claude/specs/karazhan.json` do cwd):
  - `recrutar.sh <Papel> <Nome> --dir <worktree> --nota <arquivo> --titulo "<NNN WP-NN>" [--tier <tier>] [--contingencia-claude]`; `--task-title` = `<titulo> <Papel>`; `--worktree path:<dir>`.
  - `delegar.sh <dispatchId> --wp <WP-NN> --nota <arquivo>`.
  - `orca.papeis` em `config.json`: papel → `{"forma": "worker|subagente", "familia": "claude|codex", "tier": "<tier>", "role": "<arquivo em agents/>"}`, com Architect, Builder, Reviewer, Git Manager (`subagente`/`claude`/`barato`, Haiku) e `uiux-reviewer` (`worker`/`claude`/`capaz`; chave fixada pelo usuário em 2026-12-08 para a 004 usar o mesmo nome). `--tier` troca o tier da tabela; a entrada de `orca.tiers` é `<familia>/<tier>`.
  - O `dispatchId` sai da primeira chave `dispatchId` do JSON do `worker-start`. A regra de execpolicy está presente quando o `codex execpolicy check` responde `"decision":"allow"`.
- Objetivo: `recrutar.sh` ganha o ramo Orca (D3). Ele monta a `--spec-file` (role com `<SK>`, nota e bloco de retorno), chama `worker-start` com `--agent` pela família do papel e `--model`/`--effort` de `karazhan.json`, e imprime o nome e o `dispatchId`. `scripts/delegar.sh <dispatchId> --nota <arquivo>` faz o `send --type handoff`. O ramo Maestri do `recrutar.sh` não muda.
- Possui: `skills/sdd-karazhan/scripts/recrutar.sh`, `skills/sdd-karazhan/scripts/delegar.sh`, `skills/sdd-karazhan/config.json`, `tests/test_recrutar.sh`, `tests/test_delegar.sh`.
- Aceite:
  - Builder sai com `--agent claude` e Reviewer com `--agent codex`;
  - papel marcado `subagente` em `orca.papeis` (Git Manager) não chama `worker-start`: o `recrutar.sh` sai com erro de uso e diz que o papel é subagente;
  - o agente de cada papel vem de `orca.papeis` no `config.json`, e um papel novo nessa tabela (como o UIUX Reviewer da 004) é recrutado sem mudar código;
  - com `codex/capaz` em `orca.tiers`, o Reviewer passa `--model <id> --effort <esforço>` dessa entrada;
  - o argv do `worker-start` nunca contém `--dangerously-bypass-approvals-and-sandbox` nem `--dangerously-bypass-hook-trust`;
  - antes de um worker Codex, o `recrutar.sh` chama `codex execpolicy check --rules ~/.codex/rules/default.rules orca orchestration check` (com `codex` falso nos testes); se a regra faltar, avisa no stderr com a linha a acrescentar e nunca grava em `~/.codex`;
  - a spec-file começa pelo role com `<SK>` trocado e contém a nota literal;
  - tier sem entrada não passa `--model`;
  - `orca worktree set --worktree path:<dir> --display-name "<Nome> · <Papel>" --environment local` antes do `worker-start`, sem `--display-name` no argv do `worker-start`; falha do `worktree set` só avisa no stderr e o recrutamento segue;
  - `dispatchId` na segunda linha do stdout;
  - `delegar.sh` usa `--body-file` e `--type handoff`;
  - nenhum `maestri` é chamado no modo Orca;
  - os códigos de saída 0, 2 e 3 são os de hoje (4 e 5 não existem no modo Orca).
- Aceite extra (Reviewer é Codex):
  - o papel Reviewer nunca sai com `--agent claude` sem a flag explícita de contingência (`--contingencia-claude`), que só o Orchestrator passa depois do sim do usuário;
  - a spec-file contém o bloco de `references/orca.md`, copiado literalmente.
- Depende de: WP-02 (usa o `lib/orca.sh`) e WP-04 (dona do `references/orca.md`). A pré-condição (pergunta A) foi cumprida em 2026-12-08: o Codex roda o `orca` em "Approve for me" com a regra de execpolicy (D5).

## WP-04 — roles e painel

- Objetivo:
  - Os `agents/*.md` trocam "seu nome está em `maestri list` (You:)" por uma regra neutra de modo: o nome e a nota estão na nota `tasks-<Nome>` (Maestri), na spec do Task (Orca) ou na mensagem (subagente).
  - Ganham uma linha que aponta para `references/orca.md`. Esse arquivo novo traz o bloco "Retorno no Orca" (`worker_done` com o bloco fixo, `escalation` e `ask`) e as regras de `/permissions` sugeridas para o worker não parar. A skill nunca grava permissões.
  - `painel.sh --publicar` no modo Orca grava `painel.md` e o comentário do worktree.
- Possui: `skills/sdd-karazhan/agents/**`, `skills/sdd-karazhan/references/orca.md`, `skills/sdd-karazhan/scripts/painel.sh`, `tests/test_painel.sh`.
- Aceite:
  - cada `agents/*.md` cita os três modos e aponta para `references/orca.md`;
  - `references/orca.md` tem o bloco "Retorno no Orca" e diz que hooks ficam no padrão e que trust nunca é aceito por tecla;
  - `references/orca.md` traz o pré-requisito de permissão (D5): Codex em "Approve for me", nunca full-access, e onde trocar no Orca (Settings > Agents);
  - `references/orca.md` traz a regra de execpolicy literal, o arquivo `~/.codex/rules/default.rules`, o sintoma sem ela (`runtime_access_denied ... (EPERM)`, deadlock) e o comando `codex execpolicy check` para conferir;
  - `references/orca.md` diz que o Orchestrator ignora a primeira escalação "Worker stopped without reporting" de um Codex recém-aberto se o worker seguir;
  - os limites de palavras continuam;
  - `references/orca.md` traz as seis regras sugeridas de `/permissions` (pergunta D), literais;
  - `painel.sh` no modo Orca não chama o `maestri` e chama `orca worktree set --worktree current --comment "<NNN-slug>: X/Y pronto"` (o painel não sabe a onda; ela sai do comentário).
- Depende de: WP-01.

## WP-05 — prosa da skill, migração e versão 0.2.0

- Objetivo:
  - `SKILL.md`: a seção "Antes de tudo" passa a usar `sdd_modo`, e a descrição põe o Orca primeiro e cita os dois como gatilho (Orca e Maestri).
  - `ciclo.md`, `recrutamento.md` (nova seção "Modo Orca", primeiro, com a tabela do `levantamento.md`), `convocacao.md` (Git Manager subagente claude/barato em todos os modos e tamanhos, inclusive a Grande, e UIUX Reviewer só como ponto de integração) e `painel.md`.
  - CHANGELOG com a migração e plugin em 0.2.0 (decisão do usuário).
  - `scaffold.sh`: o `karazhan.json` novo ganha a chave `orca`.
- Possui: `skills/sdd-karazhan/SKILL.md`, `skills/sdd-karazhan/references/ciclo.md`, `skills/sdd-karazhan/references/recrutamento.md`, `skills/sdd-karazhan/references/convocacao.md`, `skills/sdd-karazhan/references/painel.md`, `skills/sdd-karazhan/scripts/scaffold.sh`, `CHANGELOG.md`, `.claude-plugin/**`, `tests/test_docs.sh`, `tests/test_manifests.sh`, `tests/test_scaffold.sh`.
- Aceite:
  - versão 0.2.0 nos manifests e `## 0.2.0` no topo do CHANGELOG, citando Orca e Maestri;
  - `recrutamento.md` com a seção `## Modo Orca`, antes de toda seção do Maestri, e o `worker-start` nela;
  - `SKILL.md` com os três modos e o `sdd_modo`; na descrição, o Orca vem antes do Maestri;
  - `convocacao.md` com o Git Manager `subagente` na Pequena, na Média e na Grande;
  - o `karazhan.json` novo do `scaffold.sh` tem `"orca": {"tiers": {}}`;
  - limites de palavras mantidos;
  - `run.sh` sai 0.
- Depende de: WP-02, WP-03 e WP-04.

## WP-06 — README com o Orca primeiro

- Objetivo: o README passa a apresentar o sdd-karazhan como plugin para Orca e Maestri, com foco no Orca.
  - A ordem é Orca primeiro. Depois vem o Maestri, como "modo legado, ainda suportado". Por fim o subagente, como reserva sem nenhum dos dois.
  - A seção de modos (hoje "Maestri" e "Terminal comum") ganha o modo Orca no topo, com workers, Run, worktrees do Orca e Reviewer em Codex.
  - Requisitos: `orca` para o modo principal, `maestri` para o legado e `codex` para o Reviewer.
  - Permissões: hooks no padrão, nenhum trust por tecla, e as regras sugeridas de `/permissions` (link para `references/orca.md`).
  - A tabela de scripts ganha `worktree.sh` e `delegar.sh`, e o `recrutar.sh` aparece nos dois modos.
- Possui: `README.md`.
- Aceite:
  - a primeira menção de modo no README é o Orca;
  - o Maestri aparece como legado e suportado;
  - o subagente aparece como reserva;
  - uma seção `Requisitos` cita `orca`, `maestri` e `codex`;
  - os requisitos dizem que o Codex roda em "Approve for me" e nunca em full-access (D5);
  - os requisitos trazem a regra de execpolicy em `~/.codex/rules/default.rules` (D5);
  - o README cita `references/orca.md`.
- Depende de: WP-05 (a prosa da skill que o README resume).

## Oráculo (aprovado em 2026-12-08)

- Arquivos, um por WP, e um auxiliar:
  - `tests/aceite/orca_falso.py`: `orca`, `maestri` e `codex` falsos, PATH limpo, HOME temporário e `ORCA_*`/`SDD_MODO` limpos. Não é coletado pelo pytest.
  - `test_wp01_modo.py`, `test_wp02_worktree.py`, `test_wp03_orca_recrutar.py`, `test_wp04_roles_orca_md.py`, `test_wp05_prosa_versao.py` e `test_wp06_readme.py`.
- **Aprovado pelo usuário em 2026-12-08** (pontos 1 a 8 do relatório do Architect), com dois ajustes: a chave do UIUX Reviewer em `orca.papeis` é `uiux-reviewer`, e o teste de shell da WP-02 se chama `tests/test_worktree_orca.sh`. O `dispatchId` do `worker-start` é conferido no primeiro uso real. Registro em `.claude/specs/decisoes.md`.
- Estado conferido em 2026-12-08: 82 testes falham pelo motivo certo (script, função ou texto ainda ausente), e 7 já passam porque o comportamento de hoje vale (por exemplo, argumento inválido sai 2). Os testes que rodam a suíte inteira não foram rodados agora.
- Emendas nos oráculos da 002, onde a 003 muda o contrato de propósito (o Architect é o dono de `tests/aceite/**`):
  - `test_wp01_raiz_estavel.py`: o inventário passa de oito para nove linhas, com `modo:` no fim (D1).
  - `test_wp03_recrutar.py`: força `SDD_MODO=maestri`, porque rodado de dentro de uma sessão do Orca cairia no ramo Orca.
  - `test_wp04_docs_versao.py`: a versão exata sai (agora é contrato da `test_wp05_prosa_versao.py`); fica só "versão ≥ 0.1.4" e "0.1.3 fora do `test_manifests.sh`".
- Os oráculos da 001 e da 002 entram na regressão das WPs da 003 pelo número: `wp-check WP-01` roda `test_wp01_*`, que inclui `test_wp01_guarda_bash.py` e `test_wp01_raiz_estavel.py`.

## Fora de escopo

- Remover o modo Maestri (D2).
- Reviewer em Codex sem terminal, Git Manager como script e métricas de custo: continuam fora, como na 002.
- `gate-create` para o checkpoint da spec, automations do Orca e workers em outra máquina (`--on`).
- Push, PR e publicação do plugin.
- Gravar settings, permissões ou config do Codex do usuário: a skill só documenta as regras sugeridas.

## Respostas do usuário (2026-12-08)

1. **Base:** empilhada na `feat/002-licoes-em-script` (o worktree já está rebaseado nela).
2. **Reviewer:** tem de ser Codex; isso é importante para o usuário. Claude só entra como contingência documentada, com o sim do usuário (D3). O teste do Codex rodando `orca` no sandbox ficou com o coordenador (fechado, pergunta A).
3. **Modelo por tier:** sim, `orca.tiers` no `karazhan.json`, com uma pergunta única de modelo.
4. **Hooks e trust:** "hooks no worker é sempre o padrão, dont trust, com /permissions pra permitir approve for me". Leitura do coordenador adotada em D3: hooks no padrão, nunca aceitar trust por tecla, liberar antes com `/permissions` e aprovar o resto na aba do worker.
5. **Worktrees:** do Orca, com `--branch` na convenção do karazhan. O `.worktrees/` é abandonado no modo Orca (D4).
6. **Maestri:** congelado até a Fase 4 da migração; não sai na 003 (D2).
7. **Retorno no Orca:** o bloco vai para `references/orca.md` (WP-04).
8. **Versão:** 0.2.0.
- **Mudança da segunda rodada:**
  - Git Manager em Codex (D3), com padrão `gpt-6.2-sol`/`low` em `orca.tiers` e a alternativa `gpt-6-luna`. Revertida na terceira rodada.
  - Workers nunca em full-access; Codex sempre em "Approve for me" (D5).
  - Hooks: os dois do impeccable foram confiados à mão, e a regra segue sem confiança automática.
  - Ponto de integração: o UIUX Reviewer da 004 roda em Claude, tier capaz.
- **Terceira rodada:**
  - Git Manager vira subagente do Orchestrator em todos os modos e tamanhos, sem aba e sem worktree, em Claude tier barato (Haiku). O Codex fica só com o Reviewer de código (D3).
  - Pergunta C: o usuário confia na pasta do worktree novo na aba, na primeira vez; se virar atrito, o coordenador configura.
  - Pergunta D: lista de regras sugeridas de `/permissions` aprovada.
  - Ponto de integração com a 004: o UIUX Reviewer é subagente no modo Maestri, para reduzir terminais, e worker Claude capaz no modo Orca.
- **Pergunta A fechada** (2026-12-08): regra de execpolicy do Codex como pré-requisito do modo Orca, aviso no `recrutar.sh` e escalação falsa da abertura do Codex documentada (D5).
- **Extra:** o README põe o Orca primeiro, o Maestri como modo legado ainda suportado e o subagente como reserva (WP-06).
- D1 a D4: aprovadas como estavam no rascunho ("de resto: concordo").

## Perguntas em aberto

Nenhuma.

## Perguntas respondidas

A. **Codex no sandbox, em "Approve for me"** (fechada em 2026-12-08 pelo teste do coordenador): o Codex 0.174.0 roda `orca status`, `orca skills get`, `orca orchestration ask`, `check` e `worker_done` sem aprovação, com a regra de execpolicy em `~/.codex/rules/default.rules`. Sem ela, o resultado é `runtime_access_denied ... (EPERM)` e deadlock. A regra é pré-requisito do usuário, e o `recrutar.sh` avisa quando ela falta (D5, WP-03).

B. **Permissões do Codex** (2026-12-08): o Codex roda sempre em "Approve for me", e o que o revisor automático não liberar o usuário aprova na aba (D5).

C. **Trust de pasta do Claude num worktree novo do Orca** (2026-12-08): o usuário confia na pasta na aba do worker, na primeira vez. Se virar atrito, o coordenador configura. A skill nunca aperta tecla (D3).

D. **Regras sugeridas de `/permissions`** (2026-12-08): lista aprovada, só documentada em `references/orca.md`:
   - `Bash(<SK>/scripts/wp-check.sh:*)`;
   - `Bash(orca orchestration send:*)`;
   - `Bash(orca orchestration ask:*)`;
   - `Bash(orca orchestration task-update:*)`;
   - `Bash(python3 -m pytest:*)`;
   - `Bash(bash tests/run.sh)`.

E. **Git Manager na Pequena** (2026-12-08): subagente, como em todo modo e tamanho (D3).

F. ~~Modelo Codex do Git Manager~~: caiu em 2026-12-08, porque o Git Manager não roda mais em Codex.
