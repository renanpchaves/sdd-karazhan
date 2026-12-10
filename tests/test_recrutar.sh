#!/usr/bin/env bash
# recrutar.sh com um maestri falso no começo do PATH (o real nunca roda).
. "$(dirname "$0")/lib.sh"
SK="$PWD_PLUGIN/skills/sdd-karazhan"
RECRUTAR="$SK/scripts/recrutar.sh"

# maestri falso: registra cada chamada (uma linha, argumentos separados por |) em $FAKE/calls;
# recruit.err vai para o stderr do recruit; check devolve $FAKE/telas/NNN, um por chamada, repetindo o último; rc.<sub> força o código de saída.
mkdir -p "$TMP/bin"
cat > "$TMP/bin/maestri" <<'EOF'
#!/bin/bash
d="$FAKE_DIR"
(IFS='|'; printf '%s\n' "$*") >> "$d/calls"
case "$1" in
  check)
    k=$(cat "$d/nchecks" 2>/dev/null || echo 0); k=$((k + 1)); echo "$k" > "$d/nchecks"
    total=$(ls "$d/telas" | wc -l | tr -d ' ')
    [ "$k" -le "$total" ] || k="$total"
    cat "$d/telas/$(printf '%03d' "$k")"
    ;;
  recruit)
    if [ -f "$d/recruit.out" ]; then cat "$d/recruit.out"; else echo "Recruited $2"; fi
    if [ -f "$d/recruit.err" ]; then cat "$d/recruit.err" >&2; fi
    ;;
esac
if [ -f "$d/rc.$1" ]; then exit "$(cat "$d/rc.$1")"; fi
exit 0
EOF
chmod +x "$TMP/bin/maestri"
export PATH="$TMP/bin:$PATH"

PRONTO=$'› \n\n  ← for agents · ? for shortcuts'
OCUPADO=$'✻ Pensando…\n⏵⏵ auto mode on (shift+tab to cycle) · esc to interrupt'
TRUST=$'Do you trust the files in this folder?\n  1. Yes, proceed\n❯ 2. No, exit'
DESCONHECIDA=$'Choose the text style\nMARCA-X'

REPO="$(fixture_repo plano)"
NOTA="$TMP/nota.txt"
printf 'linha 1\nlinha 2\n\n' > "$NOTA"
N=0

novo() { # <telas...>: zera o falso e grava as telas
  N=$((N + 1))
  FAKE_DIR="$TMP/fake$N"
  export FAKE_DIR
  mkdir -p "$FAKE_DIR/telas"
  : > "$FAKE_DIR/calls"
  local i=0 t
  for t in "$@"; do
    i=$((i + 1))
    printf '%s\n' "$t" > "$FAKE_DIR/telas/$(printf '%03d' "$i")"
  done
}

roda() { # <args...>: OUT, ERR e RC do recrutar.sh
  RC=0
  OUT="$(bash "$RECRUTAR" "$@" 2>"$TMP/err")" || RC=$?
  ERR="$(cat "$TMP/err")"
}

padrao() { roda Builder Grom --preset cc --dir "$REPO" --nota "$NOTA" --timeout "${1:-3}" --intervalo 0.05; }

# --help sai 0 sem maestri
novo "$PRONTO"
roda --help
assert_eq 0 "$RC" "--help"
assert_contains "$OUT" "uso:" "--help imprime uso"
assert_eq "" "$(cat "$FAKE_DIR/calls")" "--help não chama o maestri"

# caminho feliz: ordem, nota, ícone, exclude
novo "$PRONTO"
padrao
assert_eq 0 "$RC" "ocioso sai 0"
assert_eq "Grom" "$OUT" "nome final no stdout"
calls="$(cat "$FAKE_DIR/calls")"
assert_eq "recruit|Grom|--preset|cc|--role|Builder|--dir|$REPO|--icon|hammer|--color|orange" \
  "$(sed -n 1p "$FAKE_DIR/calls")" "recruit com role, ícone e cor"
assert_eq "note|create|--name|tasks-Grom|linha 1
linha 2" "$(sed -n 2,3p "$FAKE_DIR/calls")" "nota com o conteúdo sem quebras finais"
assert_eq "connect|Grom|tasks-Grom" "$(sed -n 4p "$FAKE_DIR/calls")" "connect depois da nota"
assert_eq "check|Grom" "$(sed -n 5p "$FAKE_DIR/calls")" "check depois do connect"
padrao
assert_eq 1 "$(grep -cxF '.maestri/' "$REPO/.git/info/exclude")" ".maestri/ uma vez no exclude"

