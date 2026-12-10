# Ciclo

Sete passos, sempre nesta ordem. Os scripts ficam em `scripts/` da skill. A raiz que os agentes recebem é o link estável `~/.claude/sdd-karazhan/sk` (`$SDD_SK_LINK` se definida), que o `inventario.sh` mantém apontado para a versão instalada; nunca o caminho do cache do plugin, que muda a cada versão. O Orchestrator passa **caminhos absolutos** sob o link a todo agente, inclusive ao Reviewer no Codex. Nos roles essa raiz é o placeholder `<SK>`, o único deles, preenchido ao criar o role do papel (`references/recrutamento.md`); o resto do que é de cada agente vai na nota: `tasks-<Nome>` no Maestri, a spec do Task do worker no Orca, a mensagem no modo subagente.

Modo: o `sdd_modo` decide (`orca`, `maestri` ou `subagente`; `SKILL.md`, Antes de tudo). Onde um passo muda com o modo, o texto diz qual; o Orca vem primeiro, o Maestri é legado ainda suportado e o subagente é a reserva. Scripts rodam na raiz do repo alvo, salvo indicação.

## 1. Inventariar

```bash
scripts/inventario.sh            # nove linhas de fatos: repo, módulos, áreas, specs, mapa, presets, conectados, bld_max, modo
orca agent installed             # modo Orca: agentes instalados (claude, codex); orca agent models para orca.tiers
maestri preset list              # modo Maestri: presets do workspace
scripts/pick-name.sh orch        # Orca: só sem a linha Orchestrator: em equipe.md; Maestri: só se o You: não é nome do pool orch (ver abaixo)
```

- A linha `modo:` é o `sdd_modo`. Diga o modo e as degradações na primeira linha do relatório.
- Orca: `orca.tiers` sem a entrada `agente/tier` que a folha vai usar, faça a pergunta única (`references/recrutamento.md`, Modo Orca) antes de convocar. Maestri: preset sem entrada em `.claude/specs/karazhan.json`, a pergunta única dos presets.
- O script só coleta fatos. Não lê o pedido nem decide o time.
- O `inventario.sh` também mantém o link `~/.claude/sdd-karazhan/sk` (`$SDD_SK_LINK`) na raiz física da skill: cria se falta, troca se aponta para outra versão ou quebrou, e só avisa em stderr se o caminho existe e não é link. Roles, notas e delegações levam caminhos sob o link (`<link>/scripts/wp-check.sh`), que sobrevivem à troca de versão do plugin.
- Nome do Orchestrator no Orca: a linha `Orchestrator: <Nome>` de `equipe.md`; sem ela, `pick-name.sh orch` e grave a linha. O Orca não tem `You:` nem `arrange`: nada é renomeado, e a linha do role Orchestrator não se aplica.
- Nome e role do Orchestrator no Maestri: `references/maestri.md`, lido só com `modo: maestri`. Modo subagente: só o sorteio.

## 2. Decidir

