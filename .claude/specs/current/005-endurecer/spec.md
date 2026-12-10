# Spec — 005-endurecer

> Escrita pelo Architect em 2026-12-10, sobre o `main` em `0f0ef08` (versão 0.3.0). Corrige os 19 itens da auditoria aprovada pelo usuário (`auditoria-005.md`, fora do repo; o item 20 fica fora). Nada foi implementado. O oráculo está em `tests/aceite/` (seção "Oráculo") e as WPs em `tasks.md`. Os títulos `## WP-NN` ficam no fim porque o `nota.sh` recorta a seção da WP por eles.

Arquivos desta spec: `spec.md` (este), `plan.md` (ondas e porquê), `tasks.md` (as WPs no formato do Orchestrator, com o tempo medido de cada oráculo).

## Objetivo

Fechar os buracos da guarda, da revisão e dos scripts que a auditoria de 2026-12-10 achou, com a menor mudança que faz cada caso concreto deixar de acontecer, e subir a versão para 0.4.0. Três frentes:

1. **Guarda.** O papel do worktree sai do alcance do agente; a guarda de Bash vira uma guarda pequena contra acidente; a barreira real passa a ser a conferência do estado depois do fato (pre-commit, hook `Stop`/`SubagentStop` e `wp-check.sh`), dita com franqueza no `guardrails.md`.
2. **Revisão.** Uma regra só para as rodadas (no máximo duas por WP), Reviewer novo por WP, revisão pelo SHA aprovado, o oráculo revisado e com teto de tempo, e a devolução ao Builder pelo `nota.sh`.
3. **Scripts e texto.** Os defeitos pontuais do `wp-check.sh`, `inventario.sh`, `nota.sh`, `donos.sh`/`toca-ui.sh` e o Maestri fora do caminho do Orca.

## Decisões herdadas (não reabrir)

Da auditoria aprovada: itens 1 a 19 entram, o 20 fica fora; o modo Maestri não é apagado (só a prosa sai do caminho do Orca; o código fica); no máximo duas rodadas por WP, a segunda só confere o que reprovou, depois disso decide o usuário; Reviewer de código em Codex, UIUX Reviewer em Claude tier capaz, Git Manager subagente Haiku; versão 0.4.0.

## Conferência da auditoria no código (2026-12-10)

Cada caso foi conferido no `main` (`0f0ef08`) antes do critério. Todos se confirmam. Ajustes de leitura:

- **Item 7.** Posicionar o `rev` pela branch da WP (`ciclo.md:109`, `git-manager.md:11`) não é o defeito: é assim que se acha o commit a revisar. O defeito é o SHA revisado não ficar registrado e o merge em `feat` (`ciclo.md:120`, `git-manager.md:12`) e o `ui` (`revisao-ui.md:28`) usarem a branch. O `ciclo.md:110` já posiciona o `ui` pelo SHA. A correção registra o SHA na nota (D13) e usa esse SHA no `ui` e no merge.
- **Item 8.** O `test_inventario.sh:28` espera `dry-run: não` com a fixture padrão; se o `run.sh` da fixture passar a repassar `"$@"` e a regra fosse "repassa `"$@"`" sozinha, essa linha mudaria para `sim` sem nenhum `--dry-run` no código. A D9 fecha a regra para isso não acontecer.
- **Item 10.** Achado a mais: nove oráculos antigos rodam `bash tests/run.sh` inteiro de dentro de um teste, e dois rodam scripts de `tests/*.sh` (46 s só o `test_bash_guard.sh`). É a maior parte dos 43 minutos da 004. As emendas E3 e E4 tiram isso.
- **Item 14.** O `orchestrator.md:12` diz "Dois erros: Builder novo"; o `test_docs.sh:24-25` exige "Builder novo" no `ciclo.md` e no `orchestrator.md`. Com a regra única da D11 essas exigências saem.
- **Item 18.** A tabela Maestri↔Orca está em `recrutamento.md:13-27`, dentro da seção Modo Orca.
- Nenhum item está resolvido nem errado.

## Decisões de desenho

### D1. O papel mora no diretório git do worktree (itens 1, 3 e 4)

**Arquivo do papel:** `<git-dir>/sdd-role`, onde `<git-dir>` é `git -C <worktree> rev-parse --absolute-git-dir` (por worktree: num worktree ligado, `<repo>/.git/worktrees/<nome>`; no checkout principal, `<repo>/.git`). Formato igual ao de hoje (`role=`, `wp=`, `paths=`, `root=`, `aceite=`, uma chave por linha). Fica fora da árvore: `git clean -fdx` não o alcança, e escrever nele é escrever fora do worktree, que as duas guardas já barram.

**Marcador de worktree guardado:** `<git-common-dir>/sdd-guardados`, uma linha por worktree guardado, com o `<git-dir>` absoluto dele, sem repetir. Serve só à falha fechada do `pre-commit` (abaixo).

**`guard-install.sh <worktree> <bld|rev|ui> <WP-NN> <paths-csv>`** (argumentos e saídas como hoje):
- grava `<git-dir>/sdd-role` e acrescenta `<git-dir>` a `<git-common-dir>/sdd-guardados` (sem duplicar);
- apaga `<worktree>/.sdd-role`, se existir;
- no `info/exclude`, só `.worktrees/` (a linha `.sdd-role` deixa de ser escrita; a que já existe fica);
- `uso:` e mensagem final iguais.

**Como os hooks acham o papel (`lib/guard.sh`, usado pelo `path-guard.sh`, pelo `bash-guard.sh` e pelo hook novo da D6):** a partir do `cwd` do JSON, sobe diretório por diretório até `/`. Em cada diretório `D`: se `D/.git` é diretório, `G = D/.git`; se é arquivo com `gitdir: X`, `G = X` (relativo a `D` quando não é absoluto). Se `G/sdd-role` é arquivo, a raiz do worktree é `D` e o papel é `G/sdd-role`; fim. Senão, se `D/.sdd-role` é arquivo (papel gravado por versão anterior), a raiz é `D` e o papel é esse; fim. Senão continua subindo (um `.git` sem papel, como o de um repo aninhado, não para a busca). Sem papel até `/`: o hook não faz nada (exit 0). Nenhuma chamada ao `git` na busca, então não existe "git falhou com papel acima".

**Compatibilidade de leitura com o `.sdd-role`:** sai barata (uma linha na busca) e é segura, porque o papel no diretório git vence quando existe e o `.sdd-role` continua protegido. Worktrees abertos na 0.3.0 seguem guardados sem reinstalar (mas continuam expostos ao `git clean -fdx` até rodar `guard-install.sh` de novo, e o CHANGELOG diz isso). Ela também deixa a migração ser feita em três WPs pequenas sem quebrar a suíte no meio: primeiro a leitura (WP-01), depois a guarda de Bash (WP-02), por último a gravação (WP-03).

**`.git` protegido:** `.git` e tudo sob `.git/` dentro da raiz são protegidos para todo papel, além do `.sdd-role`, que continua protegido. Sem isso, um Builder com `paths=**` poderia reescrever o arquivo `.git` do worktree e desligar a busca.

**`pre-commit`:**
- papel = `$(git rev-parse --absolute-git-dir)/sdd-role`; sem ele, `<raiz>/.sdd-role` (compatibilidade);
- sem papel: se o `<git-dir>` está em `<git-common-dir>/sdd-guardados`, barra com `bloqueado: worktree guardado sem papel; rode guard-install.sh de novo` (exit 1); senão exit 0 (checkout principal e worktrees do usuário que o sdd-karazhan não criou seguem livres);
- com papel: as regras de hoje (`ui` barra todo commit, `rev` barra com arquivo no stage, `bld` confere cada arquivo do stage); a conferência do `bld` passa a usar `guard_regra_bld` de `lib/guard.sh` (o laço próprio sai);
- `SDD_GIT_MANAGER` continua exigido.

O `root=` continua no papel (o `pre-commit` é copiado para `hooks/` e não acha a skill sozinho), mas o arquivo agora fica fora do alcance do agente, que era o agravante do item 1.

Por que não "falha fechada em todo worktree ligado sem papel", como sugeria a auditoria: o hook fica no `hooks/` comum do repo; barrar todo worktree ligado sem papel barraria os worktrees do próprio usuário no Orca e o checkout do Orchestrator quando ele é um worktree do Orca (caso desta sessão). O marcador limita a falha fechada aos worktrees que o `guard-install.sh` guardou.