# nome final com #2
novo "$PRONTO"
echo 'Recruited "Grom #2" (name was taken)' > "$FAKE_DIR/recruit.out"
padrao
assert_eq 0 "$RC" "nome #2 sai 0"
assert_eq "Grom #2" "$OUT" "nome final #2"
assert_contains "$(cat "$FAKE_DIR/calls")" "connect|Grom #2|tasks-Grom #2" "connect com o nome final"

# nome final só pelo stdout: um "#n" no stderr do recruit não redireciona nota, connect e check
novo "$PRONTO"
echo 'aviso: Grom #9 já existe em outro canvas' > "$FAKE_DIR/recruit.err"
padrao
assert_eq 0 "$RC" "stderr com #n sai 0"
assert_eq "Grom" "$OUT" "nome final ignora o stderr"
assert_eq "connect|Grom|tasks-Grom" "$(grep '^connect' "$FAKE_DIR/calls")" "connect com o nome do stdout"
assert_eq 0 "$(grep -c '#9' "$FAKE_DIR/calls" || true)" "nenhuma chamada para Grom #9"

# hooks sem "Continue without trusting", com marcador de pronto: desconhecida, 4 sem tecla
HOOKS_PRONTO=$'Hooks need review\n› 1. Review hooks\n  2. Trust all and continue\nMARCA-HOOKS\n  ← for agents · ? for shortcuts'
novo "$HOOKS_PRONTO"
padrao 0.3
assert_eq 4 "$RC" "hooks parcial com pronto sai 4"
assert_eq 0 "$(grep -c '^ask' "$FAKE_DIR/calls" || true)" "hooks parcial sem tecla"
assert_contains "$ERR" "MARCA-HOOKS" "linhas do hooks parcial no stderr"

# "trust" solto numa tela pronta não vira tela parcial
novo $'o agente explicou o trust dos hooks\n  ← for agents · ? for shortcuts'
padrao
assert_eq 0 "$RC" "trust solto com pronto sai 0"

# prazo: leitura que cairia depois do timeout não declara ocioso
novo "$PRONTO"
roda Builder Grom --preset cc --dir "$REPO" --nota "$NOTA" --timeout 0.2 --intervalo 0.5
assert_eq 5 "$RC" "pronto só depois do prazo sai 5"
assert_eq 1 "$(grep -c '^check' "$FAKE_DIR/calls")" "uma leitura dentro do prazo"

# trust do Claude: uma tecla e segue
novo "$OCUPADO" "$TRUST" "$PRONTO"
padrao
assert_eq 0 "$RC" "trust tratado sai 0"
assert_eq 'ask|Grom|--raw|\e[B\n' "$(grep '^ask' "$FAKE_DIR/calls")" "trust manda seta e enter"

# tela tratada que volta: 4
novo "$TRUST"
padrao
assert_eq 4 "$RC" "trust que volta sai 4"
assert_eq 1 "$(grep -c '^ask' "$FAKE_DIR/calls")" "uma tecla só"

# desconhecida: 4 sem tecla, com as linhas
novo "$DESCONHECIDA"
padrao 0.3
assert_eq 4 "$RC" "desconhecida sai 4"
assert_eq "Grom" "$(printf '%s\n' "$OUT" | head -n 1)" "nome na primeira linha"
assert_contains "$ERR" "MARCA-X" "linhas da tela no stderr"
assert_eq 0 "$(grep -c '^ask' "$FAKE_DIR/calls" || true)" "sem tecla"

# ocupado até o timeout: 5
novo "$OCUPADO"
padrao 0.3
assert_eq 5 "$RC" "ocupado sai 5"

# argumento inválido: 2 sem maestri
novo "$PRONTO"
roda Recon Grom --preset cc --dir "$REPO" --nota "$NOTA"
assert_eq 2 "$RC" "papel inválido"
roda Builder Grom --preset cc --dir "$REPO" --nota "$NOTA" --timeout dez
assert_eq 2 "$RC" "timeout inválido"
roda Builder Grom --preset cc --dir "$TMP" --nota "$NOTA"
assert_eq 2 "$RC" "dir sem git"
roda uiux-reviewer Cenarius --preset cc --dir "$REPO" --nota "$NOTA"
assert_eq 2 "$RC" "uiux-reviewer no Maestri sai 2"
assert_contains "$ERR" "subagente" "uiux-reviewer no Maestri: diz que é subagente"
assert_eq "" "$(cat "$FAKE_DIR/calls")" "argumento inválido não chama o maestri"