- Antes da folha, leia as entradas `lição` de `decisoes.md` (passo 7): elas valem como regra para esta feature.
- Com o pedido e o inventário, aplique `references/convocacao.md`: nível de contrato (0/1/2), tamanho do time, papéis, tiers, presets (no Orca, `agente/tier`) e nomes (`pick-name.sh <prefixo>` por papel). O Git Manager é subagente em todo modo e tamanho.
- Nível 0: o Orchestrator diz ao usuário que não vai usar a skill e para; o usuário faz direto.
- Mostre a folha (sete linhas, porquê inline; a linha `Tamanho:` diz Pequena, Média ou Grande). Pequena: siga sem esperar; os terminais só nascem depois do checkpoint da spec (passo 3), e o usuário responde `para` para ajustar o time. Média e Grande: espere uma palavra.
- Chamada nominal (`arch bld rev git`): só os papéis pedidos; `arch` nominal é terminal. `bld` sem `git` ou `rev` sem `bld`: mostre o motivo e pergunte de novo. Não complete a lista por conta própria. `grande` sozinho não é chamada nominal: só força o tamanho Grande.
- `Reviewer: NÃO CONVOCADO (sem Codex)` na linha `Terminais:`: pergunte ao usuário se segue sem Reviewer, se configura o Codex (Orca: instalado, em "Approve for me" e com a regra de execpolicy, `references/orca.md`; Maestri: um preset Codex) ou, só com o sim dele, se o Reviewer sobe em Claude noutro modelo (no Orca, `recrutar.sh --contingencia-claude`), com a degradação em `decisoes.md`. Não siga em silêncio.
- Registre em `decisoes.md` cada papel convocado e o sinal que o justificou; desvio da rubrica, com o motivo.
- `repo: novo`: duas folhas. Folha 1 (git + arch, com `Tamanho: a definir (até o plan.md)`) sempre espera uma palavra, porque o tamanho ainda não existe; o Git Manager subagente faz `git init -b main`, `.gitignore` e commit vazio, e o Architect escreve `spec.md` e `plan.md`. Folha 2 sai depois do `plan.md`, com uma área por fronteira (módulo ou pacote do `plan.md`, não arquivo), e segue as regras normais.
- Folha com Recon: rode-o como subagente com `agents/recon.md` antes do Architect (passo 3). Sem Recon, o Architect lê o mapa válido existente (`.claude/specs/mapa.md` ou `<brain_dir>/repos/<repo>.md`) mais o `mapa-padrao.md`.

## 3. Contratar

```bash
scripts/scaffold.sh NNN-slug     # NNN = próximo número livre em current/ e archive/
```

- Spec existente (`spec=sim`): siga a regra da rubrica; continuar ou reusar slug dispensa o `scaffold.sh`.
- Architect terminal (2+ áreas, chamada nominal `arch` ou Grande): conduz a descoberta e escreve `spec.md` e `plan.md`. No Orca é um worker na raiz do repo, e a descoberta acontece na aba dele, que o usuário abre no Orca.
- Architect subagente (demais casos): escreve a spec curta com o que o Orchestrator passar. Na Pequena, a conversa de descoberta com o usuário é do Orchestrator, que entrega as respostas ao subagente; o Architect só escreve.
- Nível 1: spec de 1 página com comandos de aceitação; `plan.md` opcional. Nível 2: spec curta, testes de contrato e fixtures aprovados pelo usuário antes das WPs de implementação, `plan.md` obrigatório. Pequena + Nível 2: spec curta + lista dos testes de contrato exigidos; `plan.md` só com mais de uma WP.
- Brownfield: o Architect confere `tests/test_<mod>*` dos módulos que mudam. Sem teste, a WP-01 é o teste de caracterização (fixture gravada em `tests/fixtures/`, teste em `tests/`), feita em série pelo mesmo Builder da WP que muda o módulo, no mesmo worktree, antes dela, e revisada antes da WP do módulo. Não conta como área nem muda o tamanho. O oráculo dela, `tests/aceite/test_wp01_<mod>.py`, confere que `tests/test_<mod>*.py` existe (glob não vazio) e passa: `subprocess.run([sys.executable, "-m", "pytest", *arquivos])` com `returncode == 0`.
- Projeto novo: onda 1 é o esqueleto, em série, por um Builder seguindo `mapa-padrao.md`; depois, paralelo. O Builder do esqueleto roda o `setup.sh` depois de escrevê-lo, para o `aceite` já ter pytest.
- Architect escreve um arquivo de aceite por WP, `tests/aceite/test_wp<NN>_<slug>.py` (ex.: `test_wp01_filtro.py`, `test_wp02_envio.py`; um teste por critério de aceite da WP; Nível 2 também contrato e fixtures), antes das WPs começarem: oráculo que o Builder não edita (`references/guardrails.md`). Teste de contrato (Nível 2) vai no arquivo da WP dona da fronteira. Toda WP tem o seu arquivo: havendo algum `test_wp*`, WP sem arquivo dá `aceite: falha`.
- UI: o Orchestrator roda `scripts/toca-ui.sh --spec <spec.md> --tasks <tasks.md>` na raiz do repo e lê `ui: sim|não` e os motivos (regras em `references/revisao-ui.md`). Com `ui: sim`, o Architect escreve a seção `## UI` (`references/principios-ui.md`, seção 7) e o UIUX Reviewer, como subagente, lê só essa seção e o `DESIGN.md` e devolve `spec-ui: ok` ou `spec-ui: lacunas`. É só conselho: o Architect decide o que incorpora, e o checkpoint não espera `ok`.
- Checkpoint: o usuário aprova spec e oráculo juntos, em todo nível que tem `tests/aceite/`; o Git Manager só commita `tests/aceite/**` depois desse ok. O Orchestrator nunca escreve spec.