### D2. Regra única de alvo para as duas guardas (item 19)

Uma função em `lib/guard.sh` decide se um alvo absoluto pode ser escrito, e o `path-guard.sh` e o `bash-guard.sh` usam a mesma. Ordem:

1. `/dev/null`, `/dev/stdout`, `/dev/stderr`, `/dev/tty` e `/dev/fd/*`: livre.
2. Fora da raiz do worktree: livre se for temporário (`/tmp`, `/private/tmp` ou `$TMPDIR`, com ou sem `/private`, sem `..`); senão barra ("fora do worktree").
3. `.git`, `.git/*` ou `.sdd-role`: barra ("`.git` é protegido" ou "`.sdd-role` é protegido").
4. Casa o `aceite=` do papel: barra ("tests/aceite é do Architect").
5. `git -C <raiz> check-ignore -q -- <rel>` sai 0 (ignorado pelo `.gitignore` ou `info/exclude`): livre, para todo papel. Falha do `git` conta como não ignorado.
6. Papel `rev` ou `ui`: barra ("Reviewer não edita arquivos" / "UIUX Reviewer não edita arquivos").
7. Casa um glob de `paths=`: livre; senão barra ("fora dos paths da WP-NN").

Consequências: `Write` em `/tmp/rascunho.txt` passa no `path-guard.sh`, como já passava no Bash; o UIUX Reviewer grava capturas em `$TMPDIR/sdd-ui/` pelas duas vias; `rm -rf node_modules .pytest_cache` e `pytest -q > pytest.log` passam quando o repo ignora esses caminhos. O `pre-commit` não usa esta regra (arquivo ignorado forçado no stage continua barrado fora dos paths).

### D3. A guarda de Bash pequena (itens 2, 3, 5.1 e o teto do item 6)

`hooks/bash-guard.sh` reescrito como guarda **contra acidente**, com **no máximo 150 linhas** (`wc -l`), usando `lib/guard.sh` (D1 e D2). Não é fronteira de segurança: a documentação do Claude Code diz o mesmo de regra sobre texto de comando. A barreira é a D6.

**Leitura do comando** (não é um parser de shell):
- separa comandos simples em `;`, `&`, `|`, `&&`, `||`, `(`, `)` e quebra de linha, fora de aspas; separa palavras em espaço e tab, fora de aspas; tira as aspas;
- corpo de here-doc (`<<FIM`, `<<-FIM`, `<<'FIM'`) não é analisado;
- dentro de `[[ … ]]`, `>` e `<` são comparação, não redirecionamento;
- a palavra do programa é a primeira depois de atribuições (`X=y`), das palavras reservadas `! if then elif else while until do { time` e dos invólucros `sudo env command builtin exec nohup nice timeout stdbuf caffeinate`; depois de um invólucro, o programa é a primeira palavra seguinte cujo nome (sem diretório) é um dos programas que a guarda olha; se nenhuma for, o comando não tem alvo.

**Barra sempre, para todo papel** (exit 2, motivo em uma linha no stderr):
- aspas `'` ou `"` sem par;
- shell (`bash`, `sh`, `zsh`, `dash`, `ksh`) lendo do stdin: sem `-c` e sem arquivo de script, ou com `-s`, ou com `<<<`;
- mais de 4 níveis de `-c` aninhados;
- `git` com a palavra `--no-verify`; `git commit` com grupo de opção curta que contém `n` (`-n`, `-nm`, `-an`); `git` com qualquer palavra que contenha `hookspath` (sem diferenciar maiúsculas: `-c core.hooksPath=…`, `git config core.hooksPath …`); `git clean` com grupo de opção curta que contém `x` ou `X`;
- programa, script de shell (`bash <arq>`) ou argumento de `source`/`.` cujo nome é `guard-install.sh` ou `worktree.sh`;
- mais de **64 alvos** no comando inteiro (teto do item 6).

**`-c` de shell:** grupo de opção curta com `c` (`-c`, `-ce`, `-lc`, `-ec`); `-o`/`+o` levam o valor seguinte; o primeiro argumento que não é opção é analisado como comando, um nível abaixo.

**Alvos**, cada um conferido pela regra da D2 (o primeiro barrado encerra com exit 2):
- redirecionamento de saída `>`, `>>`, `>|`, `&>`, `&>>`, `N>`, `N>>`: a palavra seguinte (ou colada). `>&N`, `N>&M` e entradas (`<`) não são alvo;
- `rm`, `unlink`, `touch`, `tee`, `mv`: todo argumento que não é opção (depois de `--`, todos);
- `cp`: o último argumento que não é opção, ou o valor de `-t`/`--target-directory=`;
- `sed` com `-i` em qualquer forma (`-i`, `-i ''`, `-i.bak`, `--in-place`, agrupado como `-ni`): os argumentos depois do script (sem `-e`/`-f`, o primeiro argumento que não é opção é o script).
- alvo com `$`, crase ou `~`: não é conferido (desconhecido), como hoje.
- alvo com `*`, `?`, `[` ou `{` sem aspas: vale o diretório dele (a parte literal antes do primeiro desses caracteres, até a última `/`; vazio é a raiz). Livre se o diretório é temporário, se `git check-ignore` confirma o diretório, ou, para `bld`, se um glob de `paths=` é `**` ou `<X>/**` com o diretório igual a `<X>` ou abaixo dele; `.git` e o aceite barram como sempre; o resto barra.

**O que a guarda pequena não pega** (e o `guardrails.md` diz): escrita feita por outro programa (`python`, `perl -i`, `rsync`, `patch`, `curl -o`, `find -delete`, `dd`, `install`, `ln`, `truncate`, `chmod`), `cd` antes da escrita, alvo em variável, `eval`. Isso é pego depois do fato pela D6.

### D4. `onFailure` nos hooks de guarda (item 6)

Fonte: documentação de hooks do Claude Code, https://code.claude.com/docs/en/hooks, seções "Timeouts" e "Block the action when a hook fails", lidas em 2026-12-10: no `PreToolUse`, hook de comando que estoura o `timeout` ou falha não barra a chamada, salvo com `"onFailure": "block"` no hook (exige Claude Code v2.1.295 ou mais novo; a máquina do usuário tem 2.1.341).

`hooks/hooks.json`: as duas entradas de `PreToolUse` (`path-guard.sh` e `bash-guard.sh`) ganham `"onFailure": "block"`; o `timeout` continua 10. A entrada nova da D6 **não** leva `onFailure` (uma falha do hook de parada não pode prender o agente; a barreira final é o `wp-check.sh`).

### D5. O que fica no `pre-commit` (item 5.2a)

O `pre-commit` já é a conferência por estado no commit (arquivos no stage contra os paths e o aceite). A 005 só muda a fonte do papel, a falha fechada e o laço (D1). Nada de novo nele.

### D6. Conferência depois do fato no fim do turno: `hooks/stop-guard.sh` (item 5.2b)

Fonte: https://code.claude.com/docs/en/hooks, seções "Stop input" e "Stop decision control", e https://code.claude.com/docs/en/hooks-guide ("Stop hook early exit when stop_hook_active is true"), lidas em 2026-12-10: `Stop` e `SubagentStop` recebem `cwd` e `stop_hook_active`; para impedir a parada, o hook sai 0 com `{"decision": "block", "reason": "..."}` no stdout (ou sai 2 com o motivo no stderr); com `stop_hook_active` verdadeiro, o hook deve deixar parar para não entrar em laço.

Registro em `hooks/hooks.json`: entradas `Stop` e `SubagentStop`, cada uma com um hook `{"type": "command", "command": "bash \"${CLAUDE_PLUGIN_ROOT}/skills/sdd-karazhan/hooks/stop-guard.sh\"", "timeout": 10}`, sem `matcher` e sem `onFailure`.

