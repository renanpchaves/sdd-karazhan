# Tasks — 004-revisor-ui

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

Oráculo em `tests/aceite/` (spec.md, seção "Oráculo"), escrito pelo Architect em 2026-12-09 e com o ok do usuário para seguir em 2026-12-09. Ondas: WP-01, WP-02 e WP-04 em paralelo (nenhum arquivo em comum nos `Possui`); WP-03, que depende da WP-02 (`guard-install.sh ... ui`) e da WP-04 (o role); WP-05, por último. A pergunta da versão foi resolvida pelo Orchestrator em 2026-12-09 pela opção (a), como a 003 fez com a 002: o `test_wp05_prosa_versao.py` da 003 passou a aceitar versão >= 0.2.0, e a 004 sobe para a 0.3.0.

Estado do oráculo em 2026-12-09, antes de qualquer WP (os testes verdes conferem o que já vale e tem de continuar valendo):
- `test_wp01_toca_ui.py`: 93 testes, 93 falham (script ausente).
- `test_wp02_ui_guarda_nota.py`: 21 testes, 14 falham; passam o temporário livre, a nota sem `## UI` saindo 2 e os cinco testes de shell.
- `test_wp03_ui_worktree_recrutar.py`: 16 testes, 10 falham; passam os três argumentos inválidos e os três testes de shell.
- `test_wp04_ui_role_refs.py`: 18 testes, 18 falham (role e referências ausentes).
- `test_wp05_ui_prosa_versao.py`: 16 testes, 15 falham; passa o `run.sh`.

