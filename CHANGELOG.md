# Changelog

## 0.4.1 — 2026-12-11

Palavra na spec deixa de decidir o gatilho de UI.

1. `toca-ui.sh`: o veredito (`ui: sim|não`) sai só dos sinais de fato (e-mail e relatório HTML, extensão, caminho, arquivo de sistema, Python de tela) e da seção `## UI` na spec. A linha `motivos:` não traz mais `palavra "<p>" na spec`.
2. As palavras da lista achadas na spec saem numa terceira linha, sempre: `indícios: <p1> · <p2>` ou `indícios: nenhum`. Indício sem sinal dá `ui: não`; o Orchestrator não convoca o UIUX Reviewer, não pergunta e não registra desvio. Mudança de tela, relatório HTML ou e-mail HTML sem arquivo de UI se declara com a seção `## UI`.
3. `references/revisao-ui.md` e `README.md` dizem que palavra é indício e não decide.

## 0.4.0 — 2026-12-11

Endurecimento: o papel sai do alcance do agente, a guarda de Bash fica pequena e contra acidente, e a barreira passa a ser a conferência do estado depois do fato. Uma regra só para as rodadas de revisão.

1. Papel em `<git-dir>/sdd-role`, fora da árvore: `git clean -fdx` não o alcança. Os hooks acham o papel subindo os diretórios, sem chamar o `git`; o `.sdd-role` antigo ainda é lido.
2. A guarda de Bash barra `--no-verify`, `git commit -n`, `hookspath` e `git clean -x`/`-X`, para todo papel.
3. `guard-install.sh` e `worktree.sh` barrados como programa, script de shell ou `source`.
4. `.git` protegido para todo papel; o `pre-commit` barra o worktree marcado em `<git-common-dir>/sdd-guardados` que perdeu o papel.
5. A barreira é a conferência: guarda de Bash pequena (no máximo 150 linhas, compostos, invólucros, `bash -c`, shell lendo do stdin), `stop-guard.sh` no `Stop`/`SubagentStop` e `guardrails.md` reescrito com franqueza.
6. `onFailure: block` nas duas guardas de `PreToolUse` e teto de 64 alvos por comando.
7. Na revisão, o Git Manager faz checkout da branch da WP no worktree do Reviewer e devolve o SHA em revisão, que vai na nota; aprovada, o UIUX Reviewer revisa e o merge entra pelo SHA aprovado, nunca pela branch.
8. `dry-run` só quando o `run.sh` passa a flag (`tem_dry_run`, em `lib/common.sh`), no `wp-check.sh` e no `inventario.sh`.
9. Reviewer novo por WP; a rodada 2 da mesma WP vai ao mesmo worker.
10. Oráculo conferido pelo Reviewer, até 60 s por arquivo no Architect e teto de 120 s por arquivo no `wp-check.sh` (`SDD_ACEITE_TETO`); a etapa `testes` roda `tests/run.sh` quando existe.
11. `nota.sh` com `--sha`, `--rodada`, `--defeitos` e `--desde`.
12. A seção da WP na nota termina na próxima linha `## `, qualquer que seja.
13. A rodada 2 confere só os defeitos da rodada 1, com o `wp-check.sh --regressao` inteiro.
14. Saem os tetos de palavras dos roles e da `SKILL.md` e o "Builder novo"; o `git-manager.md` e o `orchestrator.md` citam os caminhos completos.
15. `inventario.sh`: spec com lane `aprovado…` ou `pronto…` conta como pronta.
16. `inventario.sh`: `repo: novo` só sem git ou sem arquivo rastreado; `testes: sim` também com `scripts.test` no `package.json`.
17. Um parser do `## Dentro` (`dentro_itens`, em `lib/tasks.sh`) para o `donos.sh` e o `toca-ui.sh`; `tests/aceite/` não conta como órfão.
18. Prosa do Maestri em `references/maestri.md`, fora do caminho do Orca; `codex:` do inventário olha o PATH nos modos `orca` e `subagente`.
19. Uma regra de alvo em `lib/guard.sh` para o `path-guard.sh` e o `bash-guard.sh`: temporário e caminho ignorado pelo git ficam livres.