Comportamento:
- `stop_hook_active` verdadeiro: exit 0, sem saída (a segunda tentativa de parar passa; o `wp-check.sh` segura no merge).
- sem `jq`, ou sem papel achado a partir do `cwd` (D1): exit 0, sem saída.
- lista de arquivos alterados, relativa à raiz: os de `git status --porcelain=v1 -z --untracked-files=all --no-renames` (rastreados mudados e não rastreados; os ignorados não entram) mais, quando o HEAD está numa branch `feat/<X>-WP-NN` e `feat/<X>` existe, os de `git diff --name-only --no-renames feat/<X>...HEAD`. Saem da lista: `.claude/*` e os artefatos conhecidos do `ciclo.md` §6 (`__pycache__/`, `.pytest_cache/`, `.ruff_cache/`, `*.pyc`).
- fora da regra: para `rev` e `ui`, todo arquivo da lista (árvore suja); para os outros papéis, todo arquivo em que `guard_regra_bld` não dá 0 (fora dos paths, aceite ou `.git`).
- nada fora: exit 0, sem saída.
- algo fora: exit 0 e, no stdout, um objeto JSON (feito com `jq`) com `"decision": "block"` e `"reason"` começando por `sdd-karazhan: ` e listando os arquivos fora, separados por `, `, no máximo 20 (depois, ` e mais N`). Para `bld`: `sdd-karazhan: fora dos paths da WP-NN: <arquivos>. Desfaça antes de terminar (git checkout -- <arquivo> ou apague o que criou).` Para `rev`/`ui`: `sdd-karazhan: o Reviewer não deixa arquivo no worktree: <arquivos>. Apague ou desfaça antes de terminar.` (com "UIUX Reviewer" no papel `ui`).

Limite dito no `guardrails.md`: o Reviewer de código roda em Codex, onde os hooks do Claude Code não existem; para ele valem o `pre-commit` e o `wp-check.sh`.

### D7. O `wp-check.sh` continua a barreira do merge (item 5.2c)

As etapas `fora-dos-paths` e `aceite-intacto` já conferem o diff da WP contra o `Possui` do `tasks.md` (não contra o papel) antes do merge. Não mudam. A franqueza vai no `guardrails.md` (D8).

### D8. `guardrails.md` reescrito (itens 2 e 5.3)

O texto passa a dizer, nesta ordem: (1) a barreira real é a conferência do estado: `wp-check.sh` antes do merge (`fora-dos-paths`, `aceite-intacto`), `pre-commit` no commit e `stop-guard.sh` no fim do turno; (2) as guardas `path-guard.sh` e `bash-guard.sh` são contra acidente, com o que pegam e o que não pegam (lista da D3); (3) onde mora o papel (D1) e o marcador; (4) a regra comum de alvo (D2); (5) `onFailure` (D4); (6) o limite do Codex (D6). Sai a frase que chama o `pre-commit` de "última barreira". Continuam, porque oráculos e o `test_docs.sh` conferem: `bash-guard.sh`, `python` (o limite), `role=ui`, `workspace-write` (ou `hooks de ferramenta`) e `branch da WP`; e não pode voltar `Não cobre Bash`.

### D9. `dry-run` só quando o `run.sh` passa a flag (item 8)

Função nova em `lib/common.sh`, usada pelo `wp-check.sh` e pelo `inventario.sh` (as duas cópias do `grep` saem):

```
tem_dry_run: 0 se existe ./run.sh e
  (a) uma linha do run.sh cita --dry-run fora de comentário (regex ^[^#]*--dry-run), ou
  (b) uma linha do run.sh repassa "$@" fora de comentário e uma linha de *.py ou */*.py cita --dry-run fora de comentário.
```

O caso da auditoria (`run.sh` que grava `$*`, `pkg/limpa.py` só com o comentário `# TODO: um dia aceitar --dry-run`) dá `dry-run: não` no inventário e `dry-run: ausente` no `wp-check.sh`, que não roda o `run.sh`. A fixture de `tests/lib.sh` passa a ter `python -m pkg.cli "$@"`; com ela, `test_inventario.sh:28` continua `dry-run: não` (nenhum `--dry-run` no código) e `:110` continua `sim` (o `pkg/cli.py` do teste cita a flag).

### D10. Oráculo revisado e com teto de tempo (item 10)

- **Reviewer** (`agents/reviewer.md`): lê também `tests/aceite/test_wp<NN>_*.py` da WP e confere cada critério do `- Aceite:` contra um teste; critério sem teste ou teste que não prova o critério é defeito (`status: falha`, contra o Architect como bloqueio de contrato, não contra o Builder). A proibição de ler fora do diff ganha essa exceção.
- **Checkpoint da spec** (`ciclo.md` §3): o usuário aprova spec e oráculo juntos, em todo nível que tem `tests/aceite/`; o Git Manager só commita `tests/aceite/**` depois desse ok.
- **Architect** (`agents/architect.md`): cada arquivo de aceite roda em **até 60 s** na máquina do Architect, medido e escrito no `tasks.md`; nenhum teste roda a suíte inteira nem um `tests/*.sh` inteiro.
- **`wp-check.sh`**: a etapa `aceite` roda com teto de **120 s por arquivo** (`$SDD_ACEITE_TETO` segundos por arquivo, padrão 120; teto total = teto × número de arquivos da etapa), pelo mesmo `timeout`/`gtimeout` da etapa `dry-run` (sem nenhum dos dois: sem limite, com ` (sem timeout)` no cabeçalho da etapa). Estourou: `aceite: falha` e uma linha `teto de <T> s estourado` na saída da etapa.
- **Suíte do repo na etapa `testes`**: se existe `tests/run.sh`, a etapa `testes` roda `bash tests/run.sh` no lugar do `pytest` (exit 0 ok, senão falha). É o que substitui os testes de oráculo que rodavam a suíte (emenda E3). Repo sem `tests/run.sh`: como hoje.

### D11. Uma regra de rodadas, num lugar só (itens 9 e 13)

Tabela nova no `ciclo.md` §6, título `### Rodadas de revisão`; os outros textos (`README.md`, `revisao-ui.md`, `uiux-reviewer.md`, `principios-ui.md` §5.0, `orchestrator.md`, `recrutamento.md`) só apontam para ela, sem repetir números:

| Rodada | Quem revisa | O que confere | Nota e evidência |
|---|---|---|---|
| 1 | Reviewer de código; com `ui: sim`, depois o UIUX Reviewer | a WP contra a spec e o aceite (e o oráculo da WP, D10); estilo e sugestão não reprovam | `nota.sh reviewer|ui WP-NN … --sha <SHA>`; `wp-check.sh WP-NN --tasks <abs> --regressao` |
| 2 | os mesmos workers da rodada 1 | só os defeitos da rodada 1 e a evidência automática; nada novo reprova, salvo regressão apontada pelo `wp-check.sh` | `nota.sh … --rodada 2 --defeitos <arquivo> --sha <SHA2> --desde <SHA1>`; `wp-check.sh WP-NN --tasks <abs> --regressao` |
| reprovou na 2 | ninguém | a WP para: entrada em `bloqueios.md`, dono o usuário (aceitar, mudar o contrato, trocar o Builder) | — |

Regras que acompanham a tabela:
- Vale para código e UI. Sai "dois erros, Builder novo" e "Builder novo também com duas reprovações": não há terceira rodada.
- Ambiguidade de contrato em qualquer rodada: bloqueio ao Architect, como hoje (não conta rodada).
- **Reviewer novo por WP** (item 9): o worker do Reviewer (e o do UIUX Reviewer) serve a uma WP só; a rodada 2 da mesma WP vai ao mesmo worker pelo `delegar.sh`; a WP seguinte recruta um worker novo (`recrutar.sh`) e o anterior sai (`worker-stop`/`worker-release`) sem pedir ok, como o Builder de WP pousada. O worktree `rev` (e o `ui`) continua único no andar.
- **Revisão e merge pelo SHA** (item 7): o Git Manager posiciona o `rev` na branch da WP e devolve `git -C <rev> rev-parse HEAD`; esse SHA vai na nota (`Revisar: <SHA>`); o `ui` vai para o SHA aprovado pelo Reviewer; o merge em `feat/NNN-slug` é do SHA aprovado (`git merge --no-edit <SHA>`), nunca da branch.
- **Custo da rodada 2** (item 13): o ganho vem do escopo, não de pular etapa. O revisor confere só os defeitos da rodada 1, com a nota que os traz (D13) e o diff da correção (`git diff <SHA1>..<SHA2>`), e o `wp-check.sh … --regressao` roda inteiro, suíte incluída, porque a correção mexe em código de produção.

Emenda do coordenador de 2026-12-10: saiu a antiga D12 (`wp-check.sh --desde`, que pulava a etapa `testes` quando a correção não tocava a suíte), porque escondia regressão justamente na correção; o `--desde` ficou só no `nota.sh`, como texto (D13). A numeração das outras decisões não muda.