# recruit que falha: 3 sem nota
novo "$PRONTO"
echo 1 > "$FAKE_DIR/rc.recruit"
echo "erro do maestri" > "$FAKE_DIR/recruit.out"
padrao
assert_eq 3 "$RC" "recruit falho sai 3"
assert_contains "$ERR" "erro do maestri" "saída do maestri no stderr"
assert_eq 1 "$(wc -l < "$FAKE_DIR/calls" | tr -d ' ')" "só o recruit"

# --- modo Orca (SDD_MODO=orca): orca e codex falsos gravam cada chamada (argumentos separados por |) ---
mkdir -p "$TMP/obin"
cat > "$TMP/obin/orca" <<'ORCA'
#!/bin/bash
d="$FAKE_DIR"
(IFS='|'; printf '%s\n' "$*") >> "$d/orca"
prev=""
for a in "$@"; do
  [ "$prev" = --spec-file ] && cp "$a" "$d/spec"
  prev="$a"
done
chave="$1_${2:-}"
[ -f "$d/out.$chave" ] && cat "$d/out.$chave"
[ -f "$d/rc.$chave" ] && exit "$(cat "$d/rc.$chave")"
exit 0
ORCA
cat > "$TMP/obin/codex" <<'CODEX'
#!/bin/bash
(IFS='|'; printf '%s\n' "$*") >> "$FAKE_DIR/codex"
cat "$FAKE_DIR/out.codex" 2>/dev/null || echo '{"matchedRules":[]}'
CODEX
chmod +x "$TMP/obin/orca" "$TMP/obin/codex"

novo_orca() {
  N=$((N + 1))
  FAKE_DIR="$TMP/fake$N"
  export FAKE_DIR
  mkdir -p "$FAKE_DIR"
  : > "$FAKE_DIR/orca"
  : > "$FAKE_DIR/codex"
  : > "$FAKE_DIR/calls"
  echo '{"ok":true,"result":{"dispatch":{"dispatchId":"ctx_1"}}}' > "$FAKE_DIR/out.orchestration_worker-start"
  echo '{"matchedRules":[],"decision":"allow"}' > "$FAKE_DIR/out.codex"
}

roda_orca() { # <args...>: roda no REPO (lê .claude/specs/karazhan.json do cwd), HOME temporário
  RC=0
  OUT="$(cd "$REPO" && PATH="$TMP/obin:$PATH" SDD_MODO=orca HOME="$TMP/home" bash "$RECRUTAR" "$@" 2>"$TMP/err")" || RC=$?
  ERR="$(cat "$TMP/err")"
}
mkdir -p "$TMP/home" "$REPO/.claude/specs"
ws() { grep '^orchestration|worker-start' "$FAKE_DIR/orca" || true; }

# Builder: claude, nome no worktree antes do worker-start, nome e dispatchId no stdout, sem maestri nem codex
novo_orca
roda_orca Builder Grom --dir "$REPO" --nota "$NOTA" --titulo "003 WP-01"
assert_eq 0 "$RC" "orca: Builder sai 0"
assert_eq "Grom
ctx_1" "$OUT" "orca: nome e dispatchId"
assert_eq "worktree|set|--worktree|path:$REPO|--display-name|Grom · Builder|--environment|local" \
  "$(sed -n 1p "$FAKE_DIR/orca")" "orca: worktree set primeiro"
assert_contains "$(ws)" "--agent|claude|--worktree|path:$REPO|--task-title|003 WP-01 Builder" "orca: argv do worker-start"
assert_contains "$(ws)" "|--environment|local|--json" "orca: environment local"
case "$(ws)" in *--display-name*|*--model*|*dangerously*) fail "orca: argv proibido no worker-start: $(ws)" ;; esac
assert_eq "" "$(cat "$FAKE_DIR/calls" "$FAKE_DIR/codex")" "orca: Builder não chama maestri nem codex"
assert_contains "$(head -n 1 "$FAKE_DIR/spec")" "# Builder" "orca: spec começa pelo role"
assert_contains "$(cat "$FAKE_DIR/spec")" "$SDD_SK_LINK/references/orca.md" "orca: <SK> trocado pelo link"
assert_contains "$(cat "$FAKE_DIR/spec")" "linha 2" "orca: nota na spec"
assert_contains "$(cat "$FAKE_DIR/spec")" "Retorno no Orca (o coordenador" "orca: bloco de retorno na spec"
case "$(cat "$FAKE_DIR/spec")" in *"<SK>"*) fail "orca: <SK> sobrou na spec" ;; esac