**Limites conhecidos**
- A guarda de Bash é contra acidente, não é fronteira; a barreira é a conferência (`wp-check.sh`, `pre-commit`, `stop-guard.sh`). Ela não pega: glob que alcança nome protegido por prefixo (`rm pkg/.gi*`), `source -- <script>`, `bash -O <opção> -c`, `sed -i` com sufixo separado e operando depois de `--` no `sed`, opção global de `git` com valor antes do subcomando e operando depois de `--` em `git commit` e `git clean`, fallback sem `lib/` dentro de git aninhado, e `cp -- --target-directory=…`.
- Dentro de `[[ … ]]` depois de `&&` ou `||`, e em `time [[ … ]]`, `>` e `<` ainda contam como redirecionamento: `[[ a && c > d ]]` é barrado por engano.
- Um redirecionamento colado em `]]` (por exemplo `[[ a ]]>f`) passa sem checagem.
- O arquivo do papel (`<git-dir>/sdd-role`) e o marcador (`<git-common-dir>/sdd-guardados`) são protegidos pelo caminho exato: apagar ou mover uma pasta acima deles, ou chegar por alias do sistema de arquivos, não é barrado pela guarda. Se o papel sumir e o marcador ficar, o `pre-commit` barra o commit.

**Migração**
- Rode `guard-install.sh` de novo em cada worktree aberto: ele grava o papel em `<git-dir>/sdd-role`, marca o worktree em `sdd-guardados` e apaga o `.sdd-role`. Até lá o worktree segue guardado pelo `.sdd-role`, mas exposto ao `git clean -fdx`.
- O `onFailure: block` exige Claude Code 2.1.295 ou mais novo.

## 0.3.0 — 2026-12-09

Papel novo: o **UIUX Reviewer**, obrigatório quando a mudança toca UI/UX, inclusive relatório e e-mail HTML. Ele revisa o que o usuário vê; o Reviewer de código continua revisando correção e requisito.

- `toca-ui.sh [--spec] [--tasks] [--base]`: imprime `ui: sim` ou `ui: não` e os motivos, pelos quatro grupos de sinais (e-mail e relatório HTML primeiro; front-end e telas; palavras da spec; seção `## UI`). Sem opção, olha o `git ls-files`. No e-mail HTML, a regra é por arquivo: num `.py`, uma chamada de montagem de e-mail e um marcador de HTML em qualquer ponto do mesmo arquivo bastam. Sai 0 nos dois casos e 2 em argumento inválido.
- Papel UIUX Reviewer: role `agents/uiux-reviewer.md`, prefixo e pool `ui` (os Ancestrais), sempre Claude tier `capaz`, nunca Codex. Reprova só pelos casos B1 a B5 de `references/principios-ui.md`; o resto vai em `observações:`. Regras do papel em `references/revisao-ui.md`.
- Lugar no ciclo: conselho na spec (só a seção `## UI`), revisão de cada WP de UI depois do Reviewer de código (lane `aprovado` só com os dois `ok`) e pouso de UI do andar, só com `ui: sim`. Na nova rodada, só o que reprovou; depois de duas rodadas sem resolver, a decisão vai ao usuário em `bloqueios.md`.
- Guarda: papel `ui` com a regra do `rev` (nenhum commit, nenhuma escrita pelas ferramentas nem pelo shell), com mensagens que dizem "UIUX Reviewer". `nota.sh ui WP-NN` gera a nota com a seção `## UI` literal, o `DESIGN.md` e a pasta das capturas. O `inventario.sh` mostra o papel do pool `ui`.
- `worktree.sh ui NNN-slug`: o worktree do UIUX Reviewer, com a forma do `rev` (`<repo>-NNN-slug-ui` no Orca, `.worktrees/ui` nos outros modos), desanexado.
- `recrutar.sh uiux-reviewer`: no Orca, worker Claude com o nome "<Nome> · UIUX Reviewer", do novo campo `rotulo` em `orca.papeis`; no Maestri, sai 2 e diz que lá o papel roda como subagente.
- Git Manager: depois do pouso de cada WP, remove o worktree e a branch dela sem pedir ok (`worker-stop` do Builder, `orca worktree rm` ou `git worktree remove`, conferência com `git merge-base --is-ancestor` e só então `git branch -D`). Os worktrees do andar (`rev` e `ui`) continuam saindo só com o ok do usuário. O role usa `<SK>/scripts/worktree.sh` com o caminho completo e cita os três modos.
- `SKILL.md`, `convocacao.md`, `ciclo.md`, `recrutamento.md`, `orca.md` e o README descrevem o papel.

