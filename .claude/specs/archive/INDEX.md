# Arquivo de specs

| Feature | Domínio | Fechada em | Resumo |
|---|---|---|---|
| [001-guarda-bash](hooks/001-guarda-bash/spec.md) | hooks | 2026-11-16 | Hook `bash-guard.sh` (PreToolUse Bash) barra escrita pelo shell fora dos paths da WP, em tests/aceite e no .sdd-role; limites documentados em guardrails.md; plugin 0.1.3. 1 WP, 2 devoluções do Reviewer |
| [002-licoes-em-script](maestri/002-licoes-em-script/spec.md) | maestri | 2026-12-08 | Lições do Maestri em script: link estável da raiz da skill (`SDD_SK_LINK`), `nota.sh` com a spec literal, `recrutar.sh` e `espera.sh` com tabela de telas medidas no config.json; prosa e migração dos roles; plugin 0.1.4. 4 WPs, 7 devoluções do Reviewer, 2 trocas de Builder |
| [003-orca](orca/003-orca/spec.md) | orca | 2026-12-09 | Orca como modo principal, Maestri legado e subagente de reserva: detecção do modo, worktrees pelo `orca worktree create`, `recrutar.sh` e `delegar.sh` no Orca com nome por `orca worktree set`, roles e `references/orca.md`, Git Manager subagente nos três modos, README com o Orca primeiro; plugin 0.2.0. 7 WPs, 7 devoluções do Reviewer, nenhuma troca de Builder |
| [004-revisor-ui](revisao/004-revisor-ui/spec.md) | revisao | 2026-12-10 | Papel UIUX Reviewer (Claude tier capaz, nunca Codex) depois do Reviewer de código, convocado só quando o `toca-ui.sh` diz `ui: sim`; pool, guarda e nota `ui`, `worktree.sh ui`, `recrutar.sh uiux-reviewer` no Orca, `principios-ui.md` e `revisao-ui.md`; limpeza do worktree e da branch da WP depois do pouso; plugin 0.3.0. 5 WPs, 7 devoluções do Reviewer |
