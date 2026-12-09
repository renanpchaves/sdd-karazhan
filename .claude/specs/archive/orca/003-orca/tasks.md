# Tasks — 003-orca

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

Oráculo em `tests/aceite/` (spec.md, seção "Oráculo"), aprovado pelo usuário em 2026-12-08. Ondas: WP-01; WP-02 e WP-04 em paralelo; WP-03; WP-05; WP-06.

### WP-01 — detecção do modo
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/lib/common.sh, skills/sdd-karazhan/scripts/inventario.sh, skills/sdd-karazhan/scripts/pick-name.sh, tests/lib.sh, tests/test_inventario.sh, tests/test_pick_name.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/scripts/painel.sh (WP-04), skills/sdd-karazhan/scripts/recrutar.sh (WP-03), skills/sdd-karazhan/lib/maestri.sh
- Objetivo: `sdd_modo` imprime orca, maestri ou subagente pela ordem de D1; o inventário ganha a nona linha `modo:`; o pick-name no modo Orca lê os nomes do `worker-list`; a suíte nunca chama o `orca` real, mesmo dentro de uma sessão do Orca (`tests/lib.sh` com `orca` falso e `SDD_MODO=maestri` por padrão).
- Aceite: `python3 -m pytest tests/aceite/test_wp01_*.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-01`.
- Depende de: nenhuma

### WP-02 — worktrees do Orca
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/scripts/worktree.sh, skills/sdd-karazhan/lib/orca.sh, tests/test_worktree_orca.sh
- Fora de escopo: tests/aceite/**, tests/test_worktrees.sh, skills/sdd-karazhan/scripts/guard-install.sh, skills/sdd-karazhan/agents/git-manager.md (WP-04)
- Objetivo: `worktree.sh wp NNN-slug WP-NN --paths <csv>` e `worktree.sh rev NNN-slug` criam o worktree pelo `orca worktree create` com a branch da convenção no modo Orca, e em `.worktrees/` nos outros modos; nos dois, `guard-install.sh` e `setup.sh`; o do Reviewer termina desanexado.
- Aceite: `python3 -m pytest tests/aceite/test_wp02_*.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-02`.
- Depende de: WP-01

### WP-03 — recrutar e delegar no Orca
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/scripts/recrutar.sh, skills/sdd-karazhan/scripts/delegar.sh, skills/sdd-karazhan/config.json, tests/test_recrutar.sh, tests/test_delegar.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/lib/orca.sh (WP-02; só usa), skills/sdd-karazhan/references/orca.md (WP-04; só lê), skills/sdd-karazhan/lib/maestri.sh, skills/sdd-karazhan/scripts/nota.sh
- Objetivo: ramo Orca do `recrutar.sh` (spec-file com role, nota e bloco "Retorno no Orca"; agente, forma e tier por `orca.papeis`; modelo por `orca.tiers`; aviso da regra de execpolicy do Codex; nunca flag de bypass; Git Manager subagente não sobe worker) e `delegar.sh` com `send --type handoff --body-file`. O ramo Maestri não muda.
- Aceite: `python3 -m pytest tests/aceite/test_wp03_*.py` sai 0 (inclui o oráculo Maestri da 002) e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-03`.
- Depende de: WP-02, WP-04

### WP-04 — roles, references/orca.md e painel
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/agents/**, skills/sdd-karazhan/references/orca.md, skills/sdd-karazhan/scripts/painel.sh, tests/test_painel.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/references/recrutamento.md (WP-05), skills/sdd-karazhan/SKILL.md (WP-05), tests/test_docs.sh (WP-05)
- Objetivo: roles com a regra neutra dos três modos e uma linha para `references/orca.md`; `orca.md` novo com o bloco "Retorno no Orca" (cercado), hooks e trust, as seis regras de `/permissions`, "Approve for me", a regra de execpolicy literal e a escalação falsa da abertura do Codex; `painel.sh --publicar` no modo Orca grava `painel.md` e comenta o worktree.
- Aceite: `python3 -m pytest tests/aceite/test_wp04_*.py` sai 0 (inclui o oráculo de docs da 002) e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-04`.
- Depende de: WP-01

### WP-05 — prosa da skill, migração e versão 0.2.0
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/SKILL.md, skills/sdd-karazhan/references/ciclo.md, skills/sdd-karazhan/references/recrutamento.md, skills/sdd-karazhan/references/convocacao.md, skills/sdd-karazhan/references/painel.md, skills/sdd-karazhan/scripts/scaffold.sh, CHANGELOG.md, .claude-plugin/**, tests/test_docs.sh, tests/test_manifests.sh, tests/test_scaffold.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/references/orca.md (WP-04), README.md (WP-06)
- Objetivo: SKILL.md com `sdd_modo` e o Orca primeiro; `recrutamento.md` com `## Modo Orca` antes do Maestri; `convocacao.md` com o Git Manager subagente nos três tamanhos; `ciclo.md` e `painel.md` no modo Orca; `scaffold.sh` com `"orca": {"tiers": {}}`; CHANGELOG e manifests em 0.2.0; limites de palavras mantidos.
- Aceite: `python3 -m pytest tests/aceite/test_wp05_*.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-05`.
- Depende de: WP-02, WP-03, WP-04

### WP-06 — README com o Orca primeiro
- Lane: planejado
- Dono: Builder
- Possui: README.md
- Fora de escopo: tests/aceite/**, skills/**
- Objetivo: README apresenta o Orca primeiro, o Maestri como legado ainda suportado e o subagente como reserva, com uma seção Requisitos (`orca`, `maestri`, `codex`, "Approve for me", nunca full-access, regra de execpolicy) e link para `references/orca.md`.
- Aceite: `python3 -m pytest tests/aceite/test_wp06_*.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-06`.
- Depende de: WP-05

### WP-07 — ajustes da revisão da WP-05
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/scripts/recrutar.sh, skills/sdd-karazhan/agents/git-manager.md, tests/test_recrutar.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/lib/orca.sh, skills/sdd-karazhan/scripts/worktree.sh, skills/sdd-karazhan/references/**, README.md
- Objetivo: (1) no modo Orca, o `recrutar.sh` não chama `orca worktree set` para o Architect, que trabalha no checkout do Orchestrator (D3), e avisa no stderr que o nome fica só no `equipe.md`; os outros papéis seguem nomeando o próprio worktree. (2) `agents/git-manager.md` manda usar `<SK>/scripts/worktree.sh wp` e `worktree.sh rev` (e o caminho que ele imprime) no modo Orca, e restringe o `git worktree add` em `.worktrees/` aos outros modos, dentro do limite de 250 palavras.
- Aceite: `python3 -m pytest tests/aceite/test_wp07_*.py tests/aceite/test_wp03_*.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-07`.
- Depende de: WP-05
- Origem: decisão do usuário em 2026-12-09, depois de o Reviewer Codex confirmar os dois pontos na revisão da WP-05.