## 4. Particionar

- Escreva uma WP por bloco em `tasks.md`, no formato do template do `scaffold.sh` (`### WP-NN — título`, `- Lane:`, `- Dono:` (o papel, `Builder`, nunca o nome do agente), `- Possui:`, `- Fora de escopo:`, `- Objetivo:`, `- Aceite:`, `- Evidência:`, `- Depende de:`).
- O nome do agente fica só em `equipe.md`, que é local: o `scaffold.sh` cria `.claude/specs/.gitignore` com `equipe.md`, `painel.md`, `karazhan.json`, `mapa.md` e `bloqueios.md`. Vão para o git `spec.md`, `plan.md`, `tasks.md`, `tasks-done.md`, `decisoes.md` e `tests/aceite/**`, sem nome de personagem (em `decisoes.md` o autor é o papel).
- Um dono por path. `deploy/**`, `run.sh` e `setup.sh` têm dono explícito quando tocados.
- Ondas pelo campo `Depende de`.
- Cada WP deixa a branch mergeável: depois do merge dela, `feat/NNN-slug` roda e passa nos testes do que já existe, sem nada pela metade. Tamanho de WP: 30 a 90 minutos de trabalho do Builder; maior que isso, divida em duas WPs.

```bash
scripts/donos.sh NNN-slug        # precisa sair 0: orfaos: 0 e duplicados: 0
```

Lanes: `planejado` → `fazendo` → `revisão` → `aprovado` → `pronto` (integrada).

## 5. Recrutar

Git Manager primeiro: subagente do Orchestrator em todo modo e tamanho, em claude/barato (Haiku), no checkout do Orchestrator. Nesta ordem (`agents/git-manager.md`):

1. `.worktrees/` no `info/exclude` comum, antes de qualquer commit no principal e de todo `worktree add`: os worktrees ficam dentro do repo, e sem a linha o `git add -A` do principal tentaria embuti-los. Fica fora do `.gitignore` versionado: o repo do usuário não muda.
2. Branch `feat/NNN-slug` no worktree principal (`git switch -c feat/NNN-slug`, se faltar).
3. Nela, depois do checkpoint da spec, o commit de `tests/aceite/**` (e `.claude/specs/**`), no worktree principal (hook no-op). Sem isso as WPs nascem sem o oráculo.
4. Um worktree por WP da onda, em `.worktrees/WP-NN` (com `setup.sh` rodado nele), e um único worktree do Reviewer no andar, `.worktrees/rev`, desanexado, com guarda. O `rev` também precisa das dependências: `setup.sh` em `.worktrees/rev` uma vez por andar, e de novo quando `requirements*`/`pyproject.toml` mudar. Com `ui: sim`, também o worktree do UIUX Reviewer, `.worktrees/ui`, desanexado, com a guarda `ui` (nenhum commit, nenhuma escrita) e o mesmo `setup.sh`. Repo sem `setup.sh`: o Git Manager devolve `bloqueado` e o Orchestrator abre entrada em `bloqueios.md`; a WP que cria o `setup.sh` (dono explícito, `mapa-padrao.md`, instalando o pacote local em modo editável) vem antes das outras. O Builder não instala dependência: um `pip install` no worktree cai em prompt de permissão e para o andar.

```bash
EXC="$(git rev-parse --git-path info/exclude)"; mkdir -p "$(dirname "$EXC")"  # da raiz do repo
grep -qxF '.worktrees/' "$EXC" 2>/dev/null || { [ -z "$(tail -c1 "$EXC" 2>/dev/null)" ] || echo >> "$EXC"; echo '.worktrees/' >> "$EXC"; }  # antes de tudo
git worktree add .worktrees/WP-NN -b feat/NNN-slug-WP-NN feat/NNN-slug
scripts/guard-install.sh .worktrees/WP-NN bld WP-NN <paths-csv>
git worktree add --detach .worktrees/rev feat/NNN-slug        # uma vez por andar
scripts/guard-install.sh .worktrees/rev rev WP-NN <paths-csv> # para rev, WP e paths não restringem: todo commit é bloqueado
```

