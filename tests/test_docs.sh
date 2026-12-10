. "$(dirname "$0")/lib.sh"; SK=skills/sdd-karazhan
for f in orchestrator architect recon builder reviewer uiux-reviewer git-manager; do
  [ -f $SK/agents/$f.md ] || fail "falta $f"
  grep -q '^## Retorno' $SK/agents/$f.md || fail "$f sem Retorno"
done
grep -q 'Codex' $SK/agents/reviewer.md || fail "reviewer sem Codex"
grep -q 'SDD_GIT_MANAGER' $SK/agents/git-manager.md || fail "git-manager sem variável"
for f in ciclo recrutamento guardrails painel; do [ -f $SK/references/$f.md ] || fail "falta ref $f"; done
grep -qE 'hooks? de ferramenta|workspace-write' $SK/references/guardrails.md || fail "guardrails sem veredito Codex"
grep -q 'dry-run' $SK/mapa-padrao.md || fail "mapa-padrao sem dry-run"
[ -f $SK/SKILL.md ] || fail "falta SKILL.md"
grep -q '^name: sdd-karazhan' $SK/SKILL.md || fail "frontmatter"
grep -qi 'maestri' $SK/SKILL.md || fail "gatilho"
C=$SK/references/convocacao.md
[ -f $C ] || fail "falta ref convocacao"
[ "$(wc -w < $C)" -le 1200 ] || fail "convocacao.md > 1200 palavras"
[ "$(wc -w < $SK/references/recrutamento.md)" -le 2600 ] || fail "recrutamento.md > 2600 palavras"
for p in Orchestrator Architect Recon Builder Reviewer 'Git Manager' 'Nível 0' 'projeto novo' 'caracterização'; do
  grep -q "$p" $C || fail "convocacao.md sem '$p'"
