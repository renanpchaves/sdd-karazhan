# Guardrails

As regras de git e de path são garantidas pelo ambiente, não pela memória do agente. São **lombadas, não fronteira de segurança**: um Builder com Bash consegue contorná-las. O `pre-commit` é a última barreira antes do histórico, e o Reviewer, com `wp-check.sh`, é a última antes do merge.

## `.sdd-role`

Gravado por `scripts/guard-install.sh <worktree> <bld|rev|ui> <WP-NN> <paths-csv>` na raiz do worktree, e escondido do git via `info/exclude`, junto com `.worktrees/` onde ficam os worktrees (caminho real: `git rev-parse --git-path info/exclude`, porque num worktree ligado `.git` é arquivo):

```
role=bld
wp=WP-01
paths=pkg/coleta.py, tests/test_coleta.py
root=<raiz da skill>
aceite=tests/aceite/**
```

- Compatibilidade: `.sdd-role` antigo, com `role=eng`, vale como `bld` (hooks tratam como Builder todo role que não seja `rev` nem `ui`).
- Quem roda: o Git Manager, um worktree por WP (`bld`), um único worktree desanexado do Reviewer por andar (`rev`; ali WP e paths não restringem nada, o `pre-commit` bloqueia todo commit) e, quando a mudança toca UI, um do UIUX Reviewer (`ui`), com a mesma regra do `rev`.
- `guard-install.sh` recusa (exit 2) se `core.hooksPath` estiver definido (husky e afins) ou se já existir um `pre-commit` que não é do sdd-karazhan. Nesses casos o Git Manager devolve `bloqueado` e o usuário decide se encadeia o hook à mão.

## `pre-commit`

- Instalado uma vez em `.git/hooks`: os worktrees compartilham os hooks. Sem `.sdd-role` na raiz do worktree, não faz nada (o checkout principal segue livre).
- `role=bld`: bloqueia arquivo em stage fora dos paths da WP. Usa `--no-renames`, para um rename não esconder o path de origem. Também bloqueia stage em `tests/aceite/**` (`aceite=` do `.sdd-role`, sem diferenciar maiúsculas), mesmo que `paths` case.
- `role=rev`: bloqueia qualquer commit com arquivo em stage.
- `role=ui`: a regra do `rev` (`bloqueado: UIUX Reviewer não commita`), mesmo com `paths` preenchido e `SDD_GIT_MANAGER`.
- Sem `SDD_GIT_MANAGER` no ambiente: bloqueia o commit.
- `root=` do `.sdd-role` aponta para a skill instalada. Depois de atualizar o plugin ele pode ficar velho: o `pre-commit` bloqueia com "rode guard-install.sh novamente", e o Git Manager roda de novo.

## Piso de `SDD_GIT_MANAGER`

É piso de prosa assumido: a variável aparece na mensagem de erro e qualquer agente pode copiá-la. Serve para que commit fora do Git Manager seja um ato deliberado, não um acidente. A barreira real é a checagem determinística de paths do `pre-commit` e do `wp-check.sh`.

## `path-guard.sh` (Claude Code)

Hook `PreToolUse` do plugin para `Edit`, `Write`, `MultiEdit` e `NotebookEdit` (`hooks/hooks.json`).

- Ativa pelo cwd da sessão: só age se a raiz do worktree do cwd tiver `.sdd-role`. Por isso o Builder nasce com `--dir` no seu worktree.
- `role=bld`: bloqueia escrita fora dos paths da WP, fora do worktree, em `.sdd-role` e em `tests/aceite/**` (antes dos paths; o caminho é normalizado: `//`, `/./` e maiúsculas não contornam).
- `role=rev`: bloqueia toda edição.
- `role=ui`: bloqueia toda edição (`UIUX Reviewer não edita arquivos`), mesmo dentro dos `paths`.
- Escrita pelo shell fica com o `bash-guard.sh` (abaixo).
- No modo subagente não se aplica: subagentes compartilham o cwd da sessão principal.
- `canon`, `norm`, a raiz do worktree, a leitura do `.sdd-role` e as regras do Builder ficam em `lib/guard.sh`, usado pelos dois hooks.

## `bash-guard.sh` (Claude Code)

