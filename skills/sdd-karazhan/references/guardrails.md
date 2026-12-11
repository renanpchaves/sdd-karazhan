# Guardrails

As regras de git e de path são garantidas pelo ambiente, não pela memória do agente. A barreira real é a **conferência do estado**, feita depois do fato; as guardas que olham cada chamada de ferramenta são contra acidente e um Builder com Bash consegue contorná-las.

## A barreira: conferência do estado

Três pontos conferem o que de fato mudou, não o comando que mudou:

- **`wp-check.sh`, antes do merge.** As etapas `fora-dos-paths` e `aceite-intacto` conferem o diff da WP contra o `Possui` do `tasks.md` (não contra o papel). Arquivo commitado fora dos paths é `falha`, independente de quem commitou. O Reviewer reprova com qualquer `falha`.
- **`pre-commit`, no commit.** Confere cada arquivo no stage contra o papel do worktree.
- **`stop-guard.sh`, no fim do turno.** Hook `Stop` e `SubagentStop` do plugin. Lista o que mudou no worktree (`git status`, sem os ignorados, mais o que a branch `feat/<X>-WP-NN` já commitou desde `feat/<X>`), tira `.claude/` e os artefatos `__pycache__/`, `.pytest_cache/`, `.ruff_cache/` e `*.pyc`, e devolve `decision: block` com até 20 arquivos (depois, ` e mais N`) quando algo fica fora da regra: para `role=bld`, fora dos paths, em `tests/aceite/**` ou em `.git`; para `role=rev` e `role=ui`, qualquer arquivo (o revisor não deixa a árvore suja). O agente desfaz e tenta parar de novo. Na segunda tentativa (`stop_hook_active`) ele deixa parar, para não prender o agente num laço: o `wp-check.sh` segura no merge. Sem `jq` ou sem papel, não faz nada.

## As guardas contra acidente: `path-guard.sh` e `bash-guard.sh` (Claude Code)

Hooks `PreToolUse` do plugin (`hooks/hooks.json`): `path-guard.sh` para `Edit`, `Write`, `MultiEdit` e `NotebookEdit`; `bash-guard.sh` para `Bash`. Bloquear é exit 2 com o motivo em uma linha no stderr (prefixo `path-guard:` ou `bash-guard:`). Só agem se acharem papel subindo do `cwd` da sessão; por isso o Builder nasce com `--dir` no seu worktree. No modo subagente não se aplicam: subagentes compartilham o cwd da sessão principal.

O `bash-guard.sh` lê o texto do comando, não é um parser de shell. Pega:

- redirecionamento de saída (`>`, `>>`, `>|`, `&>`, `N>`); `rm`, `unlink`, `touch`, `tee` e `mv`; o destino de `cp`; `sed -i` em qualquer forma; também dentro de `&&`, `||`, `;`, `|` e de `bash -c '...'`;
- alvo com `*`, `?`, `[` ou `{` sem aspas: vale o diretório dele;
- sempre barra, para todo papel: aspas sem par, shell lendo do stdin, `git --no-verify`, `git commit -n`, `core.hooksPath`, `git clean -x`, chamar `guard-install.sh` ou `worktree.sh`, e mais de 64 alvos.

**O que a guarda pequena não pega** (fica para a conferência do estado): escrita feita por outro programa (`python`, `node`, `perl -i`, `rsync`, `patch`, `curl -o`, `find -delete`, `dd`, `install`, `ln`, `truncate`, `chmod`), `cd` antes da escrita, alvo em variável (`$`, crase, `~`) e `eval`.

## Onde mora o papel

`scripts/guard-install.sh <worktree> <bld|rev|ui> <WP-NN> <paths-csv>` grava o papel em `<git-dir>/sdd-role` (`git -C <worktree> rev-parse --absolute-git-dir`; num worktree ligado, `<repo>/.git/worktrees/<nome>`). Fica fora da árvore: `git clean -fdx` não o alcança, e escrever nele é escrever fora do worktree, que as guardas barram.

