#!/usr/bin/env bash
# delegar.sh com um orca falso no começo do PATH (o real nunca roda).
. "$(dirname "$0")/lib.sh"
DELEGAR="$PWD_PLUGIN/skills/sdd-karazhan/scripts/delegar.sh"

# orca falso: grava cada chamada (argumentos separados por |) em $FAKE_DIR/orca e copia o --body-file.
mkdir -p "$TMP/bin"
cat > "$TMP/bin/orca" <<'ORCA'
#!/bin/bash
d="$FAKE_DIR"
(IFS='|'; printf '%s\n' "$*") >> "$d/orca"
prev=""
for a in "$@"; do
  [ "$prev" = --body-file ] && cp "$a" "$d/body"
  prev="$a"
done
[ -f "$d/out" ] && cat "$d/out"
[ -f "$d/rc" ] && exit "$(cat "$d/rc")"
exit 0
ORCA
chmod +x "$TMP/bin/orca"
export PATH="$TMP/bin:$PATH"

NOTA="$TMP/nota.md"
printf 'Orchestrator: Antonidas\nWP-02 — envio\n' > "$NOTA"
N=0
novo() {
  N=$((N + 1))
  FAKE_DIR="$TMP/fake$N"
  export FAKE_DIR
  mkdir -p "$FAKE_DIR"
  : > "$FAKE_DIR/orca"
}
roda() {
  RC=0
  OUT="$(SDD_MODO=orca bash "$DELEGAR" "$@" 2>"$TMP/err")" || RC=$?
  ERR="$(cat "$TMP/err")"
}

# --help sai 0 sem orca
novo
roda --help
assert_eq 0 "$RC" "--help"
assert_contains "$OUT" "uso:" "--help imprime uso"
assert_eq "" "$(cat "$FAKE_DIR/orca")" "--help não chama o orca"

# caminho feliz: handoff com --body-file e a nota literal
novo
roda ctx_abc --wp WP-02 --nota "$NOTA"
assert_eq 0 "$RC" "handoff sai 0"
assert_eq "orchestration|send|--to|dispatch:ctx_abc|--type|handoff|--subject|WP-02|--body-file|$NOTA|--environment|local" \
  "$(cat "$FAKE_DIR/orca")" "argv do send"
assert_eq "$(cat "$NOTA")" "$(cat "$FAKE_DIR/body")" "nota literal no body-file"

# nota relativa chamada "-n": vai como ./-n (o orca lê "-" como stdin), com o conteúdo literal
novo
mkdir -p "$TMP/cwd"
printf 'MARCA-NOTA-TRACO\n' > "$TMP/cwd/-n"
RC=0
(cd "$TMP/cwd" && SDD_MODO=orca bash "$DELEGAR" ctx_abc --wp WP-02 --nota -n) >/dev/null 2>&1 || RC=$?
assert_eq 0 "$RC" "nota -n sai 0"
assert_contains "$(cat "$FAKE_DIR/orca")" "|--body-file|./-n|" "nota -n vai como ./-n"
assert_eq "MARCA-NOTA-TRACO" "$(cat "$FAKE_DIR/body")" "nota -n literal no body-file"

# executável, como o recrutar.sh
[ -x "$DELEGAR" ] || fail "delegar.sh sem bit de execução"

# argumento inválido: 2 sem orca
novo
roda
assert_eq 2 "$RC" "sem argumentos"
roda ctx_1 --wp WP-02
assert_eq 2 "$RC" "sem --nota"
roda ctx_1 --wp 2 --nota "$NOTA"
assert_eq 2 "$RC" "WP inválida"
roda ctx_1 --wp WP-02 --nota "$TMP/nao-existe.md"
assert_eq 2 "$RC" "nota ilegível"
roda --wp WP-02 --nota "$NOTA"
assert_eq 2 "$RC" "dispatchId ausente"
RC=0
SDD_MODO=maestri bash "$DELEGAR" ctx_1 --wp WP-02 --nota "$NOTA" 2>/dev/null || RC=$?
assert_eq 2 "$RC" "fora do modo Orca sai 2"
assert_eq "" "$(cat "$FAKE_DIR/orca")" "argumento inválido não chama o orca"

# falha do orca: 3 com a saída em stderr
novo
echo "erro no send" > "$FAKE_DIR/out"
echo 1 > "$FAKE_DIR/rc"
roda ctx_1 --wp WP-02 --nota "$NOTA"
assert_eq 3 "$RC" "send falho sai 3"
assert_contains "$ERR" "erro no send" "saída do orca no stderr"

echo "ok test_delegar"
