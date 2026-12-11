. "$(dirname "$0")/lib.sh"; SK=$PWD/skills/sdd-karazhan
H=$SK/hooks/stop-guard.sh
R=$(fixture_repo padrao); cd "$R"
git branch feat/x
git worktree add -q -b feat/x-WP-01 "$TMP/wt" feat/x
W=$TMP/wt
papel() { printf 'role=%s\nwp=WP-01\npaths=%s\naceite=tests/aceite/**\n' "$1" "${2:-pkg/coleta.py}" > "$(git -C "$W" rev-parse --absolute-git-dir)/sdd-role"; }
para() { jq -nc --arg c "$W" --argjson a "${1:-false}" '{hook_event_name:"Stop",cwd:$c,stop_hook_active:$a}' | bash "$H"; }

# sem papel: quieto
echo x > "$W/solto.txt"
assert_eq "" "$(para)" "sem papel"

# bld: fora dos paths bloqueia; dentro, artefato e .claude ficam quietos
papel bld
assert_eq "block" "$(para | jq -r .decision)" "bld fora"
assert_contains "$(para | jq -r .reason)" "sdd-karazhan: fora dos paths da WP-01: solto.txt" "motivo bld"
assert_eq "" "$(para true)" "stop_hook_active deixa parar"
rm "$W/solto.txt"
echo "# y" >> "$W/pkg/coleta.py"; mkdir -p "$W/.claude" "$W/pkg/__pycache__"
: > "$W/.claude/x.json"; : > "$W/pkg/__pycache__/a.pyc"
assert_eq "" "$(para)" "só dentro dos paths"

# já commitado desde feat/x aparece
echo "# z" >> "$W/pkg/envio.py"; git -C "$W" commit -qam fora
assert_contains "$(para | jq -r .reason)" "pkg/envio.py" "commitado desde feat/x"

# rev: qualquer arquivo bloqueia
papel rev
assert_contains "$(para | jq -r .reason)" "o Reviewer não deixa arquivo no worktree: pkg/coleta.py" "rev sujo"

# novo <dir> <branch>: worktree limpo a partir de feat/x, papel bld com paths=pkg/**
novo() { git worktree add -q -b "$2" "$1" feat/x; W=$1; papel bld 'pkg/**'; }

# nome com quebra de linha: um registro só, barrado e contado certo
novo "$TMP/nl" feat/x-WP-02
mkdir "$W/"$'\nxxxpkg' "$W/outside"; : > "$W/"$'\nxxxpkg/allowed'; : > "$W/"$'outside/name\nnext'
RS=$(para | jq -r .reason)
assert_contains "$RS" "WP-01: "$'\nxxxpkg/allowed, outside/name\nnext. ' "nomes com quebra de linha inteiros"

# já commitado, dentro dos paths, com aspas e espaços no nome: quieto
novo "$TMP/aspas" feat/x-WP-03
: > "$W/pkg/committed \" with spaces"; git -C "$W" add -A; git -C "$W" commit -qm aspas
assert_eq "" "$(para)" "nome com aspas dentro dos paths"

# cwd com barra invertida literal no nome: o papel é achado
novo "$TMP/repo \\ literal" feat/x-WP-04
: > "$W/lib.txt"
assert_contains "$(para | jq -r .reason)" "lib.txt" "cwd com barra invertida"

# tag com o nome da base e da branch da WP: o commitado fora aparece
novo "$TMP/tag" feat/x-WP-05
mkdir "$W/outside"; : > "$W/outside/new"; git -C "$W" add -A; git -C "$W" commit -qm fora
git tag feat/x; git tag feat/x-WP-05
assert_contains "$(para | jq -r .reason)" "outside/new" "tag de mesmo nome da branch"

# hooks.json: Stop e SubagentStop sem onFailure; guardas com onFailure block
assert_exit 0 jq -e '[.hooks.PreToolUse[].hooks[] | select(.onFailure == "block" and .timeout == 10)] | length == 2' "$PWD_PLUGIN/hooks/hooks.json"
assert_exit 0 jq -e '[.hooks.Stop[], .hooks.SubagentStop[] | .hooks[] | select((.command | contains("stop-guard.sh")) and (has("onFailure") | not))] | length == 2' "$PWD_PLUGIN/hooks/hooks.json"
echo "ok"