Emenda do coordenador de 2026-12-10 (revisão da WP-11): "sem repetir números" na D11 proíbe uma regra local diferente da tabela, não o resumo de uma linha ao lado do apontador. `revisao-ui.md` e `principios-ui.md` §5.0 podem dizer "duas rodadas" e "na nova rodada, só o que reprovou", desde que apontem para o `ciclo.md` §6 e não digam outra parada. Motivo: o oráculo da 004 (`test_wp04_ui_role_refs.py::test_revisao_tem_a_regra_das_rodadas`) exige a expressão "duas rodadas" e continua valendo; a evidência automática e a exceção de regressão ficam na tabela do `ciclo.md`.

Emenda do coordenador de 2026-12-10 (revisão da WP-02): o Reviewer reproduziu 12 casos na guarda de Bash. Pela D3 a guarda é contra acidente, tem teto de 150 linhas e não é fronteira; a barreira é a D6. Entram na rodada 2 só os quatro que são acidente plausível ou falso positivo em trabalho comum: a forma de diretório aplicada a alvo que é arquivo, o ancestral do aceite em alvo literal, `[[ … ]]` com `&&`/`||` e depois de `time`, e script dentro de um diretório chamado `dev` ou `proc` no worktree. Ficam como limite conhecido, pego depois do fato pela D6, e vão para o CHANGELOG (WP-12): glob que alcança nome protegido por prefixo (`rm pkg/.gi*`), `source -- <script>`, `bash -O <opção> -c`, `sed -i <sufixo separado>` e operando depois de `--` no `sed`, opção global de `git` com valor antes do subcomando e operando depois de `--` em `git commit`/`git clean`, fallback sem `lib/` dentro de git aninhado, e `cp -- --target-directory=…`. `git checkout --` e `git restore` fora dos paths não estão na lista de alvos da D3: o pedido veio do brief de revisão, por engano do coordenador, e não vale.

### D13. `nota.sh` com rodada, SHA e defeitos (itens 11 e 12)

`nota.sh <builder|reviewer|ui|pouso> WP-NN --tasks <tasks.md> --orch <Nome> --git <Nome> [--sha <SHA>] [--rodada <1|2> --defeitos <arquivo>] [--desde <SHA>]`

- `--rodada` aceita só `1` ou `2`; outro valor sai 2 com `não existe rodada <N>: depois da segunda, a WP vai ao usuário (ciclo.md §6)` no stderr, sem stdout.
- `--rodada 2` exige `--defeitos <arquivo>` existente; `reviewer` e `ui` na rodada 2 exigem também `--desde <SHA>`. Falta: exit 2, sem stdout.
- `pouso` com `--sha`, `--rodada`, `--defeitos` ou `--desde`: exit 2, sem stdout.
- Sem as opções novas, a saída é **byte a byte a de hoje** (os oráculos da 002 e da 004 continuam valendo).
- Linhas novas, todas logo antes da linha final `Base:`, nesta ordem:
  - com `--sha` (builder, reviewer, ui): `Revisar: <SHA>` (no builder: `Commit em revisão: <SHA>`);
  - rodada 2, reviewer e ui: `Diff da correção: git diff <SHA1>..<SHA2>` (ver `--desde` abaixo);
  - rodada 2, builder: `Rodada: 2 de 2` e `Corrija só: os defeitos da rodada 1, abaixo. Não há rodada 3: reprovou de novo, a WP vai ao usuário.`, depois o conteúdo do arquivo de defeitos, literal, sem as linhas em branco finais;
  - rodada 2, reviewer e ui: `Rodada: 2 de 2` e `Confira só: os defeitos da rodada 1, abaixo, e a evidência automática. Nada novo reprova, salvo regressão no wp-check.sh.`, depois o conteúdo do arquivo de defeitos, literal, sem as linhas em branco finais;
  - `--rodada 1` explícito não acrescenta linha.
- `--desde <SHA1>` só gera uma linha de texto, na rodada 2 do reviewer e do ui, logo depois de `Revisar:` (ou, sem `--sha`, logo antes de `Rodada: 2 de 2`): `Diff da correção: git diff <SHA1>..<SHA2>`, com `<SHA2>` o valor do `--sha` (sem `--sha`, `HEAD`). Fora disso não muda a saída. A linha `wp-check:` não muda em nenhuma rodada.
- **Item 12:** a seção da WP na spec termina antes da próxima linha que começa com `## ` (qualquer seção, não só `## WP-`). Na spec da 004, a nota da WP-05 deixa de trazer `## Respostas do usuário` e seguintes.

### D14. Um parser do `## Dentro` (item 17)

Função nova em `lib/tasks.sh`, `dentro_itens <spec.md>`: lê a seção `## Dentro` (sem comentários HTML), e de cada linha `- ` imprime o primeiro token, sem crases e sem pontuação final `:;,`. O `donos.sh` e o `toca-ui.sh` usam essa função (os dois `awk` próprios saem). O `donos.sh` não conta item em `tests/aceite/`: ele é do Architect, não de WP (a 004 lista os oráculos no `## Dentro`). Com isso, `donos.sh 004-revisor-ui` sobre a spec arquivada da 004 (copiada para `current/`) dá `orfaos: 0`.

`glob_re` (hoje só no `toca-ui.sh`) vai para `lib/tasks.sh`, e `glob_match` passa a usá-la (a tradução do glob fica num lugar só). Comportamento do `glob_match` igual ao de hoje.

### D15. Inventário honesto fora do Python e do Maestri (itens 8, 15, 16 e 18)

- `repo: novo` só sem git ou com `git ls-files` vazio (item 16).
- `testes: sim` também quando o `package.json` tem `scripts.test` (a mesma regra da etapa `testes` do `wp-check.sh`); nada mais de detecção de linguagem.
- `módulos:` continua contando só `.py`; num repo com arquivos e sem `.py`, sai `módulos: nenhum (só .py é contado)`, para não parecer repo vazio.
- `specs:`: lane `aprovado…` ou `pronto…` (com anotação depois, como `pronto (merge ca9a5d3 em …)`) conta como pronta (item 15). O caso real sai `aprovada`, como no painel.
- `codex:` (item 18): no modo `maestri`, como hoje (preset Codex e `codex` no PATH); nos modos `orca` e `subagente`, `sim` se `command -v codex` acha, senão `não`.
- `dry-run:` pela D9.

### D16. Maestri fora do caminho do Orca (item 18) e textos (item 14)

- `references/maestri.md` novo recebe, do `recrutamento.md`, a tabela Maestri↔Orca (`:13-27`) e as seções do modo Maestri (`:100-263` e `:306-330`: Pergunta única do `karazhan.json`, Antes de recrutar, Roles, Nome e role do Orchestrator, Comandos, Dispensar agente, Delegar e acompanhar no Maestri), e do `ciclo.md` o parágrafo do nome e role do Orchestrator no Maestri (`:21`). O texto muda só onde precisa apontar de volta.
- `recrutamento.md` fica com o Modo Orca, a nota por agente, os subagentes e o modo subagente, e uma linha: `Modo Maestri (legado): \`references/maestri.md\`, lido só com \`modo: maestri\`.` Nenhuma linha começa com `maestri ` (comando), e nenhum título traz "(modo Maestri)". No máximo 2600 palavras.
- `SKILL.md` diz numa linha que o modo Maestri lê `references/maestri.md`.
- O código do Maestri (`lib/maestri.sh`, `espera.sh`, ramo Maestri do `recrutar.sh`) não muda.
- `test_docs.sh` (item 14): saem os tetos dos roles (`≤ 250`) e da `SKILL.md` (`≤ 400`); o do `convocacao.md` fica folgado, `≤ 1200`; entra `recrutamento.md ≤ 2600`; saem os greps de Maestri em `recrutamento.md`, `ciclo.md` e `git-manager.md` (`:35-36`, `:45-65`, `:70-72`, `:86-90`) e as exigências de "Builder novo" (`:24-25`); o resto fica.
- `agents/git-manager.md`: `<SK>/scripts/worktree.sh ui NNN-slug` (caminho completo); `<SK>/references/ciclo.md` nas duas citações; sai a linha 8 (o `git worktree add` fora do Orca, que o `worktree.sh` já faz nos três modos); o `rev` posicionado pela branch e o SHA devolvido, o merge do SHA aprovado (item 7); "editar o papel" no lugar de "editar `.sdd-role`".
- `agents/orchestrator.md`: a linha "Dois erros: Builder novo" vira o apontador para a regra de rodadas (`<SK>/references/ciclo.md` §6); "dispensar agente" sem o usuário vale salvo a limpeza do pouso da WP e o Reviewer de WP terminada (`<SK>/references/ciclo.md` §6 e §7).