- Modo Orca: antes dos workers, o Orchestrator abre o Run do andar, `orca orchestration run-create --environment local --objective "NNN-slug"`. O passo 1 não se aplica, porque os worktrees ficam fora do repo, em `~/orca/workspaces/<repo>/`. No passo 4, o Git Manager cria os worktrees com `scripts/worktree.sh`, que chama `orca worktree create` com a branch da convenção, roda `guard-install.sh` e `setup.sh` e imprime o caminho; o do Reviewer termina desanexado. Com `ui: sim`, o Git Manager cria também o worktree do UIUX Reviewer, `scripts/worktree.sh ui NNN-slug`, único no andar e desanexado como o do Reviewer, e instala ali as dependências de front ou do gerador de relatório. Daqui em diante, onde está `.worktrees/WP-NN`, `.worktrees/rev` ou `.worktrees/ui`, use no Orca o caminho que o script imprimiu. Remover worktree: `orca worktree rm --worktree <selector>`; o da WP sai sem pedir ok, depois do pouso dela (§7), e os do andar (`rev` e `ui`), só com o ok do usuário.

```bash
scripts/worktree.sh wp NNN-slug WP-NN --paths <paths-csv>   # Orca: <repo>-NNN-slug-WP-NN, branch feat/NNN-slug-WP-NN
scripts/worktree.sh rev NNN-slug                             # Orca: <repo>-NNN-slug-rev (branch feat/NNN-slug-rev), desanexado
scripts/worktree.sh ui NNN-slug                              # só com ui: sim. Orca: <repo>-NNN-slug-ui (branch feat/NNN-slug-ui), desanexado
```

  Nos modos Maestri e subagente, o mesmo `worktree.sh` faz o `git worktree add` em `.worktrees/WP-NN`, `.worktrees/rev` e `.worktrees/ui`. Saídas: 0 ok; 2 argumento inválido ou `feat/NNN-slug` inexistente; 3 `orca` ou `git worktree` falhou; 4 `setup.sh` falhou (o worktree fica criado).
- Os comandos rodam na raiz do repo. O `guard-install.sh` também garante a linha `.worktrees/` no exclude, mas só depois do `worktree add`: não substitui o passo 1.
- Migração: se `git worktree list` mostrar worktrees irmãos de versão anterior (`../<repo>-WP-*`, `../<repo>-rev`), o Orchestrator não mexe neles no meio de um andar (o Git Manager segue usando os caminhos que o `git worktree list` mostra); no pouso, propõe ao usuário `git worktree remove` dos que estão limpos e integrados, só com o ok dele.

- Uma WP por Builder por andar: nova WP é novo agente, novo worktree, novo papel (`sdd-role` no diretório git do worktree) e nova nota. Única exceção: a caracterização (WP-01) e a WP seguinte do mesmo módulo correm no mesmo worktree e na mesma branch (`feat/NNN-slug-WP-01`), com o mesmo Builder. Aprovada a WP-01, o Git Manager faz o merge do SHA aprovado dela em `feat/NNN-slug` (§7) e roda de novo `scripts/guard-install.sh <worktree> bld WP-02 <paths da WP-02>` (sobrescreve o `sdd-role`); o Orchestrator delega a WP-02 reescrevendo a nota `tasks-<Nome>` (no Orca, `delegar.sh <dispatchId> --wp WP-02 --nota <arquivo>`). Sem terminal nem worktree novos: o role é o do papel e não muda; só a nota `tasks-<Nome>` é reescrita. A caracterização fixa só comportamento que deve ser preservado: mudança intencional de comportamento caracterizado é bloqueio, com emenda do Architect, e o arquivo de teste passa ao `Possui` da WP que muda o comportamento.
- Depois Builders e Reviewer (um por WP, §6), com os comandos de `references/recrutamento.md` (no Orca, `recrutar.sh`, um worker por agente, com o nome no worktree). Com `ui: sim`, também o UIUX Reviewer (Claude, tier `capaz`, nunca Codex): no Orca, `recrutar.sh uiux-reviewer <Nome> --dir <worktree ui> ...`; no subagente e no Maestri, subagente Claude no worktree `ui` (`references/revisao-ui.md`). Registre cada um em `equipe.md`; no Orca, com `agente/tier` e o `dispatchId`.

