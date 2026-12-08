# Spec — 003-orca

> **Rascunho para aprovação do usuário (2026-12-08).** Nada aqui foi implementado. As decisões marcadas "proposta" esperam o ok do usuário; as perguntas estão no fim. O oráculo `tests/aceite/test_wp*_*.py` só é escrito depois do checkpoint desta spec.

## Objetivo

Fazer o sdd-karazhan rodar o time completo dentro do Orca: Builder em Claude e Reviewer em Codex como workers do Orca (`orca orchestration worker-start`), com mensagens, tarefas e worktrees nativos do Orca no lugar do canvas, das notas e do polling de tela do Maestri. O modo Maestri e o modo subagente continuam funcionando. Fase 3 de `~/Projetos/_orca-migracao/PLANO.md`.

## Base e pré-condições

- **Base: `feat/002-licoes-em-script` (bdc23f3, plugin 0.1.4), não `main`.** A 002 está pousada e ainda sem merge em main. Ela traz `recrutar.sh`, `espera.sh`, `nota.sh`, `lib/maestri.sh`, o link estável `SDD_SK_LINK` e a tabela `maestri` do `config.json`, e esta spec depende de tudo isso. A branch `feat/003-orca` nasce da 002 depois do merge dela em main, ou da própria 002 se o usuário preferir empilhar (pergunta 1).
- Levantamento dos usos e mapa completo: `levantamento.md`, nesta pasta. Resumo: 35 arquivos e 247 ocorrências de "maestri" na base 002. Os subcomandos mais usados são `list` (21), `note` (15), `role` (12), `arrange` (7), `recruit` (5), `check` (5) e `preset list` (4).
- Piloto da Fase 2 do PLANO: precisa confirmar que um worker Codex consegue rodar `orca orchestration send` dentro do sandbox. Sem isso o Reviewer não consegue mandar o `worker_done`. É pré-condição da WP-03 (pergunta 2).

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
- skills/sdd-karazhan/references/**
- tests/lib.sh
- tests/test_*.sh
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

### D1. Detecção do ambiente (proposta)

Uma função `sdd_modo` em `lib/common.sh` imprime `orca`, `maestri` ou `subagente`. A ordem é esta, e a primeira regra que vale decide:

1. `SDD_MODO` definida e com valor válido: usa o valor. Serve para forçar o modo e para os testes.
2. **Orca**: `ORCA_TERMINAL_HANDLE` ou `ORCA_WORKSPACE_ID` não vazia, `orca` no PATH e `orca status` saindo 0. As variáveis provam que a sessão foi aberta pelo Orca, e o `status` prova que o runtime responde.
3. **Maestri**: `maestri` no PATH e `maestri list` saindo 0 (a regra de hoje).
4. **Subagente**: os demais casos.

- O Orca vem antes do Maestri porque, numa sessão aberta pelo Orca com o Maestri também instalado, o `maestri list` de hoje recrutaria no canvas errado. Hoje isso não acontece nesta máquina só porque o `maestri` não está no PATH das sessões do Orca (conferido em 2026-12-08).
- `inventario.sh` ganha a nona linha, `modo: <orca|maestri|subagente>`. O contrato das "oito linhas" da 002 muda para nove; a nova linha entra no fim, e as oito primeiras não mudam.
- O relatório do Orchestrator continua com o modo e as degradações na primeira linha, agora com três valores.
- Por conferir no piloto: se uma sessão de **chat** do Orca (sem terminal) também exporta `ORCA_WORKSPACE_ID`. Esta sessão de terminal exporta os dois.

### D2. Maestri na transição (proposta)

- O modo Maestri continua suportado e congelado: nada de feature nova, só correção. Os testes com `maestri` falso continuam.
- A remoção do Maestri é outra feature, depois da Fase 4 do PLANO (decisão do usuário). Ela leva `lib/maestri.sh`, `espera.sh`, a tabela `maestri` do `config.json`, os roles globais e as seções Maestri de `recrutamento.md`.
- Alternativa rejeitada nesta proposta: remover o Maestri já na 003. Seria mais barato de manter, mas o PLANO deixa o Maestri como reserva até o piloto passar.

### D3. Builder em Claude e Reviewer em Codex como workers do Orca

- O Orchestrator é a sessão do usuário no Orca, que vira coordenador. Cada andar abre um Run: `orca orchestration run-create --environment local --objective "NNN-slug"`, no passo 5 do ciclo.
- Todo terminal da folha vira um worker: `orca orchestration worker-start --environment local --spec-file <arquivo> --agent <claude|codex> --worktree path:<worktree> --task-title "NNN WP-NN <Papel>" --display-name "<Nome> · <Papel>" --json`. O `dispatchId` da resposta vai para `equipe.md`.
- O arquivo da `--spec-file` é montado pelo `recrutar.sh` em três blocos, nesta ordem:
  1. o role do papel (`agents/<papel>.md` com `<SK>` preenchido pelo link estável);
  2. a nota da WP (saída do `nota.sh`, sem mudança);
  3. o bloco "Retorno no Orca" do role.
- O role deixa de ser global. **Não há `role create/write/delete` no Orca**, e a pergunta e a migração de roles globais somem neste modo.
- Builder: sempre `--agent claude`. Reviewer: sempre `--agent codex`. Sem `codex` em `orca agent installed`, a folha mostra `Reviewer: NÃO CONVOCADO (sem Codex)` e pergunta ao usuário, como hoje.
- Modelo e esforço: a skill nunca escolhe sozinha. `karazhan.json` ganha a chave `orca.tiers`, com a mesma pergunta única do `preset list`, feita uma vez por máquina sobre `orca agent models`. Por exemplo, `{"claude/capaz": {"model": "<id>", "effort": "high"}}`. Tier sem entrada não passa `--model` e usa o padrão do agente. O nome do preset é trocado por `agente/tier` em `equipe.md` (pergunta 3).
- Retorno: o worker termina com `orca orchestration send --type worker_done --outcome succeeded --body-file <bloco fixo>`. O bloco fixo de cada role não muda; o que muda é o canal. Bloqueio vai por `--type escalation` e pergunta por `orca orchestration ask`. O Orchestrator não faz polling: o Orca o acorda.
- Nota reescrita (Reviewer a cada WP, Builder depois da caracterização): `scripts/delegar.sh` manda a nova nota com `orca orchestration send --to dispatch:<id> --type handoff --subject "WP-NN" --body-file <nota>`. Worker já parado recebe isso como Task de continuação, no mesmo worker e no mesmo worktree.
- Dependências entre WPs: o campo `Depende de` **não** vira `--deps`. O Orca libera o dependente mesmo quando a WP volta com defeito, e aqui só o `aprovado` do Reviewer libera a próxima onda. O Orchestrator inicia a onda seguinte sozinho, como hoje.
- Dispensar: com o ok do usuário, `worker-stop --dispatch <id>` (worker ativo) ou `worker-release --dispatch <id>` (parado). Não há nota a apagar. Regra dos dois erros: o Builder antigo recebe `send --interrupt` com "pare de editar"; o novo é outro `worker-start` no mesmo worktree.
- Architect terminal e Git Manager terminal (Grande): workers `--agent claude` com `--worktree current`, que é o checkout do Orchestrator. A descoberta com o Architect acontece na aba do worker, que o usuário abre no Orca.
- Painel: `painel.sh --publicar` no modo Orca grava `.claude/specs/painel.md` (como no modo subagente) e põe uma linha de status no card com `orca worktree set --worktree current --comment "<NNN-slug: onda N, X/Y pronto>"`.
- Nome do Orchestrator: no Orca não há `You:` nem `arrange`. O nome sai do `equipe.md` ou do `pick-name.sh orch`, sem renomear nada. A linha `role Orchestrator: atribuído|recusado` não se aplica.
- Telas de trust, update e hooks: o Orca abre o agente por conta própria, e não há equivalente do `ask --raw`. A skill do Orca também proíbe pilotar o worker pelo terminal. Se o piloto mostrar uma tela dessas parando o worker, o `worker-start` vira bloqueio para o usuário resolver na aba (pergunta 4). `espera.sh` e a tabela de telas não são usados no modo Orca.

### D4. Worktrees (proposta: worktrees do Orca com a branch da convenção)

- Hoje o Git Manager cria `.worktrees/WP-NN` e `.worktrees/rev` com `git worktree add`, dentro do repo e escondidos pelo `info/exclude`.
- No modo Orca, o Git Manager cria os worktrees pelo Orca, com o novo `scripts/worktree.sh`:
  - WP: `orca worktree create --name <repo>-NNN-WP-NN --branch feat/NNN-slug-WP-NN --base-branch feat/NNN-slug --parent-worktree active --setup skip --json`. O script imprime o caminho e roda `setup.sh` e `guard-install.sh` nele, como hoje.
  - Reviewer: `orca worktree create --name <repo>-NNN-rev --branch feat/NNN-slug-rev --base-branch feat/NNN-slug --parent-worktree active --setup skip --json`, seguido de `git checkout --detach`. Os posicionamentos seguintes continuam com `git -C <rev> checkout --detach <branch da WP>`.
- Por que esta opção:
  - `--branch` mantém a convenção `feat/NNN-slug-WP-NN`, de que o `wp-check.sh` depende para achar a base. Sem `--branch`, o Orca usa o prefixo do usuário, como em `renanpchaves/karazhan-orca`.
  - Os worktrees aparecem no Orca (`worktree ps`, diff, comentários) e ficam fora do repo, em `~/orca/workspaces/<repo>/`. Por isso a linha `.worktrees/` no `info/exclude` deixa de ser necessária nesse modo.
  - O `worker-start --worktree path:<caminho>` aponta o worker para o worktree certo.
- Alternativas:
  - (b) Manter `.worktrees/` com `git worktree add` e passar `--worktree path:<.worktrees/WP-NN>`. Não muda o Git Manager, mas falta conferir se o Orca aceita um worktree que ele não criou. Fica como plano B se (a) falhar no piloto.
  - (c) `worker-start --worktree new-child`. Rejeitada: o nome da branch não é controlável pelo `worker-start` (não tem `--branch`), o que quebra o `wp-check.sh`.
- Guardas: `path-guard` e `bash-guard` valem para o Builder Claude no Orca, porque o worker Claude usa `~/.claude` (`ORCA_CLAUDE_CONFIG_DIR`) e carrega o plugin. Isso foi conferido nesta sessão, que lista a skill `sdd-karazhan`. O `.sdd-role` e o `pre-commit` não dependem do caminho do worktree.
- Pouso: remover worktree só com o ok do usuário, com `orca worktree rm --worktree <selector>`, no lugar de `git worktree remove`.
- O Git Manager continua dono do git: só ele roda `worktree.sh` (pergunta 5).

## Regras comuns

- Bash 3.2 (`/bin/bash` do macOS): sem `mapfile`, `${x,,}` ou array associativo. Scripts novos carregam `lib/common.sh` e usam `usage`, `die` e `need`. `--help` sai 0 com a linha `uso: ...`.
- Nenhum teste roda o `orca` real nem o `maestri` real. `tests/lib.sh` põe um `orca` falso no PATH, que grava os argv num arquivo e responde JSON fixo, e define `SDD_MODO` em cada teste.
- Texto multilinha para o Orca vai sempre por arquivo (`--spec-file`, `--body-file`), nunca por heredoc ou argumento longo. É a lição do Maestri: texto longo virando "[Pasted Content]".
- Toda chamada do Orca usa `--environment local`, conforme a skill `orchestration`.
- Limites do `test_docs.sh`: `agents/*.md` até 250 palavras, `SKILL.md` até 400 e `convocacao.md` até 1050. O bloco "Retorno no Orca" precisa caber nesses limites, ou ir para `references/` (pergunta 7).
- Contrato fechado: só os casos listados em cada WP são contrato.

## Aceite

- `python3 -m pytest tests/aceite/test_wp0{1,2,3,4,5}_*.py` sai com 0.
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
  - `pick-name.sh` no modo Orca lê os nomes em uso de `equipe.md` e do `worker-list`.
- Depende de: nenhuma.

## WP-02 — worktrees do Orca

- Objetivo: `scripts/worktree.sh <wp|rev> NNN-slug [WP-NN] --paths <csv>` (D4). No modo Orca, cria pelo `orca worktree create` com `--branch` e `--base-branch` e imprime o caminho. Nos outros modos, faz o `git worktree add` em `.worktrees/` de hoje. Nos dois casos, roda `guard-install.sh` e `setup.sh`, se existir.
- Possui: `skills/sdd-karazhan/scripts/worktree.sh`, `skills/sdd-karazhan/lib/orca.sh`, `tests/test_worktree.sh`.
- Aceite:
  - argv do `orca worktree create` com `--branch feat/NNN-slug-WP-NN`, `--base-branch feat/NNN-slug` e `--environment local`;
  - `rev` termina desanexado;
  - caminho impresso na primeira linha;
  - o modo Maestri não chama o `orca`;
  - falha do `orca` sai 3 com a saída em stderr;
  - argumento inválido sai 2 sem chamar nada.
- Depende de: WP-01.

## WP-03 — recrutar e delegar no Orca

- Objetivo: `recrutar.sh` ganha o ramo Orca (D3). Ele monta a `--spec-file` (role com `<SK>`, nota e bloco de retorno), chama `worker-start` com `--agent` pela família do papel e `--model`/`--effort` de `karazhan.json`, e imprime o nome e o `dispatchId`. `scripts/delegar.sh <dispatchId> --nota <arquivo>` faz o `send --type handoff`. O ramo Maestri do `recrutar.sh` não muda.
- Possui: `skills/sdd-karazhan/scripts/recrutar.sh`, `skills/sdd-karazhan/scripts/delegar.sh`, `skills/sdd-karazhan/config.json`, `tests/test_recrutar.sh`, `tests/test_delegar.sh`.
- Aceite:
  - Builder sai com `--agent claude` e Reviewer com `--agent codex`;
  - a spec-file começa pelo role com `<SK>` trocado e contém a nota literal;
  - tier sem entrada não passa `--model`;
  - `--display-name "<Nome> · <Papel>"`;
  - `dispatchId` na segunda linha do stdout;
  - `delegar.sh` usa `--body-file` e `--type handoff`;
  - nenhum `maestri` é chamado no modo Orca;
  - os códigos de saída 0, 2 e 3 são os de hoje (4 e 5 não existem no modo Orca).
- Depende de: WP-02 (usa o `lib/orca.sh`, que é da WP-02). Pré-condição: piloto do Codex no sandbox.

## WP-04 — roles e painel

- Objetivo:
  - Os `agents/*.md` trocam "seu nome está em `maestri list` (You:)" por uma regra neutra de modo: o nome e a nota estão na nota `tasks-<Nome>` (Maestri), na spec do Task (Orca) ou na mensagem (subagente).
  - Ganham o canal de retorno no Orca: `worker_done` com o bloco fixo, `escalation` e `ask`.
  - `painel.sh --publicar` no modo Orca grava `painel.md` e o comentário do worktree.
- Possui: `skills/sdd-karazhan/agents/**`, `skills/sdd-karazhan/scripts/painel.sh`, `tests/test_painel.sh`.
- Aceite:
  - cada `agents/*.md` cita os três modos;
  - os limites de palavras continuam;
  - `painel.sh` no modo Orca não chama o `maestri` e chama `orca worktree set --comment`.
- Depende de: WP-01.

## WP-05 — prosa, migração e versão 0.2.0

- Objetivo:
  - `SKILL.md`: a seção "Antes de tudo" passa a usar `sdd_modo`, e a descrição cita o Orca como gatilho.
  - `ciclo.md`, `recrutamento.md` (nova seção "Modo Orca", com a tabela do `levantamento.md`), `convocacao.md` e `painel.md`.
  - README, CHANGELOG com a migração e plugin em 0.2.0.
  - `scaffold.sh`: o `karazhan.json` novo ganha a chave `orca`.
- Possui: `skills/sdd-karazhan/SKILL.md`, `skills/sdd-karazhan/references/**`, `skills/sdd-karazhan/scripts/scaffold.sh`, `README.md`, `CHANGELOG.md`, `.claude-plugin/**`, `tests/test_docs.sh`, `tests/test_manifests.sh`.
- Aceite:
  - versão 0.2.0 nos manifests;
  - `recrutamento.md` com a seção Modo Orca e o `worker-start`;
  - `SKILL.md` com os três modos;
  - limites de palavras mantidos;
  - `run.sh` sai 0.
- Depende de: WP-02, WP-03 e WP-04.

## Fora de escopo

- Remover o modo Maestri (D2).
- Reviewer em Codex sem terminal, Git Manager como script e métricas de custo: continuam fora, como na 002.
- `gate-create` para o checkpoint da spec, automations do Orca e workers em outra máquina (`--on`).
- Push, PR e publicação do plugin.

## Perguntas em aberto para o usuário

1. **Base:** a 003 sai de `main` depois do merge da 002 (recomendado), ou empilhada direto na `feat/002-licoes-em-script` enquanto o merge não acontece?
2. **Piloto do Codex:** a Fase 2 já confirmou que o Codex roda `orca orchestration send` dentro do sandbox? Se não, a WP-03 espera o piloto, ou o Reviewer no Orca começa como Claude em modelo diferente, com a mesma degradação do modo subagente?
3. **Modelo por tier:** aceita a chave `orca.tiers` em `karazhan.json`, com uma pergunta única sobre `orca agent models`, ou prefere nunca passar `--model` e usar sempre o padrão do agente no Orca?
4. **Telas de trust e hooks:** se o piloto mostrar o worker parado numa tela de trust ou de hooks, você resolve na aba (o `recrutar.sh` só avisa), ou isso bloqueia o modo Orca até haver solução no próprio Orca?
5. **Worktrees:** worktrees do Orca com `--branch` da convenção (D4a, recomendado), ou manter `.worktrees/` dentro do repo (D4b)?
6. **Maestri na transição:** mantém o modo Maestri congelado até a Fase 4 (D2, recomendado), ou já remove na 003?
7. **Bloco "Retorno no Orca" nos roles:** pode ir para `references/` e ficar só uma linha nos `agents/*.md`, por causa do limite de 250 palavras?
8. **Versão:** 0.2.0 (novo modo) ou 0.1.5?