```
role=bld
wp=WP-01
paths=pkg/coleta.py, tests/test_coleta.py
root=<raiz da skill>
aceite=tests/aceite/**
```

- Marcador: `<git-common-dir>/sdd-guardados`, uma linha por worktree guardado (o `<git-dir>` dele). Um worktree marcado e sem papel tem o commit barrado pelo `pre-commit` (`rode guard-install.sh de novo`); o checkout principal e os worktrees que o sdd-karazhan não criou seguem livres.
- Busca: os hooks sobem do `cwd` até `/`, sem chamar o git, e param no primeiro diretório cujo `.git` leva a um `sdd-role`. O `.sdd-role` na raiz do worktree, gravado por versão anterior, ainda vale quando não há `sdd-role`; `guard-install.sh` de novo o troca pelo do diretório git.
- `role=eng` antigo vale como `bld` (os hooks tratam como Builder todo papel que não seja `rev` nem `ui`).
- Quem roda: o Git Manager, um worktree por WP (`bld`), um único worktree desanexado do Reviewer por andar (`rev`; posicionado na branch da WP para achar o commit a revisar) e, quando a mudança toca UI, um do UIUX Reviewer (`ui`).
- `guard-install.sh` recusa (exit 2) se `core.hooksPath` estiver definido (husky e afins) ou se já existir um `pre-commit` que não é do sdd-karazhan. O Git Manager devolve `bloqueado` e o usuário decide se encadeia o hook à mão.

## Regra comum de alvo

Uma função de `lib/guard.sh` decide, para as duas guardas, se um alvo absoluto pode ser escrito. Ordem:

1. `/dev/null`, `/dev/stdout`, `/dev/stderr`, `/dev/tty` e `/dev/fd/*`: livre.
2. Fora da raiz do worktree: livre se for temporário (`/tmp`, `/private/tmp` ou `$TMPDIR`, sem `..`); senão barra.
3. `.git`, `.git/*` ou `.sdd-role`: barra.
4. Casa o `aceite=` do papel: barra (`tests/aceite é do Architect`).
5. Ignorado pelo `.gitignore` ou `info/exclude`: livre para todo papel.
6. `role=rev`: barra (`Reviewer não edita arquivos`). `role=ui`: barra (`UIUX Reviewer não edita arquivos`), mesmo com `paths`; capturas e rascunhos vão para `$TMPDIR/sdd-ui/`.
7. Casa um glob de `paths=`: livre; senão barra (`fora dos paths da WP-NN`).

O caminho é normalizado antes (`//`, `/./` e maiúsculas não contornam). O `pre-commit` não usa o passo 5: arquivo ignorado forçado no stage continua barrado fora dos paths.

## `pre-commit`

- Instalado uma vez no `hooks/` comum: os worktrees compartilham os hooks. Papel em `<git-dir>/sdd-role` (ou o `.sdd-role` legado).
- `role=bld`: barra arquivo em stage fora dos paths, em `tests/aceite/**` (mesmo que `paths` case) ou em `.git`. Usa `--no-renames`, para um rename não esconder o path de origem.
- `role=rev`: barra qualquer commit com arquivo em stage. `role=ui`: barra todo commit (`bloqueado: UIUX Reviewer não commita`).
- Sem `SDD_GIT_MANAGER` no ambiente: barra. É piso de prosa assumido (a variável aparece na mensagem e qualquer agente pode copiá-la): commit fora do Git Manager vira ato deliberado, não acidente.
- `root=` aponta para a skill instalada; depois de atualizar o plugin ele pode ficar velho e o `pre-commit` pede para rodar `guard-install.sh` de novo.

## `onFailure`

Num hook `PreToolUse`, estourar o `timeout` ou falhar não barra a chamada, salvo com `"onFailure": "block"` (Claude Code 2.1.295 ou mais novo). As duas guardas levam `"onFailure": "block"` e `timeout` 10. O `stop-guard.sh` não leva: uma falha dele não pode prender o agente, e a barreira final é o `wp-check.sh`.