### WP-01 — gatilho toca-ui.sh
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/scripts/toca-ui.sh, tests/test_toca_ui.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/lib/common.sh, skills/sdd-karazhan/scripts/inventario.sh (WP-02), skills/sdd-karazhan/references/** (WP-04 e WP-05)
- Objetivo: `toca-ui.sh [--spec] [--tasks] [--base]` imprime `ui: sim|não` e `motivos:` pelos quatro grupos de sinais da D1 (e-mail e relatório HTML primeiro), nas fontes e com os rótulos do contrato da D1; sem opção, varre o `git ls-files`; sai 0 nos dois casos e 2 em argumento inválido, sem stdout.
- Aceite: `python3 -m pytest tests/aceite/test_wp01_toca_ui.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-01` (a regressão inclui os `test_wp01_*` da 001, 002 e 003).
- Depende de: nenhuma

### WP-02 — pool, prefixo, guarda, nota e inventário
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/roster.json, skills/sdd-karazhan/scripts/pick-name.sh, skills/sdd-karazhan/scripts/guard-install.sh, skills/sdd-karazhan/lib/guard.sh, skills/sdd-karazhan/hooks/**, skills/sdd-karazhan/scripts/nota.sh, skills/sdd-karazhan/scripts/inventario.sh, skills/sdd-karazhan/references/guardrails.md, tests/test_pick_name.sh, tests/test_guard.sh, tests/test_bash_guard.sh, tests/test_nota.sh, tests/test_inventario.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/scripts/worktree.sh (WP-03), skills/sdd-karazhan/scripts/recrutar.sh (WP-03), skills/sdd-karazhan/config.json (WP-03), skills/sdd-karazhan/lib/common.sh, skills/sdd-karazhan/lib/tasks.sh
- Objetivo: pool `ui` com os dez Ancestrais e `pick-name.sh ui`; papel `ui` com a regra do `rev` em cada ponto listado na D3 (`guard-install.sh`, comentário de `lib/guard.sh`, `pre-commit`, `path-guard.sh` e as três funções do `bash-guard.sh`), com mensagens que dizem "UIUX Reviewer"; `nota.sh ui WP-NN` no formato exato da D3; `papel["ui"] = "UIUX Reviewer"` no `inventario.sh`, e nada mais nele; `guardrails.md` com `role=ui` e sem a frase "qualquer role que não seja `rev`".
- Aceite: `python3 -m pytest tests/aceite/test_wp02_ui_guarda_nota.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-02` (a regressão inclui os `test_wp02_*` da 002 e da 003: a nota e o worktree antigos continuam iguais).
- Depende de: nenhuma

### WP-03 — worktree ui e recrutamento no Orca
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/scripts/worktree.sh, skills/sdd-karazhan/scripts/recrutar.sh, skills/sdd-karazhan/config.json, tests/test_worktree_orca.sh, tests/test_worktrees.sh, tests/test_recrutar.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/lib/orca.sh (só usa), skills/sdd-karazhan/lib/maestri.sh, skills/sdd-karazhan/scripts/guard-install.sh (WP-02; só chama), skills/sdd-karazhan/agents/** (WP-04 e WP-05; só lê), skills/sdd-karazhan/references/orca.md (WP-05; só lê), a tabela `maestri` do config.json
- Objetivo: `worktree.sh ui NNN-slug`, com a forma do `rev` (`<repo>-NNN-slug-ui` e `feat/NNN-slug-ui` no Orca, desanexado; `.worktrees/ui` desanexado nos outros modos; `guard-install.sh ... ui` e `setup.sh`); `"rotulo": "UIUX Reviewer"` na entrada `uiux-reviewer` de `orca.papeis`, e o `recrutar.sh` usando o rótulo no `--display-name` do `orca worktree set` e no `--task-title`; no ramo Maestri, `uiux-reviewer` sai 2 dizendo que o papel é subagente, sem chamar o `maestri`, e a tabela de ícone e cor não muda.
- Aceite: `python3 -m pytest tests/aceite/test_wp03_ui_worktree_recrutar.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-03` (a regressão inclui os `test_wp03_*` da 002 e da 003: o ramo Maestri e os outros papéis no Orca continuam iguais).
- Depende de: WP-02, WP-04

### WP-04 — role e referências
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/agents/uiux-reviewer.md, skills/sdd-karazhan/references/principios-ui.md, skills/sdd-karazhan/references/revisao-ui.md
- Fora de escopo: tests/aceite/**, os outros arquivos de skills/sdd-karazhan/agents/ (git-manager.md é da WP-05), skills/sdd-karazhan/references/ciclo.md, convocacao.md, recrutamento.md e orca.md (WP-05), tests/test_docs.sh (WP-05)
- Objetivo: o role é o bloco de `proposta-agent.md` (249 palavras); `principios-ui.md` é o da spec sem o parágrafo de rascunho do topo; `revisao-ui.md` traz D1 e D2 (gatilho, três momentos, worktree `ui`, recrutamento por modo, regra das rodadas, pouso só com `ui: sim`), para o `convocacao.md` ficar no limite.
- Aceite: `python3 -m pytest tests/aceite/test_wp04_ui_role_refs.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-04` (a regressão inclui o `test_wp04_roles_orca_md.py` da 003, que exige Orca, Maestri e subagente em todo role; o `git-manager.md` ainda reprova ali até a WP-05, e isso não é defeito desta WP).
- Depende de: nenhuma

### WP-05 — prosa, folha, limpeza de worktree e versão
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/SKILL.md, skills/sdd-karazhan/references/convocacao.md, skills/sdd-karazhan/references/ciclo.md, skills/sdd-karazhan/references/recrutamento.md, skills/sdd-karazhan/references/orca.md, skills/sdd-karazhan/agents/git-manager.md, tests/test_docs.sh, README.md, CHANGELOG.md, .claude-plugin/**, tests/test_manifests.sh
- Fora de escopo: tests/aceite/**, os outros arquivos de skills/sdd-karazhan/agents/, skills/sdd-karazhan/references/principios-ui.md e revisao-ui.md (WP-04), skills/sdd-karazhan/references/guardrails.md (WP-02), skills/sdd-karazhan/scripts/**
- Objetivo: o UIUX Reviewer na tabela do `SKILL.md` (prefixo `ui`), no `convocacao.md` (uma linha para `revisao-ui.md`, com corte equivalente), no Modo Orca do `recrutamento.md` (`recrutar.sh uiux-reviewer`), no `orca.md` e nos passos 3, 5, 6 e 7 do `ciclo.md`; a limpeza do worktree e da branch da WP depois do pouso dela, sem pedir ok (emenda 9), no `ciclo.md` e no `git-manager.md`; no `git-manager.md`, também o `worktree.sh ui`, `<SK>/scripts/worktree.sh rev` e os três modos, em ≤ 250 palavras (`rascunho-git-manager.md` mostra que cabe); `test_docs.sh` com o role novo; README; CHANGELOG e manifests na versão nova.
- Aceite: `python3 -m pytest tests/aceite/test_wp05_ui_prosa_versao.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-05`. A regressão inclui o `test_wp05_prosa_versao.py` da 003, já afrouxado para versão >= 0.2.0.
- Depende de: WP-01, WP-02, WP-03, WP-04