# Architect: usa o checkout do Orchestrator (D3); não renomeia o worktree, avisa e sobe o worker
novo_orca
roda_orca Architect Khadgar --dir "$REPO" --nota "$NOTA" --titulo "003 WP-01"
assert_eq 0 "$RC" "orca: Architect sai 0"
assert_eq "Khadgar
ctx_1" "$OUT" "orca: Architect nome e dispatchId"
assert_eq "" "$(grep '^worktree|set' "$FAKE_DIR/orca" || true)" "orca: Architect não chama worktree set"
assert_eq 1 "$(ws | wc -l | tr -d ' ')" "orca: Architect sobe um worker"
assert_contains "$ERR" "equipe.md" "orca: Architect avisa que o nome fica no equipe.md"

# uiux-reviewer (spec 004, D2): claude capaz, rótulo do config no worktree set e no --task-title
novo_orca
echo '{"orca":{"tiers":{"claude/capaz":{"model":"opus-x","effort":"high"}}}}' > "$REPO/.claude/specs/karazhan.json"
roda_orca uiux-reviewer Cenarius --dir "$REPO" --nota "$NOTA" --titulo "004 WP-01"
rm -f "$REPO/.claude/specs/karazhan.json"
assert_eq 0 "$RC" "orca: uiux-reviewer sai 0"
assert_eq "worktree|set|--worktree|path:$REPO|--display-name|Cenarius · UIUX Reviewer|--environment|local" \
  "$(sed -n 1p "$FAKE_DIR/orca")" "orca: uiux-reviewer com o rótulo no worktree set"
assert_contains "$(ws)" "--agent|claude|--worktree|path:$REPO|--task-title|004 WP-01 UIUX Reviewer" "orca: argv do uiux-reviewer"
assert_contains "$(ws)" "--model|opus-x|--effort|high" "orca: uiux-reviewer no tier claude/capaz"
case "$(ws)" in *--display-name*|*codex*) fail "orca: argv proibido no uiux-reviewer: $(ws)" ;; esac
assert_eq "" "$(cat "$FAKE_DIR/calls" "$FAKE_DIR/codex")" "orca: uiux-reviewer não chama maestri nem codex"
assert_contains "$(head -n 1 "$FAKE_DIR/spec")" "# UIUX Reviewer" "orca: spec começa pelo role do uiux-reviewer"
novo_orca
roda_orca uiux-reviewer Cenarius --dir "$REPO" --nota "$NOTA" --titulo "004 WP-01" --contingencia-claude
assert_eq 2 "$RC" "orca: contingência no uiux-reviewer sai 2"
assert_eq "" "$(cat "$FAKE_DIR/orca")" "orca: contingência no uiux-reviewer não chama o orca"

# Reviewer: codex e confere a regra; com tier no karazhan.json passa --model e --effort
novo_orca
echo '{"orca":{"tiers":{"codex/capaz":{"model":"gpt-x","effort":"high"}}}}' > "$REPO/.claude/specs/karazhan.json"
roda_orca Reviewer Uther --dir "$REPO" --nota "$NOTA" --titulo "003 WP-01"
assert_eq 0 "$RC" "orca: Reviewer sai 0"
assert_contains "$(ws)" "--agent|codex" "orca: Reviewer em codex"
assert_contains "$(ws)" "--model|gpt-x|--effort|high" "orca: model e effort do tier"
assert_eq "execpolicy|check|--rules|$TMP/home/.codex/rules/default.rules|orca|orchestration|check" \
  "$(cat "$FAKE_DIR/codex")" "orca: confere a regra"
assert_eq "" "$ERR" "orca: regra presente não avisa"
rm -f "$REPO/.claude/specs/karazhan.json"

# nota chamada "-n" (relativa ao cwd): o conteúdo literal vai para a spec, não vira opção do cat
novo_orca
printf 'MARCA-NOTA-TRACO\n' > "$REPO/-n"
roda_orca Builder Grom --dir "$REPO" --nota -n --titulo "003 WP-01"
rm -f "$REPO/-n"
assert_eq 0 "$RC" "orca: nota -n sai 0"
assert_contains "$(cat "$FAKE_DIR/spec")" "MARCA-NOTA-TRACO" "orca: nota -n literal na spec"