## 6. Delegar

- Mensagem de quatro linhas: objetivo, WP, fronteira, formato de retorno (o bloco fixo do role).
- Orca: a nota e o bloco "Retorno no Orca" já vão na spec do worker; a nota reescrita (rodada 2 ao mesmo worker, Builder depois da caracterização) vai por `scripts/delegar.sh <dispatchId> --wp WP-NN --nota <arquivo>`. Não há polling: `worker_done`, `escalation` e `ask` acordam o Orchestrator (`references/orca.md`). `Depende de` não vira `--deps`: só o `aprovado` do Reviewer libera a próxima onda.
- A nota `tasks-<Nome>` traz o bloco da WP e o comando exato de evidência:

```bash
scripts/wp-check.sh WP-NN --tasks <abs>/.claude/specs/current/NNN-slug/tasks.md
```

  Esse é o comando do Builder, sem flag: a etapa `aceite` roda só o arquivo da WP. `--regressao` é do Reviewer, depois do merge de integração. Só esses dois rodam o `wp-check.sh`: o Orchestrator lê o retorno, não refaz a evidência. Base padrão `feat/NNN-slug`, pelo nome da pasta da feature; sem essa branch, a base sai da branch da WP (`feat/NNN-slug-WP-NN` sem o sufixo, também com HEAD desanexado); só então `main`, com `base: main (aviso: …)` no resumo, e aí `fora-dos-paths: falha` é da base, não da WP. Nunca `--base <sha>` fixo: depois do merge de integração o diff de três pontos contra um SHA traz as outras WPs; a branch acompanha o merge. Arquivos em `.claude/` são ignorados. Antes do commit o diff sai vazio: lint, testes e dry-run valem; o diff vale na rodada do Reviewer.