Hook `PreToolUse` do plugin para `Bash` (`hooks/hooks.json`). Mesma ativação do `path-guard.sh` (`.sdd-role` na raiz do worktree do cwd) e mesmas regras, com prefixo `bash-guard:` nas mensagens.

- Acha, por heurística, os alvos de escrita do comando: redirecionamento `>`, `>>`, `&>` e `N>` (ignora `>&N`); `tee` e `tee -a`; `sed -i` (GNU, BSD `-i ''`, `-i.bak`) nos arquivos depois do script; `perl -i`/`-pi`; o destino de `cp`, `mv`, `install` e `ln`, e a origem do `mv` (sai do lugar); `rm`, `touch` e `truncate`; `dd of=`. Também dentro de `&&`, `||`, `;`, `|` e de um `bash -c '...'` simples.
- Ordem por alvo: com `$`, `` ` `` ou `~`, ignora; `/dev/null` e `/dev/std*`, permite; relativo resolve a partir do cwd; dentro da raiz do worktree, regras do role (temporário não isenta, o worktree pode estar sob `$TMPDIR`); fora da raiz, sem `..`, sob `/tmp`, `/private/tmp` ou `$TMPDIR`, permite; o resto conta como fora do worktree.
- `role=bld`: bloqueia `.sdd-role`, depois `tests/aceite/**`, depois o que estiver fora dos paths ou fora do worktree.
- `role=rev`: bloqueia toda escrita no worktree ou fora dele (`Reviewer não edita arquivos`); leitura, `/dev/null` e temporários seguem livres.
- `role=ui`: a regra do `rev` (`UIUX Reviewer não edita arquivos`); capturas e rascunhos vão para temporários (`$TMPDIR/sdd-ui/...`).
- Chaves e glob sem aspas, que o shell expande: `{a,b}` vira uma alternativa por item, cada uma checada (`tee tests/{aceite,outro}/x.py` bloqueia por `tests/aceite/x.py`). Alvo com `*`, `?` ou `[` bloqueia se o padrão puder casar com `.sdd-role`, com `tests/aceite/**` ou com algo fora dos paths: o prefixo literal (`src` em `src/*.tmp`) precisa estar sob um `<dir>/**` dos paths, e nenhum segmento pode casar `..` (`rm src/*.tmp` passa com `paths=src/**`; `rm tests/*/x.py`, `rm -rf t*` e `rm .sdd-r*` bloqueiam). Entre aspas ou com `\`, é texto.
- Limites aceitos: é heurística, não um parser de shell. Para os casos abaixo valem o role, o `pre-commit` e o `wp-check.sh`.
  - Escrita por dentro de um programa não é detectável: `python script.py`, `node gera.js`, `npx remotion render`.
  - Alvo com `$`, crase, `~` ou `$'...'` é ignorado, porque o valor só existe na execução: `echo x > "$OUT"`, ``echo x > `pwd`/x``, `touch ~/x`, `touch $'lib/x.py'`.
  - Escrita dentro de `$(...)` ou crases, e alvos vindos de `xargs` ou `find -exec` não são vistos: `echo $(rm lib/x.py)`, `ls lib/*.py | xargs rm`, `find lib -name '*.py' -exec rm {} +`.
  - A resolução de caminho é só lexical, sem seguir symlink: com `src/link -> ../lib`, `echo x > src/link/x.py` conta como `src/` e grava em `lib/`.
  - `eval`, here-doc complexo e `cd` antes da escrita passam: `cd lib && touch x.py` checa `x.py` a partir do cwd da sessão.
- No modo subagente não se aplica, como o `path-guard.sh`.

## `wp-check.sh`

`scripts/wp-check.sh WP-NN [--base <ref>] [--tasks <arquivo>] [--regressao|--tudo]` roda lint, testes, aceite, dry-run real, diff, fora-dos-paths e aceite-intacto contra a base (padrão `feat/<slug>`; sem ela, a branch da WP sem o sufixo `-WP-NN`; senão `main`, com `base: main (aviso: …)` no resumo), ignorando `.claude/`. Arquivo commitado fora dos paths da WP é `falha`, independente de quem commitou.

## Oráculo de aceite

- O quê: um arquivo por WP, `tests/aceite/test_wp<NN>_<slug>.py`, traz os comandos de aceitação da WP como testes executáveis. É a prática com mais respaldo contra retrabalho: o implementador roda o teste, mas não o edita.
- Quem: só o Architect escreve ali, antes das WPs começarem (subagente: no worktree principal). Builder e Reviewer não.
- Como o ambiente garante: `.sdd-role` leva `aceite=tests/aceite/**`. Com `role=bld`, o `path-guard.sh` nega escrita ali (`tests/aceite é do Architect`) antes de olhar os paths, e o `pre-commit` nega stage (`bloqueado: <path> — tests/aceite é do Architect`), mesmo com `paths=tests/**`. O `wp-check.sh` fecha com duas etapas. `aceite-intacto: falha` sempre que a WP muda `tests/aceite/`, `pytest.ini`, `pytest.toml` ou `.pytest.toml`. Em `pyproject.toml`, `setup.cfg` e `tox.ini`, só quando uma linha `+`/`-` do diff é seção do pytest (`[tool.pytest…`, `[tool:pytest]`, `[pytest]`) ou chave dele seguida de `=` (`testpaths`, `addopts`, `python_files`, `pythonpath`, `filterwarnings` e afins); dependência como `"pytest>=8"` ou `"pytest-mock"` passa. Em `conftest.py` e `tests/conftest.py`, só quando uma linha `+`/`-` toca hook de coleta ou skip/xfail (`pytest_collection_modifyitems`, `pytest_ignore_collect`, `collect_ignore`, `pytest_pycollect`, `pytest_runtest_setup`, `mark.skip`, `mark.xfail`, `pytest.skip`, `pytest.xfail`); fixture comum passa. A etapa lista cada arquivo que reprovou. A etapa `aceite` de `WP-NN` roda `tests/aceite/test_wp<NN>_*.py` (é o que o Builder roda); com `--regressao` (Reviewer, depois do merge de integração), soma os arquivos das WPs com lane `pronto`, já integradas em `feat/NNN-slug` (o cabeçalho lista quais); sem nenhum `test_wp*` no diretório, roda `tests/aceite/` inteiro e avisa no cabeçalho; havendo `test_wp*` mas nenhum da WP, `falha` (`sem arquivo da WP`); `--tudo` força o diretório inteiro (pouso do andar). Para a regressão achar o código das WPs prontas, o Git Manager integra `feat/NNN-slug` na branch da WP antes de toda revisão (`SDD_GIT_MANAGER=1 git -C <worktree> merge --no-edit feat/NNN-slug`; conflito: `merge --abort` e entrada em `bloqueios.md`); o diff de três pontos continua só da WP. O `pre-commit` não roda em merge sem conflito. A etapa `testes` ignora `tests/aceite/`. `aceite-intacto` vale para a feature toda. `aceite: falha` se o pytest sai com código diferente de 0, não coleta nada (exit 5) ou tem linha de resumo `SKIPPED`/`XFAIL` (um caminho com "xfail" não conta); sem a pasta, `falha` se a `spec.md` da feature cita `tests/aceite` (oráculo declarado na spec mas ausente), senão `ausente`; com a pasta presente e sem pytest, `falha` (`pytest ausente com oráculo presente`). O Reviewer reprova com qualquer uma.
- Antes das WPs: o Git Manager commita `tests/aceite/**` em `feat/NNN-slug` (`references/ciclo.md`, passo 5), senão os worktrees nascem sem o oráculo.
- Limite: não cobre Bash. Um `.sdd-role` sem `aceite=` (instalação antiga) ou editado pelo Bash desliga a proteção do hook e do `pre-commit`; `aceite-intacto` e `aceite` do `wp-check.sh` são a rede final. `guard-install.sh` de novo restaura.
- Worktrees em `.worktrees/`: `git clean -fdx` no principal pula os worktrees, mas `git clean -ffdx` apaga a pasta inteira, com trabalho não commitado. Nunca `-ff` no principal.

## Codex (verificação da Task 6)

O Codex CLI 0.153.2 tem hooks (feature `hooks`, exige confiança no projeto), mas a compatibilidade do `path-guard.sh` com os hooks de ferramenta do Codex **não foi verificada**. A garantia mínima no Codex é: sandbox `workspace-write` com raiz no worktree desanexado do Reviewer, `pre-commit` com `role=rev` e a checagem de diff do `wp-check.sh`. O role do Reviewer proíbe editar; o ambiente garante que nada editado ali chegue ao histórico.