done
! grep -rq 'convocar\.sh' skills README.md || fail "sobrou menção a convocar.sh"
for p in correção requisito observações; do grep -q "$p" $SK/agents/reviewer.md || fail "reviewer.md sem '$p'"; done
for p in lição mergeável; do grep -q "$p" $SK/references/ciclo.md || fail "ciclo.md sem '$p'"; done
grep -q 'lição' $C || fail "convocacao.md sem 'lição'"
grep -q 'plutil' $SK/mapa-padrao.md || fail "mapa-padrao sem plutil"
! grep -rq 'checkpoint da spec (passo 5)' $SK || fail "checkpoint da spec é o passo 3"
grep -q 'pelo Reviewer' $SK/agents/git-manager.md || fail "git-manager sem 'pelo Reviewer'"
! grep -q 'Mínimo é 3 terminais' README.md || fail "README ainda diz 3 terminais"
# v0.1.1: nome = personagem, badge = papel; tudo do agente vai na nota tasks-<Nome>
for f in $SK/agents/*.md; do
  ! grep -qE '<(WP|PATHS|NOTA|ORCH|GIT)>' $f || fail "$f ainda tem placeholder de agente"
done
! grep -rqE 'eng-grom|rev-uther|arch-ysera|git-gazlowe|orch-antonidas' skills README.md || fail "sobrou nome no formato antigo"
# papel Engineer vira Builder (chave bld)
[ -f $SK/agents/builder.md ] || fail "falta agents/builder.md"
[ ! -e $SK/agents/engineer.md ] || fail "agents/engineer.md deveria ter virado builder.md"
! grep -rniE 'engineer' skills README.md .claude-plugin | grep -v 'references/maestri.md' | grep -q . || fail "sobrou Engineer fora da linha de compat do maestri.md"
[ "$(grep -ci 'engineer' $SK/references/maestri.md)" -le 1 ] || fail "maestri.md cita Engineer em mais de uma linha"
! grep -rw 'eng' --include='*.md' skills README.md | grep -v 'role=eng' | grep -q . || fail "sobrou a chave eng na prosa (agora bld)"
! grep -rqE 'pick-name\.sh eng|guard-install\.sh .* eng( |$)' skills README.md || fail "sobrou comando com eng"
grep -q 'arrange' $SK/agents/orchestrator.md || grep -q 'arrange' $SK/references/ciclo.md || fail "nem orchestrator.md nem ciclo.md citam arrange"
! grep -rqiE 'renomeie o terminal|renomear o próprio terminal|não renomeia o próprio terminal' skills README.md || fail "ainda pede ao usuário para renomear o terminal"
grep -q 'role delete' README.md || fail "README sem role delete"
! grep -rq 'eng_max' skills README.md --exclude=inventario.sh || fail "sobrou eng_max fora do compat do inventario.sh"
grep -q 'bld_max' $SK/config.json || fail "config.json sem bld_max"
# v0.1.2: worktrees dentro do repo, em .worktrees/; nada de pastas irmãs
for p in '.worktrees/WP-NN'; do
  grep -qF -- "$p" $SK/references/ciclo.md || fail "ciclo.md sem '$p'"
done
! grep -rnE '<repo>-(WP|rev)' skills README.md | grep -v 'references/ciclo.md:.*Migração' | grep -q . || fail "sobrou worktree irmão (<repo>-WP/-rev) fora da nota de migração"
[ "$(grep -c '^- Migração' $SK/references/ciclo.md)" -eq 1 ] || fail "ciclo.md sem a nota de migração"
# v0.1.2: arquivos versionados com papel, não personagem (nomes só em equipe.md, que é local)
! grep -rqE 'Dono: *(Grom|Uther|Ysera|Gazlowe|Antonidas|Jaina|<Nome>)' skills README.md || fail "Dono com nome de personagem"
! grep -rqE '## [0-9<][^`]* · (Grom|Uther|Ysera|Gazlowe|Antonidas|Jaina|<orch>) · (decisão|lição|Reviewer)' skills README.md || fail "decisoes.md com nome de personagem como autor"
grep -qF 'Dono:' $SK/references/ciclo.md && grep -qE 'Dono:.*papel|papel.*Dono' $SK/references/ciclo.md || fail "ciclo.md sem Dono = papel"
grep -qF '.claude/specs/.gitignore' $SK/references/ciclo.md || fail "ciclo.md sem .claude/specs/.gitignore"
# base do wp-check: feat/<slug>, senão a branch da WP, senão main avisado; Orchestrator não roda wp-check; worktree sem setup.sh é bloqueio
grep -q 'branch da WP' $SK/references/ciclo.md || fail "ciclo.md sem a base pela branch da WP"
grep -q 'branch da WP' $SK/references/guardrails.md || fail "guardrails.md sem a base pela branch da WP"
grep -q 'wp-check' $SK/agents/orchestrator.md || fail "orchestrator.md não proíbe rodar wp-check"
grep -qF 'sem `setup.sh`' $SK/agents/git-manager.md || fail "git-manager.md sem a regra de setup.sh ausente"
grep -qF 'tasks-<Nome>' $SK/agents/orchestrator.md || fail "orchestrator.md sem a nota na dispensa"
# v0.2.0 (003): Orca primeiro, Maestri legado, subagente reserva; Git Manager subagente em todo tamanho
grep -q 'sdd_modo' $SK/SKILL.md || fail "SKILL.md sem sdd_modo"
R=$SK/references/recrutamento.md
grep -q 'Carregue no passo 1' $R || fail "recrutamento.md deve ser carregado também no passo 1"
grep -q '^## Modo Orca$' $R || fail "recrutamento.md sem a seção Modo Orca"
grep -q 'worker-start' $R || fail "recrutamento.md sem worker-start"
! grep -nE '^orca orchestration worker-start.*--display-name' $R | grep -q . || fail "worker-start não leva --display-name (o nome vai por orca worktree set)"
grep -qF -- '--display-name "Grom · Builder"' $R || fail "recrutamento.md sem o nome pelo orca worktree set"
grep -qE '^\| Grande \|.*\| subagente \| o usuário aprova \|$' $C || fail "convocacao.md: Git Manager da Grande não é subagente"
for p in worktree.sh delegar.sh run-create; do grep -qF "$p" $SK/references/ciclo.md || fail "ciclo.md sem '$p'"; done
grep -qF 'orca worktree set --worktree current --comment' $SK/references/painel.md || fail "painel.md sem o comentário do Orca"
# v0.3.0 (004): UIUX Reviewer, role novo; convocacao.md aponta para revisao-ui.md
U=$SK/agents/uiux-reviewer.md
for p in B1 principios-ui.md 'observações' 'references/orca.md'; do grep -qF "$p" $U || fail "uiux-reviewer.md sem '$p'"; done
grep -qF 'revisao-ui.md' $C || fail "convocacao.md sem revisao-ui.md"
grep -qE '^\| UIUX Reviewer \| `ui` \|' $SK/SKILL.md || fail "SKILL.md sem o UIUX Reviewer na tabela"
for p in 'orca worktree rm' 'merge-base --is-ancestor' 'branch -D' 'worktree.sh ui'; do
  grep -qF -- "$p" $SK/agents/git-manager.md || fail "git-manager.md sem '$p'"
done
! grep 'Sem autorização' $SK/agents/git-manager.md | grep -qE 'branch -D|worktree remove' || fail "git-manager.md ainda pede ok para limpar a WP"
