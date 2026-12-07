#!/usr/bin/env bash
# espera.sh com um maestri falso no começo do PATH (o real nunca roda).
. "$(dirname "$0")/lib.sh"
ESPERA="$PWD_PLUGIN/skills/sdd-karazhan/scripts/espera.sh"

mkdir -p "$TMP/bin"
cat > "$TMP/bin/maestri" <<'EOF'
#!/bin/bash
d="$FAKE_DIR"
(IFS='|'; printf '%s\n' "$*") >> "$d/calls"
if [ "$1" = check ]; then
  k=$(cat "$d/nchecks" 2>/dev/null || echo 0); k=$((k + 1)); echo "$k" > "$d/nchecks"
  total=$(ls "$d/telas" | wc -l | tr -d ' ')
  [ "$k" -le "$total" ] || k="$total"
  cat "$d/telas/$(printf '%03d' "$k")"
fi
exit 0
EOF
chmod +x "$TMP/bin/maestri"
export PATH="$TMP/bin:$PATH"

PRONTO=$'› \n\n  ← for agents · ? for shortcuts'
OCUPADO=$'✻ Pensando…\n⏵⏵ auto mode on (shift+tab to cycle) · esc to interrupt'
TRUST=$'Do you trust the files in this folder?\n❯ 2. No, exit\nMARCA-TRUST'
DESCONHECIDA=$'Choose the text style\nMARCA-X'
N=0

novo() {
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

roda() {
  RC=0
  OUT="$(bash "$ESPERA" "$@" 2>"$TMP/err")" || RC=$?
  ERR="$(cat "$TMP/err")"
}

novo "$PRONTO"
roda --help
assert_eq 0 "$RC" "--help"
assert_contains "$OUT" "uso:" "--help imprime uso"

roda
assert_eq 2 "$RC" "sem nome sai 2"
roda Grom --timeout x
assert_eq 2 "$RC" "timeout inválido sai 2"
assert_eq "" "$(cat "$FAKE_DIR/calls")" "argumento inválido não chama o maestri"

# ocupado e depois pronto: 0, com a tela, sem tecla, duas leituras em pronto
novo "$OCUPADO" "$OCUPADO" "$PRONTO"
roda Grom --timeout 3 --intervalo 0.05
assert_eq 0 "$RC" "ocioso sai 0"
assert_contains "$OUT" "? for shortcuts" "tela no stdout"
assert_eq 4 "$(grep -c '^check|Grom$' "$FAKE_DIR/calls")" "duas leituras seguidas em pronto"
assert_eq 0 "$(grep -c '^ask' "$FAKE_DIR/calls" || true)" "sem tecla"

# ocupado até o timeout: 5
novo "$OCUPADO"
roda Grom --timeout 0.3 --intervalo 0.05
assert_eq 5 "$RC" "ocupado sai 5"
assert_contains "$ERR" "esc to interrupt" "linhas no stderr"

# tela da tabela: 4 sem tecla
novo "$TRUST"
roda Grom --timeout 0.3 --intervalo 0.05
assert_eq 4 "$RC" "trust sai 4"
assert_contains "$ERR" "MARCA-TRUST" "linhas no stderr"
assert_eq 0 "$(grep -c '^ask' "$FAKE_DIR/calls" || true)" "trust sem tecla"

# desconhecida: 4 no timeout
novo "$DESCONHECIDA"
roda Grom --timeout 0.3 --intervalo 0.05
assert_eq 4 "$RC" "desconhecida sai 4"
assert_contains "$ERR" "MARCA-X" "linhas no stderr"

# hooks sem "Continue without trusting", com marcador de pronto: 4, nunca 0
novo $'Hooks need review\n› 1. Review hooks\nMARCA-HOOKS\n  ← for agents · ? for shortcuts'
roda Grom --timeout 0.3 --intervalo 0.05
assert_eq 4 "$RC" "hooks parcial com pronto sai 4"
assert_contains "$ERR" "MARCA-HOOKS" "linhas no stderr"

# CRLF com 25 linhas em branco finais: o recorte de janela vem depois de tirar CR e brancos finais
CRLF="$(printf '%s\r\n' '› ' '' '  ← for agents · ? for shortcuts')"
for _ in $(seq 25); do CRLF="$CRLF"$'\r\n'; done
CRLF="$CRLF"$'\r\n  \r'
novo "$CRLF"
roda Grom --timeout 3 --intervalo 0.05
assert_eq 0 "$RC" "pronto com brancos finais em CRLF sai 0"
assert_contains "$OUT" "? for shortcuts" "marcador na janela"
case "$OUT" in *$'\r'*) fail "CR na janela" ;; esac

# prazo: pronto só numa leitura depois do timeout não é ocioso
novo "$PRONTO"
roda Grom --timeout 0.2 --intervalo 0.5
assert_eq 5 "$RC" "pronto só depois do prazo sai 5"
assert_eq 1 "$(grep -c '^check' "$FAKE_DIR/calls")" "uma leitura dentro do prazo"

echo "ok test_espera"
