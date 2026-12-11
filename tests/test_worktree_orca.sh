. "$(dirname "$0")/lib.sh"; SK=$PWD/skills/sdd-karazhan
# worktree.sh (spec 003, D4): worktrees do Orca no modo orca e .worktrees/ nos outros modos.
WT="$SK/scripts/worktree.sh"

# orca falso próprio, na frente do de lib.sh: grava as chamadas e cria um worktree git de verdade.
# $ORCA_RESP força a resposta do worktree create (com $ORCA_RC); $ORCA_DORME simula orca travado.
mkdir -p "$TMP/orca-wt" "$TMP/ws"
cat > "$TMP/orca-wt/orca" <<'ORCA'
#!/bin/bash
printf '%s\n' "$*" >> "$TMP/orca-chamadas"
[ -n "${ORCA_DORME:-}" ] && sleep "$ORCA_DORME"
if [ -n "${ORCA_RESP+x}" ]; then printf '%s' "$ORCA_RESP"; echo "detalhe no stderr" >&2; exit "${ORCA_RC:-0}"; fi
[ "$1 $2" = "worktree create" ] || exit 0
while [ $# -gt 0 ]; do
  case "$1" in --name) n="$2"; shift ;; --branch) b="$2"; shift ;; --base-branch) base="$2"; shift ;; esac
  shift
done
git worktree add -q -b "$b" "$TMP/ws/$n" "$base" >&2 || exit 1
printf '{"ok":true,"result":{"worktree":{"path":"%s"}}}\n' "$TMP/ws/$n"
ORCA
chmod +x "$TMP/orca-wt/orca"
PATH="$TMP/orca-wt:$PATH"
chamadas() { cat "$TMP/orca-chamadas" 2>/dev/null || true; }
linha1() { printf '%s\n' "$1" | head -n 1; }
papel() { cat "$(git -C "$1" rev-parse --absolute-git-dir)/sdd-role"; }  # spec 005, D1: papel no diretório git

R=$(fixture_repo padrao); cd "$R"
printf '#!/bin/sh\necho setup >> .setup-rodou\n' > setup.sh
git add -A; git commit -qm setup; git branch feat/001-x
repo=$(basename "$R")

# --help e argumentos inválidos: exit 2, sem orca e sem worktree
out=$(bash "$WT" --help); assert_contains "$out" "uso:" "--help"
for args in "" "xx 001-x" "wp 001-x" "wp 001-x WP-01" "wp 001-x WP-01 --paths" "wp 001-x WP-1x --paths a" \
  "wp 1-x WP-01 --paths a" "wp 001-x WP-01 --paths a --extra" "wp 001-x WP-01 --outro a" "rev" "rev 001-x WP-01" \
  "ui" "ui 001-x WP-01" "ui 001-x --paths a"; do
  # shellcheck disable=SC2086
  SDD_MODO=orca assert_exit 2 bash "$WT" $args
done
SDD_MODO=orca assert_exit 2 bash "$WT" wp 001-x WP-01 --paths ""
SDD_MODO=orca assert_exit 2 bash "$WT" wp 002-nao-existe WP-01 --paths a
assert_eq "" "$(chamadas)" "argumento inválido não chama o orca"
assert_eq 1 "$(git worktree list | wc -l | tr -d ' ')" "argumento inválido não cria worktree"

# modo orca, WP: argv da convenção, caminho na 1ª linha, guarda bld e setup.sh
out=$(SDD_MODO=orca bash "$WT" wp 001-x WP-01 --paths "pkg/coleta.py,pkg/b/**" 2>/dev/null)
P="$TMP/ws/$repo-001-x-WP-01"
assert_eq "$P" "$(linha1 "$out")" "caminho na primeira linha"
assert_eq 1 "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" "stdout só com o caminho"
c=$(chamadas)
assert_contains "$c" "worktree create --name $repo-001-x-WP-01 --branch feat/001-x-WP-01 --base-branch feat/001-x" "argv"
assert_contains "$c" "--parent-worktree active --setup skip --environment local --json" "argv (resto)"
assert_eq "feat/001-x-WP-01" "$(git -C "$P" branch --show-current)" "branch da WP"
assert_contains "$(papel "$P")" "role=bld" "papel bld"
assert_contains "$(papel "$P")" "paths=pkg/coleta.py,pkg/b/**" "papel paths"
assert_eq setup "$(cat "$P/.setup-rodou")" "setup.sh rodou uma vez no worktree"
[ ! -e "$R/.setup-rodou" ] || fail "setup.sh rodou no principal"

