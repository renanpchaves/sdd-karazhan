. "$(dirname "$0")/lib.sh"; SK=$PWD/skills/sdd-karazhan; N=$SK/scripts/nota.sh
# Link estável da skill dentro do $TMP (lib.sh já exporta SDD_SK_LINK para lá).
mkdir -p "$(dirname "$SDD_SK_LINK")"; ln -s "$SK" "$SDD_SK_LINK"
R="$TMP/repo"; d="$R/.claude/specs/current/007-filtro"; mkdir -p "$d"; cd "$R"
T="$d/tasks.md"; S="$d/spec.md"
cat > "$T" <<'EOS'
# Tasks

<!--
### WP-01 — <título>
- Possui: <exemplo>
-->

### WP-01 — filtro
- Possui: pkg/a.py


### WP-010 — prefixo
- Possui: pkg/dez.py
## Fim
EOS
cat > "$S" <<'EOS'
# Spec
## WP-010 — prefixo
- dez
## WP-01 — filtro
- Objetivo: filtrar.
### Interno
- continua

## WP-02 — outra
EOS

esperado="Orchestrator: Orq · Git Manager: Git #2
### WP-01 — filtro
- Possui: pkg/a.py
Spec: $S, seção \"## WP-01 — filtro\"
## WP-01 — filtro
- Objetivo: filtrar.
### Interno
- continua
Bloqueios: $R/.claude/specs/bloqueios.md
Decisões: $R/.claude/specs/decisoes.md
wp-check: $SDD_SK_LINK/scripts/wp-check.sh WP-01 --tasks $T
Base: feat/007-filtro"
assert_eq "$esperado" "$(bash $N builder WP-01 --tasks "$T" --orch Orq --git 'Git #2')" "nota do builder"
assert_eq "$esperado" "$(bash $N builder WP-01 --tasks .claude/specs/current/007-filtro/tasks.md --orch Orq --git 'Git #2')" "tasks relativo"

rev="$(bash $N reviewer WP-01 --tasks "$T" --orch Orq --git G)"
assert_contains "$rev" "wp-check: $SDD_SK_LINK/scripts/wp-check.sh WP-01 --tasks $T --regressao" "reviewer com --regressao"
case "$rev" in *Decisões*) fail "reviewer sem Decisões" ;; esac

dez="$(bash $N builder WP-010 --tasks "$T" --orch O --git G)"
assert_contains "$dez" "- dez" "WP-010 pega a própria seção"
case "$dez" in *filtrar*|*"## Fim"*) fail "WP-010 vazou" ;; esac

pouso="$(bash $N pouso WP-01 --tasks "$T" --orch O --git G)"
assert_eq "Orchestrator: O · Git Manager: G
WP: andar (pouso)
Spec: $S
Bloqueios: $R/.claude/specs/bloqueios.md
wp-check: $SDD_SK_LINK/scripts/wp-check.sh WP-01 --tasks $T --tudo
Critério: aprovar = aceite: ok com --tudo e testes: ok; diff vazio esperado
Base: feat/007-filtro" "$pouso" "nota do pouso"

# Falhas: exit 2, stdout vazio
f2() { local out rc=0; out="$(bash $N "$@" 2>/dev/null)" || rc=$?; assert_eq 2 "$rc" "exit 2: $*"; assert_eq "" "$out" "stdout vazio: $*"; }
f2 builder WP-09 --tasks "$T" --orch O --git G
f2 pouso WP-09 --tasks "$T" --orch O --git G
f2 builder WP-02 --tasks "$T" --orch O --git G
f2 architect WP-01 --tasks "$T" --orch O --git G
f2 builder --tasks "$T" --orch O --git G
f2 builder WP-01 --orch O --git G
f2 builder WP-01 --tasks "$T" --git G
f2 builder WP-01 --tasks "$T" --orch O
f2 builder WP-01 --tasks /nao/existe/tasks.md --orch O --git G
f2
SDD_SK_LINK="$TMP/nao-existe" f2 builder WP-01 --tasks "$T" --orch O --git G
mv "$S" "$S.x"; f2 builder WP-01 --tasks "$T" --orch O --git G; mv "$S.x" "$S"

assert_exit 0 bash $N --help
assert_contains "$(bash $N --help)" "uso:" "help"
exit 0
