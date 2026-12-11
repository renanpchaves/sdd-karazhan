# Tasks — 005-endurecer

<!--
### WP-01 — <título>
- Lane: planejado
- Dono: Builder
- Possui: <path/**, outro/arquivo.py>
- Fora de escopo: <paths de outros donos>
- Objetivo: <resultado, não receita>
- Aceite: <critério binário>
- Evidência: <o que volta como prova>
- Depende de: <WP-NN ou nenhuma>
-->

Oráculo em `tests/aceite/` (spec.md, seções "Oráculo" e "Emendas a oráculos antigos"), escrito pelo Architect em 2026-12-10. Ondas (`plan.md`): 1 = WP-01, WP-05, WP-07, WP-08, WP-09; 2 = WP-02, WP-04, WP-06, WP-10, WP-11; 3 = WP-03; 4 = WP-12. Um dono por arquivo na spec inteira.

Estado do oráculo em 2026-12-10, medido arquivo por arquivo (`pytest -q -p no:cacheprovider <arquivo>`, nesta máquina; teto do Architect: 60 s por arquivo). Hoje cada arquivo novo falha pelo defeito que a WP corrige; os testes que já passam são de regressão (comportamento que não pode mudar).

| WP | Arquivo | Testes | Falham hoje | Tempo |
|---|---|---|---|---|
| WP-01 | `test_wp01_005_leitura_papel.py` | 24 | 19 | 6 s |
| WP-02 | `test_wp02_005_guarda_pequena.py` | 57 | 50 | 44 s hoje (17 s num só caso, o de 256 alvos, que a WP leva a menos de 5 s) |
| WP-03 | `test_wp03_005_grava_papel.py` | 8 | 8 | 4 s |
| WP-04 | `test_wp04_005_confere.py` | 25 | 24 | 4 s |
| WP-05 | `test_wp05_005_wp_check.py` | 8 | 5 | 16 s |
| WP-06 | `test_wp06_005_inventario.py` | 10 | 5 | 4 s |
| WP-07 | `test_wp07_005_nota.py` | 15 | 14 | 1 s |
| WP-08 | `test_wp08_005_dentro.py` | 18 | 6 | 4 s |
| WP-09 | `test_wp09_005_maestri_textos.py` | 11 | 10 | 1 s |
| WP-10 | `test_wp10_005_ciclo.py` | 11 | 7 | 0 s |
| WP-11 | `test_wp11_005_roles_revisao.py` | 5 | 5 | 0 s |
| WP-12 | `test_wp12_005_versao.py` | 4 | 4 | 0 s |

Oráculos antigos com as emendas E1 a E7, todos verdes hoje, salvo os três casos de `.git` da E1 (`test_wp01_guarda_bash.py::test_bloqueia_sdd_role`), que são critério da WP-01: `test_wp01_guarda_bash` 12 s, `test_wp01_modo` 4 s, `test_wp01_raiz_estavel` 6 s, `test_wp01_toca_ui` 35 s, `test_wp02_nota` 3 s, `test_wp02_ui_guarda_nota` 10 s (era cerca de 100 s), `test_wp02_worktree` 8 s, `test_wp03_orca_recrutar` 14 s, `test_wp03_recrutar` 20 s, `test_wp03_ui_worktree_recrutar` 5 s, `test_wp04_docs_versao` 0 s, `test_wp04_roles_orca_md` 2 s, `test_wp04_ui_role_refs` 0 s, `test_wp05_prosa_versao` 1 s, `test_wp05_ui_prosa_versao` 1 s, `test_wp06_readme` 0 s, `test_wp07_ajustes` 1 s. Nenhum roda a suíte inteira nem um `tests/*.sh` inteiro, salvo `test_docs.sh` (1 s) e `test_manifests.sh`.

### WP-01 — leitura do papel e regra comum de alvo
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/lib/guard.sh, skills/sdd-karazhan/hooks/path-guard.sh, skills/sdd-karazhan/hooks/pre-commit, tests/test_guard.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/hooks/bash-guard.sh (WP-02), skills/sdd-karazhan/scripts/guard-install.sh (WP-03), skills/sdd-karazhan/lib/tasks.sh (WP-08), hooks/hooks.json (WP-04)
- Objetivo: spec D1 (lado de leitura) e D2. Busca do papel subindo os diretórios, sem git: `<git-dir>/sdd-role` primeiro, `<D>/.sdd-role` como reserva; `guard_raiz` devolve a raiz achada (vazio sem papel); `.git` protegido junto do `.sdd-role` (`guard_regra_bld` devolve 1 para `.git` e `.git/*`); regra comum de alvo no `path-guard.sh`; `pre-commit` com o papel do diretório git, falha fechada pelo marcador `sdd-guardados` e `guard_regra_bld`. O `tests/test_guard.sh` lê o papel onde ele estiver.
- Aceite: `python3 -m pytest tests/aceite/test_wp01_005_leitura_papel.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-01` (a regressão inclui os `test_wp01_*` da 001 a 004, com a emenda E1).
- Depende de: nenhuma

### WP-02 — guarda de Bash pequena
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/hooks/bash-guard.sh, tests/test_bash_guard.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/lib/guard.sh (WP-01; só usa), skills/sdd-karazhan/scripts/guard-install.sh (WP-03), hooks/hooks.json e skills/sdd-karazhan/references/guardrails.md (WP-04)
- Objetivo: spec D3, com a busca do papel e a regra comum de `lib/guard.sh`. No máximo 150 linhas: redirecionamento, `rm`, `unlink`, `touch`, `tee`, `mv`, `cp`, `sed -i`; bloqueios de `--no-verify`, `commit -n`, `hookspath`, `clean -x/-X`, `guard-install.sh` e `worktree.sh`; aspas sem par, shell lendo do stdin e `-c` fundo demais barram; teto de 64 alvos. O `tests/test_bash_guard.sh` fica com os casos que a guarda pequena cobre.
- Aceite: `python3 -m pytest tests/aceite/test_wp02_005_guarda_pequena.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-02` e `wc -l` do hook (a regressão inclui os `test_wp02_*` da 002 a 004, com a emenda E2).
- Depende de: WP-01

### WP-03 — papel gravado no diretório git
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/scripts/guard-install.sh, tests/test_worktrees.sh, tests/test_worktree_orca.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/lib/guard.sh (WP-01), skills/sdd-karazhan/scripts/worktree.sh (só chama o guard-install.sh), tests/test_guard.sh (WP-01; já lê o papel nos dois lugares)
- Objetivo: spec D1 (lado de gravação). `guard-install.sh` grava `<git-dir>/sdd-role`, marca `<git-common-dir>/sdd-guardados` sem repetir, apaga o `.sdd-role` antigo e não escreve mais `.sdd-role` no `info/exclude`; argumentos, saídas e mensagem final iguais.
- Aceite: `python3 -m pytest tests/aceite/test_wp03_005_grava_papel.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-03` (a regressão inclui os `test_wp03_*` da 002 a 004, com a emenda E2).
- Depende de: WP-02

### WP-04 — conferência depois do fato, onFailure e guardrails
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/hooks/stop-guard.sh, hooks/hooks.json, skills/sdd-karazhan/references/guardrails.md, tests/test_stop_guard.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/lib/guard.sh (WP-01; só usa), skills/sdd-karazhan/hooks/bash-guard.sh (WP-02), skills/sdd-karazhan/scripts/wp-check.sh (WP-05)
- Objetivo: spec D4, D6 e D8. Hook `Stop`/`SubagentStop` que lista o que saiu dos paths (ou suja o worktree do revisor) e devolve `decision: block`; `onFailure: block` nas duas guardas de `PreToolUse`; `guardrails.md` dizendo com franqueza que a barreira é a conferência do estado.
- Aceite: `python3 -m pytest tests/aceite/test_wp04_005_confere.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-04` (a regressão inclui os `test_wp04_*` da 002 a 004, com as emendas E5 e E6).
- Depende de: WP-01

### WP-05 — wp-check: dry-run, teto do aceite e suíte
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/scripts/wp-check.sh, skills/sdd-karazhan/lib/common.sh, tests/test_wp_check.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/scripts/inventario.sh (WP-06), tests/lib.sh (WP-06), skills/sdd-karazhan/lib/tasks.sh (WP-08)
- Objetivo: spec D9 (`tem_dry_run` em `lib/common.sh`), e D10 (teto `SDD_ACEITE_TETO`, padrão 120 s por arquivo; `tests/run.sh` como suíte da etapa `testes`). Sem `--desde` (emenda do coordenador de 2026-12-10).
- Aceite: `python3 -m pytest tests/aceite/test_wp05_005_wp_check.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-05` (a regressão inclui os `test_wp05_*` da 003 e da 004, com as emendas E3, E5 e E7).
- Depende de: nenhuma

### WP-06 — inventário
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/scripts/inventario.sh, tests/test_inventario.sh, tests/lib.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/lib/common.sh (WP-05; só usa), skills/sdd-karazhan/scripts/painel.sh
- Objetivo: spec D15 e a parte de inventário da D9: `repo: novo` só sem git ou sem arquivo rastreado; `testes:` também por `scripts.test`; `módulos: nenhum (só .py é contado)`; lanes `aprovado…`/`pronto…`; `codex:` por `command -v codex` fora do Maestri; `dry-run:` por `tem_dry_run`; fixture com `"$@"`.
- Aceite: `python3 -m pytest tests/aceite/test_wp06_005_inventario.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-06` (a regressão inclui o `test_wp06_readme.py` da 003).
- Depende de: WP-05

### WP-07 — nota com rodada, SHA e defeitos
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/scripts/nota.sh, tests/test_nota.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/lib/tasks.sh (WP-08), skills/sdd-karazhan/scripts/delegar.sh
- Objetivo: spec D13. `--sha`, `--rodada 1|2`, `--defeitos`, `--desde` (só a linha `Diff da correção:`; o `wp-check:` não muda); linhas novas antes de `Base:`; rodada 3 e combinações inválidas saem 2; a seção da WP termina no próximo `## `; sem opção nova, a saída é a de hoje.
- Aceite: `python3 -m pytest tests/aceite/test_wp07_005_nota.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-07` (a regressão inclui o `test_wp07_ajustes.py` da 003).
- Depende de: nenhuma

### WP-08 — um parser do ## Dentro e um tradutor de glob
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/lib/tasks.sh, skills/sdd-karazhan/scripts/donos.sh, skills/sdd-karazhan/scripts/toca-ui.sh, tests/test_donos.sh, tests/test_toca_ui.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/lib/common.sh (WP-05), skills/sdd-karazhan/scripts/wp-check.sh (WP-05)
- Objetivo: spec D14. `dentro_itens` e `glob_re` em `lib/tasks.sh`; `donos.sh` e `toca-ui.sh` usam a mesma leitura do `## Dentro`; `glob_match` usa `glob_re`, com o mesmo comportamento.
- Aceite: `python3 -m pytest tests/aceite/test_wp08_005_dentro.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-08`.
- Depende de: nenhuma

### WP-09 — Maestri fora do caminho e textos de git e Orchestrator
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/references/recrutamento.md, skills/sdd-karazhan/references/maestri.md, skills/sdd-karazhan/SKILL.md, skills/sdd-karazhan/agents/git-manager.md, skills/sdd-karazhan/agents/orchestrator.md, tests/test_docs.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/references/ciclo.md (WP-10), os roles de revisão (WP-11), skills/sdd-karazhan/lib/maestri.sh, skills/sdd-karazhan/scripts/espera.sh, skills/sdd-karazhan/scripts/recrutar.sh, skills/sdd-karazhan/references/convocacao.md
- Objetivo: spec D16. Prosa do Maestri em `references/maestri.md`; `recrutamento.md` com o Orca, o subagente e uma linha para o Maestri (≤ 2600 palavras); Reviewer novo por WP e devolução pelo `nota.sh --rodada 2` no `recrutamento.md`; `test_docs.sh` sem os tetos dos roles e da SKILL e sem os greps de Maestri e de "Builder novo"; `git-manager.md` e `orchestrator.md` corrigidos (caminhos `<SK>`, SHA, regra de rodadas, dispensa).
- Aceite: `python3 -m pytest tests/aceite/test_wp09_005_maestri_textos.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-09`.
- Depende de: nenhuma

### WP-10 — ciclo: rodadas, SHA, oráculo e Reviewer por WP
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/references/ciclo.md
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/references/recrutamento.md e maestri.md (WP-09), skills/sdd-karazhan/agents/** (WP-09 e WP-11), tests/test_docs.sh (WP-09)
- Objetivo: no `ciclo.md`, a tabela `### Rodadas de revisão` da D11 no §6 (sai "Dois erros, Builder novo"); SHA registrado e merge do SHA aprovado (item 7); Reviewer novo por WP com o worktree `rev` único (item 9); spec e oráculo aprovados juntos no §3 (item 10); devolução pelo `nota.sh --rodada 2` (item 11); papel no diretório git (D1); o parágrafo do Maestri da linha 21 vira uma linha para `maestri.md` (D16).
- Aceite: `python3 -m pytest tests/aceite/test_wp10_005_ciclo.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-10`.
- Depende de: WP-05, WP-07, WP-09

### WP-11 — roles e referências de revisão
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/agents/reviewer.md, skills/sdd-karazhan/agents/architect.md, skills/sdd-karazhan/agents/builder.md, skills/sdd-karazhan/agents/uiux-reviewer.md, skills/sdd-karazhan/references/revisao-ui.md, skills/sdd-karazhan/references/principios-ui.md, skills/sdd-karazhan/references/orca.md
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/references/ciclo.md (WP-10), skills/sdd-karazhan/agents/git-manager.md e orchestrator.md (WP-09), tests/test_docs.sh (WP-09)
- Objetivo: Reviewer lê o oráculo da WP e confere contra o `- Aceite:`; Architect com teto de 60 s por arquivo de aceite e sem suíte dentro de teste; os textos de rodadas apontam para o `ciclo.md` §6; `orca.md` com um worker de Reviewer por WP; `builder.md` sem `.sdd-role`.
- Aceite: `python3 -m pytest tests/aceite/test_wp11_005_roles_revisao.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-11`.
- Depende de: WP-09

### WP-12 — versão 0.4.0, CHANGELOG e README
- Lane: planejado
- Dono: Builder
- Possui: README.md, CHANGELOG.md, .claude-plugin/**, tests/test_manifests.sh
- Fora de escopo: tests/aceite/**, skills/**
- Objetivo: manifests em 0.4.0; `## 0.4.0` no topo do CHANGELOG com a migração do papel (rodar `guard-install.sh` de novo), a versão mínima do Claude Code para o `onFailure` (2.1.295) e os 19 itens; README com a regra de rodadas apontando para o `ciclo.md` §6, o papel no diretório git e o `stop-guard.sh`.
- Aceite: `python3 -m pytest tests/aceite/test_wp12_005_versao.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-12`.
- Depende de: WP-01, WP-02, WP-03, WP-04, WP-05, WP-06, WP-07, WP-08, WP-09, WP-10, WP-11