# modo orca, rev: rodado de dentro de outro worktree, o nome usa a pasta do checkout principal
: > "$TMP/orca-chamadas"
out=$(cd "$P" && SDD_MODO=orca bash "$WT" rev 001-x 2>/dev/null)
PR="$TMP/ws/$repo-001-x-rev"
assert_eq "$PR" "$(linha1 "$out")" "caminho do rev"
assert_contains "$(chamadas)" "--name $repo-001-x-rev --branch feat/001-x-rev --base-branch feat/001-x" "argv do rev"
git -C "$PR" symbolic-ref -q HEAD >/dev/null && fail "rev deveria terminar desanexado"
assert_eq "$(git rev-parse feat/001-x)" "$(git -C "$PR" rev-parse HEAD)" "rev em feat/001-x"
assert_contains "$(papel "$PR")" "role=rev" "papel rev"
[ -f "$PR/.setup-rodou" ] || fail "setup.sh não rodou no rev"

# modo orca, ui (spec 004, D2): a forma do rev, com o sufixo ui e role=ui
: > "$TMP/orca-chamadas"
out=$(SDD_MODO=orca bash "$WT" ui 001-x 2>/dev/null)
PU="$TMP/ws/$repo-001-x-ui"
assert_eq "$PU" "$(linha1 "$out")" "caminho do ui"
assert_contains "$(chamadas)" "--name $repo-001-x-ui --branch feat/001-x-ui --base-branch feat/001-x" "argv do ui"
git -C "$PU" symbolic-ref -q HEAD >/dev/null && fail "ui deveria terminar desanexado"
assert_eq "$(git rev-parse feat/001-x)" "$(git -C "$PU" rev-parse HEAD)" "ui em feat/001-x"
assert_contains "$(papel "$PU")" "role=ui" "papel ui"
[ -f "$PU/.setup-rodou" ] || fail "setup.sh não rodou no ui"

# falhas do orca: exit 3 com a saída no stderr
git branch feat/002-y
: > "$TMP/orca-chamadas"
err=$(ORCA_RESP="erro do orca: x" ORCA_RC=1 SDD_MODO=orca bash "$WT" wp 002-y WP-01 --paths a 2>&1 >/dev/null) && fail "orca rc 1 deveria falhar"
assert_contains "$err" "erro do orca: x" "saída do orca no stderr"
assert_contains "$err" "detalhe no stderr" "stderr do orca no stderr"
ORCA_RESP='{"ok":false,"error":{"message":"nao deu"}}' SDD_MODO=orca assert_exit 3 bash "$WT" wp 002-y WP-01 --paths a
err=$(ORCA_RESP='{"ok":false,"error":{"message":"nao deu"}}' SDD_MODO=orca bash "$WT" wp 002-y WP-01 --paths a 2>&1 >/dev/null || true)
assert_contains "$err" "nao deu" "ok:false vai para o stderr"
# dois objetos, o primeiro ok:false e o segundo ok:true com caminho que existe: exit 3, nada impresso
dois='{"ok":false,"error":{"message":"primeiro falhou"}}
{"ok":true,"result":{"worktree":{"path":"'"$TMP"'"}}}'
rc=0; out=$(ORCA_RESP="$dois" SDD_MODO=orca bash "$WT" wp 002-y WP-01 --paths a 2>"$TMP/err-dois") || rc=$?
assert_eq 3 "$rc" "dois objetos JSON saem 3"
assert_eq "" "$out" "dois objetos JSON não imprimem caminho"
assert_contains "$(cat "$TMP/err-dois")" "primeiro falhou" "dois objetos: saída do orca no stderr"
[ ! -e "$TMP/.sdd-role" ] && ! papel "$TMP" >/dev/null 2>&1 || fail "dois objetos: guarda instalada no caminho do segundo objeto"
ORCA_RESP='{"ok":true,"result":{"worktree":{"path":"'"$TMP"'"}}} {"ok":true}' SDD_MODO=orca assert_exit 3 bash "$WT" wp 002-y WP-01 --paths a
ORCA_RESP='' SDD_MODO=orca assert_exit 3 bash "$WT" wp 002-y WP-01 --paths a
ORCA_RESP='não é json' SDD_MODO=orca assert_exit 3 bash "$WT" wp 002-y WP-01 --paths a
ORCA_RESP='{"ok":true,"result":{}}' SDD_MODO=orca assert_exit 3 bash "$WT" wp 002-y WP-01 --paths a
ORCA_RESP='{"ok":true,"result":{"worktree":{"path":"/nao/existe"}}}' SDD_MODO=orca assert_exit 3 bash "$WT" wp 002-y WP-01 --paths a
ini=$(date +%s)
err=$(ORCA_DORME=5 SDD_ORCA_PRAZO_LONGO=1 SDD_MODO=orca bash "$WT" wp 002-y WP-01 --paths a 2>&1 >/dev/null) && fail "orca travado deveria falhar"
[ $(($(date +%s) - ini)) -lt 4 ] || fail "prazo do orca não valeu"
assert_contains "$err" "sem resposta em 1s" "mensagem do prazo"
[ ! -e "$TMP/ws/$repo-002-y-WP-01" ] || fail "falha do orca não deveria deixar worktree"