- Sequência por WP: Builder `ok` → Git Manager commita no worktree da WP (`git add -A`, `SDD_GIT_MANAGER=1`), antes da revisão → Git Manager integra `feat/NNN-slug` na branch da WP (`SDD_GIT_MANAGER=1 git -C <worktree> merge --no-edit feat/NNN-slug`), antes de toda revisão, para a regressão rodar com o código das WPs já integradas. O merge do SHA aprovado da WP anterior em `feat/NNN-slug` (lane `pronto`) acontece antes da integração da próxima revisão. Conflito: o Git Manager roda `git -C <worktree> merge --abort` e abre entrada em `bloqueios.md` para o Orchestrator, não `falha` ao Builder; com um dono por path, conflito é violação de dono ou arquivo fora do `## Dentro`, e o Architect emenda a spec. O diff de três pontos continua mostrando só a WP → Git Manager posiciona o worktree do Reviewer (`git -C .worktrees/rev checkout --detach feat/NNN-slug-WP-NN`; na WP que segue a caracterização, a branch é `feat/NNN-slug-WP-01`) e devolve o SHA em revisão (`git -C .worktrees/rev rev-parse HEAD`), que vai na nota do Reviewer (`--sha <SHA>`, linha `Revisar: <SHA>`) → Reviewer roda `wp-check.sh WP-NN --tasks <abs> --regressao` (a etapa `aceite` roda o `test_wp<NN>_*.py` da WP mais os das WPs em `pronto`, já integradas em `feat/NNN-slug`, contra regressão) e lê o diff (`aceite-intacto: falha` reprova; só falha de correção ou de requisito reprova, e `observações:` não volta como defeito) → `aprovado` ou volta ao Builder. Cada reprovação é anotada no `- Evidência:` da WP em `tasks.md` (rodada e defeitos), que é a contagem das rodadas (abaixo).
- WP com UI (`ui: sim`): primeiro o Reviewer de código, depois o UIUX Reviewer. Se o Reviewer reprova, a WP volta ao Builder e o UIUX Reviewer não roda. Aprovada pelo código, o Git Manager posiciona o worktree `ui` no SHA que o Reviewer aprovou (`git -C <ui> checkout --detach <SHA aprovado>`, o `Revisar:` da nota do Reviewer; nunca pela branch da WP, que pode ser compartilhada com a WP seguinte e andar) e o Orchestrator manda a nota `nota.sh ui WP-NN … --sha <SHA aprovado>` ao UIUX Reviewer (no Orca, por `delegar.sh`). Lane `aprovado` só com os dois `ok`.
- Reprovação de UI: os defeitos vão ao `- Evidência:` da WP, e na rodada seguinte o UIUX Reviewer confere só o que reprovou. A correção passa de novo pelo Reviewer de código antes de voltar a ele. Disputa de gosto (defeito fora de B1 a B5) vai direto ao usuário.
- Revisões em série: os worktrees `.worktrees/rev` e `.worktrees/ui` são únicos, então cada revisor revisa uma WP por vez. O Orchestrator enfileira os pedidos de revisão e só manda o próximo depois do retorno do anterior.
- `pre-commit` bloqueou por arquivo fora dos paths: se for artefato gerado conhecido (`__pycache__/`, `.pytest_cache/`, `.ruff_cache/`, `*.pyc`, `.claude/settings.local.json`), o Git Manager tira do stage só esses artefatos (`git -C <worktree> rm -r --cached <artefato>`), acrescenta o padrão a `$(git -C <worktree> rev-parse --git-path info/exclude)` (num worktree ligado `.git` é arquivo, não diretório) e repete o commit uma vez. O hook para no primeiro arquivo barrado: liste todos os artefatos em stage com `git -C <worktree> diff --cached --name-only` antes de tirar. Nenhum outro arquivo sai do stage. Qualquer outro arquivo: o Git Manager devolve `bloqueado` com a lista, e o Orchestrator manda ao Builder como `falha`. O Builder remove ou move o que gerou (pode apagar arquivo não rastreado que criou pelo shell) e reporta de novo.
- Builder `bloqueado`, ou reprovação por ambiguidade de contrato ou regra de negócio, em qualquer rodada (não conta rodada): registre em `bloqueios.md` (formato em `references/painel.md`) e acione o dono da decisão (Architect para contrato, usuário para regra de negócio).
- Atualize a lane em `tasks.md` a cada passagem.

### Rodadas de revisão

| Rodada | Quem revisa | O que confere | Nota e evidência |
|---|---|---|---|
| 1 | Reviewer de código; com `ui: sim`, depois o UIUX Reviewer | a WP contra a spec e o aceite (e o oráculo da WP); estilo e sugestão não reprovam | `nota.sh reviewer\|ui WP-NN … --sha <SHA>`; `wp-check.sh WP-NN --tasks <abs> --regressao` |
| 2 | os mesmos workers da rodada 1 | só os defeitos da rodada 1 e a evidência automática; nada novo reprova, salvo regressão apontada pelo `wp-check.sh` | `nota.sh … --rodada 2 --defeitos <arquivo> --sha <SHA2> --desde <SHA1>`; `wp-check.sh WP-NN --tasks <abs> --regressao` |
| reprovou na 2 | ninguém | a WP para: entrada em `bloqueios.md`, dono o usuário (aceitar, mudar o contrato, trocar o Builder) | — |

- Vale para código e UI. Não há terceira rodada.
- Devolução ao Builder: os defeitos da rodada 1 vão num arquivo, e o Orchestrator manda `nota.sh builder WP-NN … --rodada 2 --defeitos <arquivo>` (no Orca, por `delegar.sh`); o Builder corrige só esses.
- Rodada 2: o revisor confere só os defeitos da rodada 1, com a nota que os traz e o diff da correção (`git diff <SHA1>..<SHA2>`), e o `wp-check.sh … --regressao` roda inteiro, suíte incluída, porque a correção mexe em código de produção.
- Reviewer novo por WP: o worker do Reviewer (e o do UIUX Reviewer) serve a uma WP só; a rodada 2 da mesma WP vai ao mesmo worker pelo `delegar.sh`; a WP seguinte recruta um worker novo (`recrutar.sh`) e o anterior sai (`worker-stop` ou `worker-release`) sem pedir ok, como o Builder de WP pousada. O `rev` (e o `ui`) continua o único worktree do Reviewer no andar.