**Migração**
- Nada a fazer nos projetos em curso. O UIUX Reviewer só entra em andares com `ui: sim`.

## 0.2.0 — 2026-12-09

O Orca vira o modo principal. O Maestri continua suportado como modo legado, congelado (só correção), e o modo subagente continua como reserva.

- Modo: `sdd_modo` (`lib/common.sh`) imprime `orca`, `maestri` ou `subagente`, e a primeira regra que vale decide: `SDD_MODO` válida; sessão aberta pelo Orca (`ORCA_TERMINAL_HANDLE` ou `ORCA_WORKSPACE_ID`) com `orca status` saindo 0; `maestri list` saindo 0; o resto. O `inventario.sh` ganha a nona linha, `modo:`, no fim; as oito primeiras não mudam. O `pick-name.sh` no Orca lê os nomes em uso dos workers vivos (`orca orchestration worker-list`).
- Worktrees: `worktree.sh wp NNN-slug WP-NN --paths <csv>` e `worktree.sh rev NNN-slug`. No Orca, `orca worktree create` com a branch da convenção (`feat/NNN-slug-WP-NN`, `feat/NNN-slug-rev`) e os nomes `<repo>-NNN-slug-WP-NN` e `<repo>-NNN-slug-rev`, fora do repo; o do Reviewer termina desanexado. Nos outros modos, `.worktrees/WP-NN` e `.worktrees/rev`, como antes. Nos dois, `guard-install.sh` e `setup.sh`.
- `recrutar.sh` ganha o ramo Orca: monta a `--spec-file` com o role (`<SK>` trocado pelo link), a nota do `nota.sh` e o bloco "Retorno no Orca" de `references/orca.md`; dá o nome com `orca worktree set --display-name "<Nome> · <Papel>"` (o `worker-start` não aceita `--display-name` em worktree existente; falha só avisa) e sobe o worker com `orca orchestration worker-start`. Agente, forma e tier saem da tabela `orca.papeis` do `config.json`; modelo e esforço, de `orca.tiers` no `karazhan.json`. Builder em Claude; Reviewer em Codex, e em Claude só com `--contingencia-claude` depois do sim do usuário. Antes de um worker Codex, confere a regra de execpolicy e avisa se faltar. Nunca passa flag de bypass. Imprime o nome e o `dispatchId`; saídas 0, 2 e 3.
- `delegar.sh <dispatchId> --wp WP-NN --nota <arquivo>`: manda a nota reescrita por `orca orchestration send --type handoff --body-file`.
- Git Manager: subagente do Orchestrator, em Claude barato (Haiku), nos três modos e nos três tamanhos. No Maestri, a Grande deixa de ter Git Manager terminal.
- `references/orca.md`: bloco "Retorno no Orca" (`worker_done`, `escalation`, `ask`), hooks no padrão e trust nunca aceito por tecla, as seis regras sugeridas de `/permissions`, Codex em "Approve for me" (nunca full-access), a regra de execpolicy e a escalação falsa na abertura do Codex. Os roles citam os três modos e apontam para ele.
- `painel.sh --publicar` no Orca grava `.claude/specs/painel.md` e comenta o worktree atual (`<NNN-slug>: X/Y pronto`).
- `SKILL.md`, `ciclo.md`, `recrutamento.md` (seção "Modo Orca" primeiro), `convocacao.md` e `painel.md` descrevem os três modos, com o Orca primeiro.
- `scaffold.sh`: o `karazhan.json` novo leva `"orca": {"tiers": {}}`.