# model ou effort que não é string: 2 sem orca nem codex
novo_orca
echo '{"orca":{"tiers":{"claude/capaz":{"model":["x"],"effort":"high"}}}}' > "$REPO/.claude/specs/karazhan.json"
roda_orca Builder Grom --dir "$REPO" --nota "$NOTA" --titulo "003 WP-01"
assert_eq 2 "$RC" "orca: model lista sai 2"
echo '{"orca":{"tiers":{"claude/capaz":{"model":"m","effort":3}}}}' > "$REPO/.claude/specs/karazhan.json"
roda_orca Builder Grom --dir "$REPO" --nota "$NOTA" --titulo "003 WP-01"
assert_eq 2 "$RC" "orca: effort número sai 2"
rm -f "$REPO/.claude/specs/karazhan.json"
assert_eq "" "$(cat "$FAKE_DIR/orca" "$FAKE_DIR/codex")" "orca: tier inválido não chama orca nem codex"

# regra ausente: avisa com a linha, recruta e não cria ~/.codex
novo_orca
echo '{"matchedRules":[]}' > "$FAKE_DIR/out.codex"
roda_orca Reviewer Uther --dir "$REPO" --nota "$NOTA" --titulo "003 WP-01"
assert_eq 0 "$RC" "orca: regra ausente sai 0"
assert_contains "$ERR" 'prefix_rule(pattern=["orca", ["orchestration", "status", "skills"]]' "orca: aviso com a regra"
[ ! -e "$TMP/home/.codex" ] || fail "orca: gravou em ~/.codex"

# contingência: Reviewer só vira claude com a flag; papel claude recusa a flag
novo_orca
roda_orca Reviewer Uther --dir "$REPO" --nota "$NOTA" --titulo "003 WP-01" --contingencia-claude
assert_eq 0 "$RC" "orca: contingência sai 0"
assert_contains "$(ws)" "--agent|claude" "orca: contingência em claude"
novo_orca
roda_orca Builder Grom --dir "$REPO" --nota "$NOTA" --titulo "003 WP-01" --contingencia-claude
assert_eq 2 "$RC" "orca: contingência em papel claude sai 2"

# Git Manager é subagente; papel inválido, sem --titulo e model que vira opção: 2 sem orca nem codex
roda_orca "Git Manager" Gazlowe --dir "$REPO" --nota "$NOTA" --titulo "003 WP-01"
assert_eq 2 "$RC" "orca: Git Manager sai 2"
assert_contains "$ERR" "subagente" "orca: diz que é subagente"
roda_orca Mago Grom --dir "$REPO" --nota "$NOTA" --titulo "003 WP-01"
assert_eq 2 "$RC" "orca: papel inválido sai 2"
roda_orca Builder Grom --dir "$REPO" --nota "$NOTA"
assert_eq 2 "$RC" "orca: sem --titulo sai 2"
echo '{"orca":{"tiers":{"claude/capaz":{"model":"--dangerously-bypass-approvals-and-sandbox"}}}}' > "$REPO/.claude/specs/karazhan.json"
roda_orca Builder Grom --dir "$REPO" --nota "$NOTA" --titulo "003 WP-01"
assert_eq 2 "$RC" "orca: model que vira opção sai 2"
rm -f "$REPO/.claude/specs/karazhan.json"
assert_eq "" "$(cat "$FAKE_DIR/orca" "$FAKE_DIR/codex")" "orca: argumento inválido não chama orca nem codex"

# worktree set falhando só avisa; worker-start falhando sai 3 com a saída do orca
novo_orca
echo 1 > "$FAKE_DIR/rc.worktree_set"
roda_orca Builder Grom --dir "$REPO" --nota "$NOTA" --titulo "003 WP-01"
assert_eq 0 "$RC" "orca: worktree set falho segue"
assert_contains "$ERR" "worktree set" "orca: aviso do worktree set"
novo_orca
echo "erro do orca" > "$FAKE_DIR/out.orchestration_worker-start"
echo 1 > "$FAKE_DIR/rc.orchestration_worker-start"
roda_orca Builder Grom --dir "$REPO" --nota "$NOTA" --titulo "003 WP-01"
assert_eq 3 "$RC" "orca: worker-start falho sai 3"
assert_contains "$ERR" "erro do orca" "orca: saída do orca no stderr"

echo "ok test_recrutar"
