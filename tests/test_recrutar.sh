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
assert_eq "" "$(cat "$FAKE_DIR/calls")" "argumento inválido não chama o maestri"

# recruit que falha: 3 sem nota
novo "$PRONTO"
echo 1 > "$FAKE_DIR/rc.recruit"
echo "erro do maestri" > "$FAKE_DIR/recruit.out"
padrao
assert_eq 3 "$RC" "recruit falho sai 3"
assert_contains "$ERR" "erro do maestri" "saída do maestri no stderr"
assert_eq 1 "$(wc -l < "$FAKE_DIR/calls" | tr -d ' ')" "só o recruit"

echo "ok test_recrutar"