## 7. Integrar

- Git Manager faz merge do SHA aprovado de cada WP `aprovado` em `feat/NNN-slug` (`git merge --no-edit <SHA aprovado>`, o `Revisar:` da nota) logo após a aprovação, antes da integração da próxima revisão; nunca pela branch da WP, que pode ter andado. Lane `pronto`.
- Limpeza depois do pouso da WP, sem pedir ok: o Git Manager solta o worker do Builder da WP (no Orca, `orca orchestration worker-stop --dispatch <id>` ou `worker-release`), remove o worktree dela (`orca worktree rm --worktree <selector>`; fora do Orca, `git worktree remove <worktree>`), confere com `git merge-base --is-ancestor <branch-da-WP> feat/NNN-slug` e só então roda `git branch -D <branch-da-WP>`; se a conferência falha depois de o worktree já ter saído, a branch fica (não é apagada) e ele devolve `bloqueado`.
- Exceção: o worker, o worktree e a branch da caracterização (WP-01) ficam até a WP seguinte do mesmo módulo pousar, porque as duas usam o mesmo Builder, worktree e branch. Os worktrees do andar (`rev` e `ui`) só saem no pouso do andar, com o ok do usuário.
- `.claude/specs/**` é commitado pelo Git Manager na branch `feat/NNN-slug`, no worktree principal (sem `sdd-role`, hook no-op), no fim de cada onda.
- Fim da onda: `scripts/painel.sh NNN-slug --publicar` e checkpoint com o usuário (`references/painel.md`). No Orca, o checkpoint é no chat; o painel grava `painel.md` e comenta o worktree.
- Push e PR só com autorização explícita do usuário.
- Erro recorrente vira harness: quando um defeito, bloqueio ou `observações:` repete um problema já visto noutra feature (em `bloqueios.md` ou `decisoes.md`), registre em `decisoes.md` uma entrada `## <data> · Orchestrator · lição: <problema>` e corrija o harness, não só o código: teste estrutural ou linha no `CLAUDE.md` do repo viram WP com dono (na feature atual ou na próxima); linha no `mapa-padrao.md` da skill, o Orchestrator propõe e o usuário aplica.
- Pouso do andar: o Git Manager posiciona o worktree do Reviewer em `feat/NNN-slug` (`git -C .worktrees/rev checkout --detach feat/NNN-slug`) e o Reviewer roda `scripts/wp-check.sh WP-NN --tasks <abs> --tudo` (qualquer WP; o diff sai vazio; nota de pouso em `references/recrutamento.md`): aprova com `aceite: ok` no `tests/aceite/` inteiro e `testes: ok`; senão volta ao Orchestrator como bloqueio.
- Pouso de UI, só com `ui: sim`, depois do Reviewer e antes do merge: o Git Manager posiciona o worktree `ui` em `feat/NNN-slug` e o UIUX Reviewer percorre o caminho inteiro, conferindo a consistência entre as WPs (mesmo termo, componente, estado e e-mail nos clientes da spec). Bloqueia; achado de outra WP é bloqueio do pouso, não reprovação retroativa. Andar com `ui: não` não tem pouso de UI.
- Depois do pouso, mova as WPs `pronto` para `tasks-done.md`, libere os nomes em `equipe.md` (a linha do Orchestrator fica), mova `current/NNN-slug/` para `archive/<dominio>/NNN-slug/` e atualize `archive/INDEX.md`. Remover os worktrees do andar ou dispensar terminal só com autorização. No Maestri, terminal dispensado leva a nota `tasks-<Nome>` dele, apagada antes do `dismiss` (`references/recrutamento.md`, Dispensar agente). No Orca, worker sai com `worker-stop` ou `worker-release` e worktree do andar com `orca worktree rm`, os dois só com o ok do usuário.