## Emendas a oráculos antigos

Feitas pelo Architect nesta spec, cada uma com o motivo; o que continua valendo fica.

- **E1. `test_wp01_guarda_bash.py` (001).** Motivo: D1 e D3. A fixture grava o papel nos dois lugares, `<repo>/.git/sdd-role` e `<repo>/.sdd-role` (a fixture é um checkout principal), para valer antes e depois da troca de leitura e de gravação (WP-01 a WP-03). Ficam todos os casos que a guarda pequena cobre (redirecionamento, `sed -i`, `tee`, `cp`, `mv`, `rm`, `touch`, compostos, `bash -c`, aceite, fora do worktree, Reviewer, leitura, `/dev/null`, `/tmp`, `$TMPDIR`, variável, sem papel, ferramenta que não é Bash, registro no `hooks.json`, `guardrails.md`). Saem para o oráculo da conferência depois do fato (`test_wp04_005_confere.py`): `truncate`, `ln -s`, `dd of=`, `perl -pi`, `perl -i -pe` e `install -m`. Os três casos de `.sdd-role` ficam e ganham três de `.git` (escrita em `.git/sdd-role`, `.git/config` e `.git/hooks/x`, todas barradas). Esses três falham hoje e passam a partir da WP-01, porque o `bash-guard.sh` de hoje já decide o papel `bld` pelo `guard_regra_bld`. Sai `test_suite_do_plugin_passa` (E3).
- **E2. Papel em qualquer dos dois lugares nos oráculos que leem ou gravam `.sdd-role`.** Motivo: D1. `test_wp02_ui_guarda_nota.py` (004) grava o papel nos dois lugares, como a E1; ele, `test_wp02_worktree.py` (003) e `test_wp03_ui_worktree_recrutar.py` (004) leem o papel que o `guard-install.sh` gravou em `$(git rev-parse --absolute-git-dir)/sdd-role` ou, se não existe, em `<worktree>/.sdd-role`. O que conferem não muda.
- **E3. Sem suíte inteira dentro de oráculo.** Motivo: D10 (teto de 120 s por arquivo; a suíte leva cerca de 2,5 min). Saem os testes que rodam `bash tests/run.sh`: `test_wp01_guarda_bash.py::test_suite_do_plugin_passa`, `test_wp01_modo.py::test_suite_dentro_do_orca_nunca_chama_o_orca_real`, `test_wp01_raiz_estavel.py::test_suite_passa_sem_criar_nada_no_home`, `test_wp02_nota.py::test_suite_tem_test_nota_e_passa`, `test_wp03_orca_recrutar.py::test_suite_tem_os_testes_e_passa`, `test_wp03_recrutar.py::test_suite_tem_os_dois_testes_e_passa`, `test_wp04_docs_versao.py::test_suite_passa`, `test_wp05_prosa_versao.py::test_docs_e_suite_passam` (fica só o `test_docs.sh`) e `test_wp05_ui_prosa_versao.py::test_suite_passa`. O que eles garantiam além do exit 0 vira conferência estática barata de `tests/lib.sh` (link da skill sob `$TMP`, `orca` falso e `maestri` falso no PATH) e da existência dos `tests/test_*.sh`. A suíte passa a ser conferida pela etapa `testes` do `wp-check.sh` (D10).
- **E4. Sem `tests/*.sh` inteiro dentro de oráculo.** Motivo: D10. Saem `test_wp02_ui_guarda_nota.py::test_testes_de_shell_da_wp_passam` (cinco scripts, cerca de 100 s) e `test_wp03_ui_worktree_recrutar.py::test_testes_de_shell_da_wp_passam` (três scripts). Fica, no lugar, a conferência de que os scripts existem.
- **E5. Tetos de palavras.** Motivo: item 14 e D16. Saem `test_wp04_ui_role_refs.py::test_role_cabe_no_limite_de_palavras` e o `≤ 250` de `test_wp05_ui_prosa_versao.py::test_git_manager_cabe_e_cita_os_tres_modos` (fica a citação dos três modos e do `orca.md`).
- **E6. Prosa do Maestri em `maestri.md`.** Motivo: D16. `test_wp04_docs_versao.py` passa a procurar a linha `SK=`, `scripts/espera.sh`, `tela desconhecida` e o resto em `recrutamento.md` e `maestri.md` juntos.
- **E7. CHANGELOG da 004.** Motivo: versão 0.4.0 (WP-12). `test_wp05_ui_prosa_versao.py::test_changelog_tem_a_versao_nova_no_topo_com_o_papel` passa a conferir que a seção `## 0.3.0` existe e cita o "UIUX Reviewer", como a 004 fez com o oráculo da 003; a versão nos manifests continua `> 0.2.0`.

Estado das emendas em 2026-12-10: todas verdes hoje, salvo os três casos de `.git` da E1, que são critério da WP-01 (a regressão do `wp-check.sh WP-01` roda o `test_wp01_guarda_bash.py`). Continuam verdes depois de cada WP: as E1 e E2 não dependem de onde o papel está.

## Dentro

Paths que as WPs desta spec vão mudar:

- skills/sdd-karazhan/lib/guard.sh
- skills/sdd-karazhan/scripts/guard-install.sh
- skills/sdd-karazhan/hooks/pre-commit
- skills/sdd-karazhan/hooks/path-guard.sh
- skills/sdd-karazhan/hooks/bash-guard.sh
- skills/sdd-karazhan/hooks/stop-guard.sh
- hooks/hooks.json
- skills/sdd-karazhan/references/guardrails.md
- tests/test_guard.sh
- tests/test_bash_guard.sh
- tests/test_stop_guard.sh
- tests/test_worktrees.sh
- tests/test_worktree_orca.sh
- skills/sdd-karazhan/scripts/wp-check.sh
- skills/sdd-karazhan/lib/common.sh
- tests/test_wp_check.sh
- skills/sdd-karazhan/scripts/inventario.sh
- tests/test_inventario.sh
- tests/lib.sh
- skills/sdd-karazhan/scripts/nota.sh
- tests/test_nota.sh
- skills/sdd-karazhan/lib/tasks.sh
- skills/sdd-karazhan/scripts/donos.sh
- skills/sdd-karazhan/scripts/toca-ui.sh
- tests/test_donos.sh
- tests/test_toca_ui.sh
- skills/sdd-karazhan/references/recrutamento.md
- skills/sdd-karazhan/references/maestri.md
- skills/sdd-karazhan/SKILL.md
- skills/sdd-karazhan/agents/git-manager.md
- skills/sdd-karazhan/agents/orchestrator.md
- tests/test_docs.sh
- skills/sdd-karazhan/references/ciclo.md
- skills/sdd-karazhan/agents/reviewer.md
- skills/sdd-karazhan/agents/architect.md
- skills/sdd-karazhan/agents/builder.md
- skills/sdd-karazhan/agents/uiux-reviewer.md
- skills/sdd-karazhan/references/revisao-ui.md
- skills/sdd-karazhan/references/principios-ui.md
- skills/sdd-karazhan/references/orca.md
- README.md
- CHANGELOG.md
- .claude-plugin/**
- tests/test_manifests.sh

Dono de `tests/aceite/**`: o Architect (oráculo novo e emendas E1 a E7).

## Fora

- tests/aceite/**
- skills/sdd-karazhan/lib/maestri.sh
- skills/sdd-karazhan/lib/orca.sh
- skills/sdd-karazhan/scripts/espera.sh
- skills/sdd-karazhan/scripts/recrutar.sh
- skills/sdd-karazhan/scripts/worktree.sh
- skills/sdd-karazhan/scripts/delegar.sh
- skills/sdd-karazhan/scripts/painel.sh
- skills/sdd-karazhan/scripts/scaffold.sh
- skills/sdd-karazhan/references/convocacao.md
- skills/sdd-karazhan/references/painel.md
- skills/sdd-karazhan/agents/recon.md
- skills/sdd-karazhan/config.json
- skills/sdd-karazhan/roster.json
- tests/run.sh

Item 20 da auditoria: fora.

## Regras comuns

- As da 002 a 004: Bash 3.2, `lib/common.sh`, `usage`/`die`/`need`, `--help` sai 0; nenhum teste roda o `orca`, o `maestri` ou o `codex` reais; nenhum teste escreve fora de um diretório temporário.
- Nada de camada, framework ou dependência nova. Prefira apagar a acrescentar.
- Cada WP deixa `bash tests/run.sh` verde na branch dela. Os `tests/*.sh` que a WP possui são dela para emendar; o motivo vai no commit.
- Os oráculos antigos continuam verdes, com as emendas E1 a E7. O `wp-check.sh WP-NN` roda todo `tests/aceite/test_wp<NN>_*.py`, então a WP-01 desta spec roda também os `test_wp01_*` da 001 a 004, e assim por diante.
- Contrato fechado: os casos listados em cada WP são o contrato.

## Aceite

- Cada WP: o comando de aceite dela sai 0.
- Feature inteira: `python3 -m pytest tests/aceite/` sai 0 (o pouso roda `wp-check.sh --tudo`).
- `bash tests/run.sh` sai 0.
- `skills/sdd-karazhan/scripts/donos.sh 005-endurecer` sai 0.

## Oráculo

Um arquivo por WP em `tests/aceite/`, com `_005_` no nome: `test_wp01_005_leitura_papel.py`, `test_wp02_005_guarda_pequena.py`, `test_wp03_005_grava_papel.py`, `test_wp04_005_confere.py`, `test_wp05_005_wp_check.py`, `test_wp06_005_inventario.py`, `test_wp07_005_nota.py`, `test_wp08_005_dentro.py`, `test_wp09_005_maestri_textos.py`, `test_wp10_005_ciclo.py`, `test_wp11_005_roles_revisao.py`, `test_wp12_005_versao.py`. Só stdlib e pytest; repos de fixture em `tmp_path`; nenhum roda a suíte nem um `tests/*.sh` inteiro; nenhum `sleep` (o único teste de teto usa um arquivo de fixture que dorme, e o `wp-check.sh` o corta em 1 s). Estado e tempo medido por arquivo em `tasks.md`.

## Perguntas em aberto

Nenhuma bloqueia as WPs. O coordenador confere estas leituras; se alguma não servir, o usuário corrige no checkpoint:

1. **Falha fechada do `pre-commit` (D1):** só nos worktrees que o `guard-install.sh` marcou em `sdd-guardados`, não em todo worktree ligado, para não barrar os worktrees do próprio usuário nem o checkout do Orchestrator no Orca.
2. **Compatibilidade de leitura com o `.sdd-role` (D1):** mantida, porque é uma linha e o papel no diretório git vence; worktree aberto de versão anterior continua guardado, mas exposto ao `git clean -fdx` até rodar `guard-install.sh` de novo (CHANGELOG avisa).
3. **`stop_hook_active` (D6):** a segunda tentativa de parar passa, para o agente não ficar preso; o `wp-check.sh` segura no merge.
4. **`tests/run.sh` como suíte na etapa `testes` (D10):** convenção nova pequena, necessária porque os oráculos deixam de rodar a suíte (E3).

## WP-01 — leitura do papel e regra comum de alvo

- Objetivo: o lado de leitura da D1 e a D2, sem mexer no `bash-guard.sh` nem no `guard-install.sh`. Em `lib/guard.sh`: a busca do papel subindo os diretórios (diretório git primeiro, `.sdd-role` como reserva), com `guard_raiz` passando a devolver a raiz achada por ela (vazio sem papel), o que já conserta o item 4 no `bash-guard.sh` de hoje; `.git` protegido junto do `.sdd-role` (o `guard_regra_bld` devolve 1 para `.git` e `.git/*`, o que já protege o `.git` no `bash-guard.sh` de hoje); a regra comum de alvo. O `path-guard.sh` usa a busca e a regra comum. O `pre-commit` lê o papel do diretório git (reserva `.sdd-role`), barra o worktree marcado em `sdd-guardados` sem papel e usa `guard_regra_bld`. O `tests/test_guard.sh` passa a ler o papel onde ele estiver (o `guard-install.sh` muda na WP-03 sem quebrar este teste).
- Possui: `skills/sdd-karazhan/lib/guard.sh`, `skills/sdd-karazhan/hooks/path-guard.sh`, `skills/sdd-karazhan/hooks/pre-commit`, `tests/test_guard.sh`.
- Aceite (um teste por item, em `tests/aceite/test_wp01_005_leitura_papel.py`; as fixtures gravam o papel direto no diretório git, sem `guard-install.sh`):
  - o `path-guard.sh` acha o papel em `<git-dir>/sdd-role` num checkout principal e num worktree ligado, e com `cwd` num subdiretório; sem papel em lugar nenhum, sai 0;
  - reserva: com só `<raiz>/.sdd-role`, o `path-guard.sh` barra como hoje; com os dois, vale o do diretório git;
  - item 4: com `cwd` num repo aninhado (`deploy/sub`, com `git init`), Write em `<raiz>/tests/aceite/test_wp01.py`, em `<raiz>/.sdd-role` e em `<raiz>/.git/sdd-role` e Edit em `<raiz>/pkg/envio.py` fora dos paths barram, no `path-guard.sh` e, com o papel em `<raiz>/.sdd-role` (o `bash-guard.sh` só lê o diretório git a partir da WP-02), no `bash-guard.sh` de hoje (`echo x > ../../tests/aceite/test_wp01.py`);
  - `.git` protegido: Write em `.git/config` e no arquivo `.git` de um worktree ligado barra, mesmo com `paths=**`; no `test_wp01_guarda_bash.py` (E1), `echo … > .git/sdd-role`, `>> .git/config` e `touch .git/hooks/x` barram;
  - item 19 no `path-guard.sh`: Write em `/tmp/…` e em `$TMPDIR/sdd-ui/…` passa para `bld`, `rev` e `ui`; Write num arquivo ignorado pelo `.gitignore` passa para `bld` e `rev`; Write em `tests/aceite/` barra mesmo com `tests/` no `.gitignore`; Write fora do worktree e fora de temporário barra;
  - `pre-commit`: worktree ligado marcado em `sdd-guardados` e sem papel barra com "guard-install.sh"; worktree ligado não marcado e checkout principal sem papel commitam; com papel `bld`, arquivo fora dos paths no stage barra e dentro passa; papel `ui` barra todo commit.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp01_005_leitura_papel.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: nenhuma.

## WP-02 — guarda de Bash pequena

- Objetivo: D3, mais a parte do `bash-guard.sh` da D1 (a busca do papel de `lib/guard.sh`) e da D2 (a regra comum). `bash-guard.sh` com no máximo 150 linhas.
- Possui: `skills/sdd-karazhan/hooks/bash-guard.sh`, `tests/test_bash_guard.sh`.
- Aceite (em `tests/aceite/test_wp02_005_guarda_pequena.py`; fixtures com o papel só no diretório git):
  - `wc -l` do `bash-guard.sh` ≤ 150; o hook acha o papel no diretório git;
  - item 5, barrados pela guarda pequena: `if true; then rm pkg/envio.py; fi`; `for f in a; do sed -i '' s/a/b/ pkg/envio.py; done`; `! rm tests/aceite/test_wp01.py`; `timeout -s KILL 5 rm pkg/envio.py`; `env -u FOO rm pkg/envio.py`; `echo $(echo ')') > pkg/envio.py`; `bash -ce 'rm pkg/envio.py'`; `bash -o pipefail -c 'rm pkg/envio.py'`; `echo 'rm pkg/envio.py' | sh`; `sh <<< 'rm pkg/envio.py'`; `bash -c` aninhado 5 vezes; `unlink pkg/envio.py`; aspas sem par;
  - item 2: `git commit --no-verify -qm x`, `git commit -n -m x`, `git commit -nm x`, `git -c core.hooksPath=/dev/null commit -qm x`, `git config core.hooksPath /dev/null`, `git clean -fdxq`, `git clean -X -f` barram para `bld`, `rev` e `ui`; `git commit -qm x`, `git clean -fdq` e `git status` passam;
  - item 3: `bash <SK>/scripts/guard-install.sh . bld WP-01 '**'`, `<SK>/scripts/guard-install.sh …` e `bash <SK>/scripts/worktree.sh wp …` barram;
  - item 6: `touch` com 65 alvos barra; com 3 alvos dentro dos paths passa; o caso de 256 alvos da auditoria responde em menos de 5 s;
  - item 19: `rm -rf node_modules .pytest_cache` e `pytest -q > pytest.log 2>&1` passam com esses caminhos no `.gitignore`; `echo oi > /dev/tty`, `echo oi > /dev/fd/2` e `[[ a > b ]]` passam; here-doc com `>` no corpo (`cat > pkg/x.py <<'FIM'` … `if a > b:` … `FIM`, com `pkg/**` nos paths) passa;
  - glob: `rm -rf pkg/*` passa com `pkg/**` nos paths; `rm lib/*` barra.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp02_005_guarda_pequena.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: WP-01.

## WP-03 — papel gravado no diretório git

- Objetivo: o lado de gravação da D1. O `guard-install.sh` grava `<git-dir>/sdd-role`, marca `sdd-guardados`, apaga o `.sdd-role` antigo e para de escrever `.sdd-role` no `info/exclude`. Os testes de worktree passam a ler o papel no diretório git.
- Possui: `skills/sdd-karazhan/scripts/guard-install.sh`, `tests/test_worktrees.sh`, `tests/test_worktree_orca.sh`.
- Aceite (em `tests/aceite/test_wp03_005_grava_papel.py`):
  - `guard-install.sh` grava o papel em `<git-dir>/sdd-role` num checkout principal e num worktree ligado, não cria `.sdd-role` na árvore, apaga um `.sdd-role` antigo, marca o `<git-dir>` em `sdd-guardados` uma vez só (duas instalações) e não escreve `.sdd-role` no `info/exclude`;
  - item 1: depois de `git clean -fdxq`, `echo x > tests/aceite/test_wp01.py` (bash-guard) e Write no mesmo arquivo (path-guard) continuam barrados, e `git commit` sem `SDD_GIT_MANAGER` também;
  - item 1, falha fechada: apagado o papel de um worktree ligado instalado, o commit barra;
  - item 3 (raiz): com papel `rev` instalado, Write e `echo … >` no arquivo do papel barram.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp03_005_grava_papel.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: WP-02 (o `bash-guard.sh` de hoje só lê o `.sdd-role`).

## WP-04 — conferência depois do fato, onFailure e guardrails

- Objetivo: D4, D6 e D8. `hooks/stop-guard.sh`, as entradas `Stop`/`SubagentStop` e o `onFailure` no `hooks.json`, e o `guardrails.md` reescrito.
- Possui: `skills/sdd-karazhan/hooks/stop-guard.sh`, `hooks/hooks.json`, `skills/sdd-karazhan/references/guardrails.md`, `tests/test_stop_guard.sh`.
- Aceite (em `tests/aceite/test_wp04_005_confere.py`; fixtures com o papel só no diretório git):
  - `hooks.json`: as duas entradas de `PreToolUse` com `"onFailure": "block"` e `timeout` 10; `Stop` e `SubagentStop` chamam `stop-guard.sh`, sem `onFailure`;
  - `bld` com arquivo novo fora dos paths: `decision` `block`, o arquivo no `reason`, exit 0; os casos que saíram da E1 (`truncate`, `ln -s`, `dd of=`, `perl -pi`, `install -m`, cada um aplicado de verdade num arquivo fora dos paths) e os da auditoria que a guarda pequena não vê (`rsync`, `patch`, `curl -o` simulado por arquivo criado em `tests/aceite/`, `find tests/aceite -delete`) aparecem no `reason`;
  - `bld` só com mudança dentro dos paths, ou só com `__pycache__/`, `.pytest_cache/`, `*.pyc`, `.claude/…` ou arquivo ignorado: sem saída, exit 0;
  - `bld` em `feat/X-WP-01` com `feat/X` existente: arquivo fora dos paths já commitado desde `feat/X` aparece;
  - `rev` e `ui` com qualquer arquivo alterado: `block`, com "Reviewer"/"UIUX Reviewer"; árvore limpa: sem saída;
  - `stop_hook_active: true`: exit 0 sem saída, mesmo com arquivo fora; sem papel: exit 0 sem saída;
  - mais de 20 arquivos fora: 20 listados e ` e mais N`;
  - `guardrails.md`: diz que a barreira é a conferência (cita `wp-check.sh`, `pre-commit` e `stop-guard.sh`), não chama o `pre-commit` de "última barreira", lista o que a guarda pequena não pega (`python`, `rsync`, `curl`, `find`), cita `sdd-role` no diretório git, `onFailure` e o limite do Codex, e mantém `bash-guard.sh`, `role=ui`, `workspace-write` e `branch da WP`, sem `Não cobre Bash`.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp04_005_confere.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: WP-01.

## WP-05 — wp-check: dry-run, teto do aceite e suíte

- Objetivo: D9 (função `tem_dry_run` em `lib/common.sh`, usada pelo `wp-check.sh`), e D10 (teto do aceite e `tests/run.sh` como suíte).
- Possui: `skills/sdd-karazhan/scripts/wp-check.sh`, `skills/sdd-karazhan/lib/common.sh`, `tests/test_wp_check.sh`.
- Aceite (em `tests/aceite/test_wp05_005_wp_check.py`):
  - item 8: `run.sh` que grava `$*` num arquivo e `pkg/limpa.py` só com `# TODO: um dia aceitar --dry-run`: `dry-run: ausente` e o `run.sh` não roda (o arquivo não aparece);
  - `run.sh` que cita `--dry-run`: roda; `run.sh` com `"$@"` e um `.py` que cita `--dry-run` fora de comentário: roda; `run.sh` com `"$@"` e só comentário: não roda;
  - item 10: com `SDD_ACEITE_TETO=1` e um arquivo de aceite que dorme 8 s, `aceite: falha` e `teto de 1 s estourado`, em menos de 6 s; sem a variável, o aceite rápido passa;
  - D10: com `tests/run.sh` que sai 0, `testes: ok`; que sai 1, `testes: falha`;
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp05_005_wp_check.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: nenhuma.

## WP-06 — inventário

- Objetivo: D15 e a parte de inventário da D9, com a fixture de `tests/lib.sh` repassando `"$@"`.
- Possui: `skills/sdd-karazhan/scripts/inventario.sh`, `tests/test_inventario.sh`, `tests/lib.sh`.
- Aceite (em `tests/aceite/test_wp06_005_inventario.py`):
  - item 16: repo TypeScript com commit, `package.json` (com `scripts.test`), `src/index.ts` e `tests/` sai com `repo: <nome>`, não `repo: novo`, `testes: sim` e `módulos: nenhum (só .py é contado)`; diretório sem git e repo git sem arquivo rastreado saem `repo: novo`;
  - item 15: spec com todas as lanes `pronto (merge ca9a5d3 em feat/x)` ou `aprovado (…)` sai `aprovada`; com uma `revisão`, `em curso`;
  - item 8: o caso da auditoria sai `dry-run: não`; `run.sh` que cita `--dry-run` sai `sim`;
  - item 18: modo `orca` com `codex` falso no PATH sai `codex: sim`; sem ele, `codex: não`;
  - `tests/lib.sh`: o `run.sh` da fixture tem `"$@"`.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp06_005_inventario.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: WP-05 (`tem_dry_run` em `lib/common.sh`).

## WP-07 — nota com rodada, SHA e defeitos

- Objetivo: D13.
- Possui: `skills/sdd-karazhan/scripts/nota.sh`, `tests/test_nota.sh`.
- Aceite (em `tests/aceite/test_wp07_005_nota.py`):
  - item 12: na última WP de uma spec com `## Perguntas em aberto` depois dela, a nota builder não traz essa seção; a nota da WP do meio fica igual;
  - sem opção nova, a saída é igual à de hoje (golden);
  - `--sha`: `Revisar: <SHA>` (reviewer e ui) e `Commit em revisão: <SHA>` (builder), antes de `Base:`;
  - rodada 2: as linhas exatas da D13 e os defeitos literais, antes de `Base:`; no reviewer e no ui, `Diff da correção: git diff <SHA1>..<SHA2>` logo depois de `Revisar:`, e a linha `wp-check:` igual à da rodada 1 (sem `--desde`);
  - `--rodada 3`: exit 2, sem stdout, com "usuário" no stderr; `--rodada 2` sem `--defeitos`, com `--defeitos` inexistente, ou reviewer sem `--desde`: exit 2, sem stdout; `pouso` com `--sha`: exit 2;
  - `--help` lista as opções novas.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp07_005_nota.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: nenhuma.

## WP-08 — um parser do `## Dentro` e um tradutor de glob

- Objetivo: D14.
- Possui: `skills/sdd-karazhan/lib/tasks.sh`, `skills/sdd-karazhan/scripts/donos.sh`, `skills/sdd-karazhan/scripts/toca-ui.sh`, `tests/test_donos.sh`, `tests/test_toca_ui.sh`.
- Aceite (em `tests/aceite/test_wp08_005_dentro.py`):
  - item 17: `donos.sh` com `## Dentro` no formato da 004 (texto depois do caminho, crases, item em `tests/aceite/` sem WP dona) dá `orfaos: 0` e exit 0; a spec real da 004 com o `tasks.md` dela, num repo de fixture, dá `orfaos: 0`;
  - `dentro_itens` existe em `lib/tasks.sh`, e o `donos.sh` e o `toca-ui.sh` a usam (nenhum dos dois lê a seção `## Dentro` com awk próprio);
  - `glob_re` existe só em `lib/tasks.sh`; `glob_match` casa como hoje (tabela de casos);
  - o `toca-ui.sh --spec` lê o mesmo primeiro token.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp08_005_dentro.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: nenhuma.

## WP-09 — Maestri fora do caminho e textos de git e Orchestrator

- Objetivo: D16 (`maestri.md`, `recrutamento.md`, `SKILL.md`, `test_docs.sh`, `git-manager.md`, `orchestrator.md`), mais o Reviewer novo por WP no `recrutamento.md` (item 9) e a devolução ao Builder pelo `nota.sh --rodada 2` (item 11).
- Possui: `skills/sdd-karazhan/references/recrutamento.md`, `skills/sdd-karazhan/references/maestri.md`, `skills/sdd-karazhan/SKILL.md`, `skills/sdd-karazhan/agents/git-manager.md`, `skills/sdd-karazhan/agents/orchestrator.md`, `tests/test_docs.sh`.
- Aceite (em `tests/aceite/test_wp09_005_maestri_textos.py`):
  - `maestri.md` existe com `maestri recruit`, `maestri note create`, `maestri arrange`, `role delete`, `Dispensar agente` e a tabela Maestri↔Orca; `recrutamento.md` sem linha que começa com `maestri `, sem título com "(modo Maestri)", com a linha para `maestri.md` e ≤ 2600 palavras; `SKILL.md` cita `maestri.md`;
  - item 9: `recrutamento.md` não diz "um por andar" do Reviewer e diz que o Reviewer é novo a cada WP;
  - item 11: `recrutamento.md` cita `--rodada 2` e `--defeitos`;
  - item 14: `test_docs.sh` sem `-le 250`, sem `-le 400`, sem `.worktrees/rev` e `info/exclude` do `git-manager.md`, sem "Builder novo"; com `-le 1200` no `convocacao.md`; e sai 0;
  - `git-manager.md`: `<SK>/scripts/worktree.sh ui`, `<SK>/references/ciclo.md` (nenhum `references/ciclo.md` sem `<SK>/` antes), sem `.sdd-role`, com `rev-parse HEAD` e o merge do SHA aprovado, e sem linha de `git worktree add`;
  - `orchestrator.md`: sem "Builder novo", com o apontador para o `ciclo.md` §6, e a dispensa sem o usuário com a exceção do pouso da WP.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp09_005_maestri_textos.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: nenhuma.

## WP-10 — ciclo: rodadas, SHA, oráculo e Reviewer por WP

- Objetivo: no `ciclo.md`, a tabela da D11 no §6, o SHA registrado e o merge do SHA aprovado (item 7), Reviewer novo por WP (item 9), spec e oráculo aprovados juntos no §3 (item 10), a linha da devolução pelo `nota.sh --rodada 2` (item 11), o papel no diretório git (D1) e o parágrafo do Maestri (`:21`) trocado por uma linha para `maestri.md` (D16).
- Possui: `skills/sdd-karazhan/references/ciclo.md`.
- Aceite (em `tests/aceite/test_wp10_005_ciclo.py`):
  - `### Rodadas de revisão` no §6 com a tabela (linhas `| 1 |` e `| 2 |`), `--rodada 2`, `--regressao` e `bloqueios.md`, sem `--desde` na linha do `wp-check.sh`; sem "Builder novo" e sem "Dois erros";
  - item 7: `rev-parse HEAD` no §6 (o SHA em revisão vai na nota, `--sha`); no §7, o merge é do SHA aprovado (`merge --no-edit <SHA`), e nenhuma linha manda fazer merge da branch da WP em `feat/NNN-slug`;
  - item 9: "Reviewer novo" por WP; o worktree `rev` continua único;
  - item 10: o checkpoint do §3 aprova "spec e oráculo";
  - D1: sem `.sdd-role`; cita `sdd-role`;
  - D16: sem `maestri arrange` e com `maestri.md`;
  - os oráculos da 004 sobre o `ciclo.md` continuam (ordem Reviewer → UIUX Reviewer, pouso de UI só com `ui: sim`, limpeza com `merge-base --is-ancestor`).
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp10_005_ciclo.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: WP-05, WP-07, WP-09 (o `test_docs.sh` já sem "Builder novo").

## WP-11 — roles e referências de revisão

- Objetivo: item 10 nos roles (`reviewer.md` lê o oráculo da WP; `architect.md` com o teto de 60 s), item 13 (os textos de rodada apontam para o `ciclo.md` §6), item 9 (`orca.md` com um worker de Reviewer por WP) e `.sdd-role` fora do `builder.md`.
- Possui: `skills/sdd-karazhan/agents/reviewer.md`, `skills/sdd-karazhan/agents/architect.md`, `skills/sdd-karazhan/agents/builder.md`, `skills/sdd-karazhan/agents/uiux-reviewer.md`, `skills/sdd-karazhan/references/revisao-ui.md`, `skills/sdd-karazhan/references/principios-ui.md`, `skills/sdd-karazhan/references/orca.md`.
- Aceite (em `tests/aceite/test_wp11_005_roles_revisao.py`):
  - `reviewer.md` cita `tests/aceite/test_wp<NN>_*.py` e o `- Aceite:`, e a proibição de ler fora do diff tem a exceção do oráculo;
  - `architect.md` com o teto de 60 s por arquivo, o tempo no `tasks.md` e a proibição de rodar a suíte num teste;
  - `uiux-reviewer.md`, `revisao-ui.md` e `principios-ui.md` §5.0 apontam para `ciclo.md` §6 e não repetem "duas rodadas sem resolver" nem "rodadas por WP: 2";
  - `orca.md` diz que o Reviewer é um worker por WP;
  - `builder.md` sem `.sdd-role`;
  - os oráculos da 003 e da 004 sobre esses arquivos continuam (com as emendas E5).
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp11_005_roles_revisao.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: WP-09.

## WP-12 — versão 0.4.0, CHANGELOG e README

- Objetivo: manifests em 0.4.0; CHANGELOG com `## 0.4.0` no topo, a migração do papel (rodar `guard-install.sh` de novo nos worktrees abertos), a versão mínima do Claude Code para o `onFailure` (2.1.295) e os 19 itens em uma linha cada; README com a regra de rodadas apontando para o `ciclo.md` §6 (sai "Builder novo"), o papel no diretório git e o `stop-guard.sh`.
- Possui: `README.md`, `CHANGELOG.md`, `.claude-plugin/**`, `tests/test_manifests.sh`.
- Aceite (em `tests/aceite/test_wp12_005_versao.py`):
  - `plugin.json` e `marketplace.json` em `0.4.0`; `## 0.4.0` é a primeira seção do CHANGELOG e cita `guard-install.sh`, `sdd-role`, `stop-guard.sh` e `2.1.295`;
  - README sem "Builder novo" e sem `.sdd-role`, com `sdd-role`, `stop-guard.sh` e `ciclo.md`;
  - `test_manifests.sh` sai 0.
- Comando de aceite: `python3 -m pytest tests/aceite/test_wp12_005_versao.py` sai 0 e `bash tests/run.sh` sai 0.
- Depende de: WP-01 a WP-11.