## `wp-check.sh`

`scripts/wp-check.sh WP-NN [--base <ref>] [--tasks <arquivo>] [--regressao|--tudo]` roda lint, testes, aceite, dry-run, diff, fora-dos-paths e aceite-intacto contra a base (padrão `feat/<slug>`; sem ela, a branch da WP sem o sufixo `-WP-NN`; senão `main`, com `base: main (aviso: …)` no resumo), ignorando `.claude/`.

## Oráculo de aceite

- O quê: um arquivo por WP, `tests/aceite/test_wp<NN>_<slug>.py`, traz os comandos de aceitação da WP como testes executáveis. O implementador roda o teste, mas não o edita.
- Quem: só o Architect escreve ali, antes das WPs começarem (subagente: no worktree principal).
- Como o ambiente garante: o papel leva `aceite=tests/aceite/**`; as guardas barram escrita ali antes de olhar os paths, o `pre-commit` barra o stage (`bloqueado: <path> — tests/aceite é do Architect`) e o `stop-guard.sh` lista o que mudou ali por outro caminho. O `wp-check.sh` fecha com duas etapas. `aceite-intacto: falha` sempre que a WP muda `tests/aceite/`, `pytest.ini`, `pytest.toml` ou `.pytest.toml`. Em `pyproject.toml`, `setup.cfg` e `tox.ini`, só quando uma linha `+`/`-` do diff é seção do pytest (`[tool.pytest…`, `[tool:pytest]`, `[pytest]`) ou chave dele seguida de `=` (`testpaths`, `addopts`, `python_files`, `pythonpath`, `filterwarnings` e afins); dependência como `"pytest>=8"` passa. Em `conftest.py` e `tests/conftest.py`, só quando uma linha `+`/`-` toca hook de coleta ou skip/xfail (`pytest_collection_modifyitems`, `pytest_ignore_collect`, `collect_ignore`, `pytest_pycollect`, `pytest_runtest_setup`, `mark.skip`, `mark.xfail`, `pytest.skip`, `pytest.xfail`); fixture comum passa. A etapa `aceite` de `WP-NN` roda `tests/aceite/test_wp<NN>_*.py`; com `--regressao` (Reviewer, depois do merge de integração), soma os arquivos das WPs com lane `pronto`; sem nenhum `test_wp*` no diretório, roda `tests/aceite/` inteiro e avisa; havendo `test_wp*` mas nenhum da WP, `falha` (`sem arquivo da WP`); `--tudo` força o diretório inteiro (pouso do andar). Para a regressão achar o código das WPs prontas, o Git Manager integra `feat/NNN-slug` na branch da WP antes de toda revisão (`SDD_GIT_MANAGER=1 git -C <worktree> merge --no-edit feat/NNN-slug`; conflito: `merge --abort` e entrada em `bloqueios.md`). `aceite: falha` se o pytest sai diferente de 0, não coleta nada (exit 5) ou tem resumo `SKIPPED`/`XFAIL`; sem a pasta, `falha` se a `spec.md` cita `tests/aceite`, senão `ausente`; com a pasta e sem pytest, `falha`.
- Antes das WPs: o Git Manager commita `tests/aceite/**` em `feat/NNN-slug` (`references/ciclo.md`, passo 5), senão os worktrees nascem sem o oráculo.
- Worktrees em `.worktrees/`: `git clean -fdx` no principal pula os worktrees, mas `git clean -ffdx` apaga a pasta inteira, com trabalho não commitado. Nunca `-ff` no principal.

## Limite do Codex

O Reviewer de código roda em Codex, onde os hooks do Claude Code (`path-guard.sh`, `bash-guard.sh`, `stop-guard.sh`) não existem; a compatibilidade com os hooks de ferramenta do Codex não foi verificada. Para ele valem o sandbox `workspace-write` com raiz no worktree desanexado do Reviewer, o `pre-commit` com `role=rev` e o `wp-check.sh`.
