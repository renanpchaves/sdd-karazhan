. "$(dirname "$0")/lib.sh"; SK=$PWD/skills/sdd-karazhan
H=$SK/hooks/stop-guard.sh
R=$(fixture_repo padrao); cd "$R"
git branch feat/x
git worktree add -q -b feat/x-WP-01 "$TMP/wt" feat/x
W=$TMP/wt
papel() { printf 'role=%s\nwp=WP-01\npaths=pkg/coleta.py\naceite=tests/aceite/**\n' "$1" > "$(git -C "$W" rev-parse --absolute-git-dir)/sdd-role"; }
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

# hooks.json: Stop e SubagentStop sem onFailure; guardas com onFailure block
assert_exit 0 jq -e '[.hooks.PreToolUse[].hooks[] | select(.onFailure == "block" and .timeout == 10)] | length == 2' "$PWD_PLUGIN/hooks/hooks.json"
assert_exit 0 jq -e '[.hooks.Stop[], .hooks.SubagentStop[] | .hooks[] | select((.command | contains("stop-guard.sh")) and (has("onFailure") | not))] | length == 2' "$PWD_PLUGIN/hooks/hooks.json"
echo "ok"