**Migração**
- Pré-requisitos do modo Orca, que a skill nunca grava: Codex em "Approve for me" (Orca, Settings > Agents) e a regra de execpolicy em `~/.codex/rules/default.rules` (`references/orca.md`). Sem a regra, o Reviewer Codex não fala com o coordenador.
- `karazhan.json` existente: o Orchestrator acrescenta `orca.tiers` com a pergunta única sobre `orca agent models`, uma vez por máquina. Tier sem entrada usa o modelo padrão do agente.
- No Orca não há role global: o texto do role vai na spec do worker. Roles do Maestri ficam como estão.
- Maestri: nada muda nos scripts. Só a folha da Grande passa a ter o Git Manager como subagente.

## 0.1.4 — 2026-12-07

Lições repetidas do Maestri viram script.

- Raiz estável da skill: o `inventario.sh` mantém o link `~/.claude/sdd-karazhan/sk` apontado para a raiz física da versão instalada (cria se falta, troca se aponta para outra versão ou quebrou, só avisa se o caminho existe e não é link). `$SDD_SK_LINK` troca o caminho. Roles, notas e delegações usam caminhos sob o link, que sobrevivem à atualização do plugin. O stdout do inventário não muda.
- `recrutar.sh`: recruta no Maestri com role, ícone e cor do papel, lê o nome final (`<Nome> #2`), põe `.maestri/` no `info/exclude`, cria e conecta a nota `tasks-<nome final>` e lê a tela até ocioso, mandando só as teclas da tabela `maestri.telas` do `config.json` (trust do Claude e do Codex, update do Codex, hooks do Codex). Hooks nunca são aceitos: a tecla segue sem confiar. Saídas: 0 ocioso, 2 argumento inválido, 3 `maestri` falhou, 4 tela desconhecida ou que pede decisão, 5 timeout.
- `espera.sh`: lê a tela até o agente ficar ocioso, sem mandar tecla; rode antes de ler um retorno. Mesmos códigos de saída.
- `nota.sh`: imprime a nota `tasks-<Nome>` do Builder, do Reviewer ou do pouso, com o `wp-check` sob o link. Builder e Reviewer levam o bloco da WP de `tasks.md` e a seção da WP de `spec.md` copiados literalmente; o pouso não leva bloco nem seção, só o `wp-check` com `--tudo` e o critério. O Orchestrator cria a nota (`recrutar.sh --nota`, `maestri note create --name` ou `note write`).
- `references/recrutamento.md` e `references/ciclo.md` usam os três scripts e o link; os comandos `maestri` à mão ficam como alternativa.

**Migração**
- Rode o `inventario.sh` uma vez para criar o link.
- Roles criados até a 0.1.3 gravaram o caminho de versão do cache (`.../plugins/cache/sdd-karazhan/sdd-karazhan/0.1.3/skills/sdd-karazhan`), que some na atualização. Na próxima sessão o Orchestrator compara cada role com o texto gerado com o link e mostra o diff. Eles são reescritos uma vez, só com o seu ok: `maestri role write` continua só com o usuário, de preferência sem recruta vivo com aquele role, porque reescrever pode reiniciá-lo. Sem o ok, o Orchestrator não recruta com o role antigo (o do `Orchestrator` segue como está).

## 0.1.3 — 2026-11-16

- `bash-guard.sh`: hook `PreToolUse` para `Bash` (`hooks/hooks.json`). Acha, por heurística, os alvos de escrita do comando (`>`, `>>`, `&>`, `N>`, `tee`, `sed -i`, `perl -i`, destino de `cp`/`mv`/`install`/`ln`, origem do `mv`, `rm`, `touch`, `truncate`, `dd of=`), também dentro de `&&`, `||`, `;`, `|` e `bash -c '...'`, com chaves sem aspas expandidas e glob sem aspas bloqueado quando pode casar com alvo proibido, e aplica as regras do `path-guard.sh`: o Builder não escreve pelo shell fora dos paths, em `.sdd-role`, em `tests/aceite/**` nem fora do worktree; o Reviewer não escreve. `/dev/null`, `/dev/std*`, `/tmp`, `/private/tmp` e `$TMPDIR` ficam livres. Limites (em `guardrails.md`): escrita por dentro de programa (`python`, `node`), alvo com `$`, crase, `~` ou `$'...'`, `$(...)`, `xargs`, `find -exec` e symlink (a resolução é só lexical); valem o role, o `pre-commit` e o `wp-check.sh`.
- `lib/guard.sh`: `canon`, `norm`, raiz do worktree, leitura do `.sdd-role` e regras do Builder saem do `path-guard.sh` e são usadas pelos dois hooks. O `path-guard.sh` não muda de comportamento.
- Suíte volta a passar no `/bin/bash` 3.2 do macOS: sintaxe do `case` dentro de `$( )` no `wp-check.sh` e `agents/orchestrator.md` dentro do limite de 250 palavras.