# setup.sh que falha: exit 4, caminho impresso; sem setup.sh: segue com aviso
git checkout -q feat/002-y
printf '#!/bin/sh\nexit 7\n' > setup.sh; git commit -qam "setup quebrado"
git checkout -q main
rc=0; out=$(SDD_MODO=orca bash "$WT" wp 002-y WP-01 --paths a 2>/dev/null) || rc=$?
assert_eq 4 "$rc" "setup.sh falhou sai 4"
assert_eq "$TMP/ws/$repo-002-y-WP-01" "$(linha1 "$out")" "caminho impresso mesmo com setup falho"
git branch feat/003-z "$(git commit-tree -m vazio "$(git mktree </dev/null)")"
err=$(SDD_MODO=orca bash "$WT" rev 003-z 2>&1 >/dev/null)
assert_contains "$err" "sem setup.sh" "aviso sem setup.sh"

# modos maestri e subagente: .worktrees/ do principal, sem chamar o orca
for modo in maestri subagente; do
  R2=$(fixture_repo padrao); cd "$R2"
  printf '#!/bin/sh\ntouch .setup-rodou\n' > setup.sh
  git add -A; git commit -qm setup; git branch feat/001-x
  : > "$TMP/orca-chamadas"
  out=$(SDD_MODO=$modo bash "$WT" wp 001-x WP-02 --paths pkg/a.py 2>/dev/null)
  assert_eq "$R2/.worktrees/WP-02" "$(linha1 "$out")" "$modo: caminho da WP"
  assert_eq "feat/001-x-WP-02" "$(git -C "$R2/.worktrees/WP-02" branch --show-current)" "$modo: branch"
  [ -f "$R2/.worktrees/WP-02/.setup-rodou" ] || fail "$modo: setup.sh não rodou"
  out=$(cd "$R2/.worktrees/WP-02" && SDD_MODO=$modo bash "$WT" rev 001-x 2>/dev/null)
  assert_eq "$(cd "$R2" && pwd -P)/.worktrees/rev" "$(cd "$(linha1 "$out")" && pwd -P)" "$modo: rev no principal, rodado de dentro do worktree"
  git -C "$R2/.worktrees/rev" symbolic-ref -q HEAD >/dev/null && fail "$modo: rev deveria terminar desanexado"
  assert_contains "$(papel "$R2/.worktrees/rev")" "role=rev" "$modo: papel rev"
  out=$(SDD_MODO=$modo bash "$WT" ui 001-x 2>/dev/null)
  assert_eq "$(cd "$R2" && pwd -P)/.worktrees/ui" "$(cd "$(linha1 "$out")" && pwd -P)" "$modo: caminho do ui"
  git -C "$R2/.worktrees/ui" symbolic-ref -q HEAD >/dev/null && fail "$modo: ui deveria terminar desanexado"
  assert_contains "$(papel "$R2/.worktrees/ui")" "role=ui" "$modo: papel ui"
  [ -f "$R2/.worktrees/ui/.setup-rodou" ] || fail "$modo: setup.sh não rodou no ui"
  assert_eq "" "$(git status --porcelain)" "$modo: principal limpo (.worktrees/ no exclude)"
  SDD_MODO=$modo assert_exit 3 bash "$WT" wp 001-x WP-02 --paths pkg/a.py
  assert_eq "" "$(chamadas)" "$modo: não chama o orca"
done
echo ok