- `wp-check.sh`: sem `feat/<slug>`, a base sai da branch da WP (`feat/NNN-slug-WP-NN` sem o sufixo, também com HEAD desanexado no worktree do Reviewer). `main` fica como último recurso e aparece no resumo como `base: main (aviso: …)`, para `fora-dos-paths: falha` não ser lido como defeito da WP.
- Orchestrator não roda `wp-check.sh` nem testes: a evidência é do Builder (sem flag) e do Reviewer (`--regressao`). Antes do commit, `diff` e `fora-dos-paths` saem vazios e não são evidência.
- Worktree sem `setup.sh`: o Git Manager devolve `bloqueado` em vez de deixar o Builder instalar dependência, o que cai em prompt de permissão e para o andar.
- Dispensar agente no Maestri apaga também a nota `tasks-<Nome>` dele, antes do `dismiss`. Antes a nota ficava órfã no canvas, fora do alcance do CLI. O ok do usuário para dispensar cobre as duas; `painel-NNN-slug`, notas de quem continua e notas do usuário ficam.

## 0.1.2 — 2026-10-24

- Worktrees das WPs e do Reviewer ficam dentro do repo, em `.worktrees/WP-NN` e `.worktrees/rev`, escondidos pelo `info/exclude` do git. Nada mais de pastas irmãs na raiz de projetos.
- `scaffold.sh` cria `.claude/specs/.gitignore`: `equipe.md`, `painel.md`, `karazhan.json`, `mapa.md` e `bloqueios.md` não vão para o git.
- Arquivos versionados (`tasks.md`, `decisoes.md`) usam o papel (`Dono: Builder`), nunca o nome do personagem.
- `mapa-padrao.md` e exemplos da rubrica sem nomes de repos ou serviços internos.

**Migração**
- Worktrees antigos em `../<repo>-WP-NN` e `../<repo>-rev`: o andar em curso continua neles (os caminhos saem do `git worktree list`). No pouso, o Orchestrator propõe `git worktree remove` dos que estão limpos e integrados, só com o seu ok.
- `equipe.md`, `painel.md`, `karazhan.json`, `mapa.md` ou `bloqueios.md` já commitados em `.claude/specs/`: rode o `scaffold.sh` uma vez e `git rm --cached` neles. Guarde antes uma cópia do `karazhan.json`: o `pull` desse commit noutro clone apaga o arquivo local (presets).

## 0.1.1 — 2026-10-24

- Nome no canvas é o personagem (inicial maiúscula); o badge mostra o papel. Roles do Maestri genéricos e globais.
- Tudo do agente fica na nota `tasks-<Nome>`.
- Orchestrator se renomeia com `maestri arrange`; o role `Orchestrator` é atribuído por você, uma vez, pelo app.
- Ícone e cor por papel no `recruit`. `maestri role delete` só com o seu ok.

**Migração (breaking)**
- Engineer virou **Builder**: chave `eng` → `bld`, `eng_max` → `bld_max`. `role=eng` e `eng_max` ainda são aceitos.
- Roles antigos (`Engineer`, roles com nome de personagem): `maestri role list` e `maestri role delete "<Nome>"`.

## 0.1.0 — 2026-10-23

- Primeira versão: convocação por inventário, contrato em níveis, oráculo de aceite, guardrails (`path-guard`, `pre-commit`, `wp-check`) e elenco de Warcraft.
