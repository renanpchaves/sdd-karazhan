#!/usr/bin/env bash
# pick-name.sh <prefixo> [--em-uso <arquivo>]...
# Sorteia um nome livre do pool <prefixo> do roster.json e imprime o personagem com inicial maiúscula (Grom).
# Nomes em uso: no modo orca (sdd_modo), os de cada worker vivo de `orca orchestration worker-list`: o
# displayName do worktree dele (`orca worktree list`, onde o --display-name do worker-start grava
# "<Nome> · <Papel>"), o title do terminal dele (`orca terminal list`) e o displayName do próprio worker no
# worker-list; nos outros modos, a saída de `maestri list` (se existir). Somam-se cada --em-uso
# (padrão: .claude/specs/equipe.md). Consulta ao orca com prazo (SDD_ORCA_PRAZO); falha vira aviso em stderr.
# Um nome está em uso se aparece como palavra inteira, sem diferenciar maiúsculas; o formato antigo
# (prefixo-nome, da v0.1.0) também conta. SDD_SEED definido => primeiro nome livre na ordem do roster (determinístico).
. "$(dirname "$0")/../lib/common.sh"

AJUDA="uso: pick-name.sh <orch|arch|rec|bld|rev|git|ui> [--em-uso <arquivo>]..."
case "${1:-}" in -h|--help) usage "$AJUDA" ;; esac

need jq
prefixo="${1:-}"
[ -n "$prefixo" ] || die "$AJUDA" 2
shift
case "$prefixo" in
  orch|arch|rec|bld|rev|git|ui) ;;
  *) die "prefixo inválido: $prefixo (use orch|arch|rec|bld|rev|git|ui)" 2 ;;
esac

fontes=()
while [ $# -gt 0 ]; do
  case "$1" in
    --em-uso) [ $# -ge 2 ] || die "--em-uso exige um arquivo" 2; fontes+=("$2"); shift 2 ;;
    *) die "argumento desconhecido: $1" 2 ;;
  esac
done
[ ${#fontes[@]} -gt 0 ] || fontes=(".claude/specs/equipe.md")

# orca_json <args...>: JSON da consulta ao orca (com prazo e --environment local); falha => aviso e "{}".
orca_json() {
  local saida
  if saida="$(com_prazo "$(orca_prazo)" orca "$@" --environment local --json </dev/null 2>/dev/null)" &&
    printf '%s\n' "$saida" | jq -e . >/dev/null 2>&1; then
    printf '%s\n' "$saida"
  else
    echo "aviso: orca $* falhou; esses nomes em uso ficam de fora" >&2
    echo '{}'
  fi
}

# nomes_orca: títulos com os nomes em uso no Orca, um por linha.
nomes_orca() {
  local w terms wts
  w="$(orca_json orchestration worker-list)"
  # vivos: os workers que não estão exited; as três fontes de nome passam por este filtro.
  local vivos='def vivos: (.result.workers // [])[] | objects | select(.liveness != "exited");'
  printf '%s\n' "$w" | jqr "$vivos"' vivos | .displayName // empty | strings' 2>/dev/null || true
  terms="$(printf '%s\n' "$w" | jq -c "$vivos"' [vivos | .terminal // empty]' 2>/dev/null || echo '[]')"
  wts="$(printf '%s\n' "$w" | jq -c "$vivos"' [vivos | .workspace // empty]' 2>/dev/null || echo '[]')"
  [ "$terms" != '[]' ] || [ "$wts" != '[]' ] || return 0
  if [ "$terms" != '[]' ]; then
    orca_json terminal list | jqr --argjson h "$terms" \
      '(.result.terminals // [])[] | select(.handle as $x | $h | index($x)) | .title // empty' 2>/dev/null || true
  fi
  if [ "$wts" != '[]' ]; then
    orca_json worktree list | jqr --argjson k "$wts" \
      '(.result.worktrees // [])[] | select(.id as $x | $k | index($x)) | .displayName // empty' 2>/dev/null || true
  fi
}

em_uso=""
if [ "$(sdd_modo)" = orca ]; then
  em_uso="$(nomes_orca | palavras)"
elif command -v maestri >/dev/null 2>&1; then
  em_uso="$(maestri list 2>/dev/null | palavras)"
fi
for f in "${fontes[@]}"; do
  [ -f "$f" ] || [ -c "$f" ] || continue
  em_uso="$em_uso"$'\n'"$(palavras < "$f")"
done

livres=()
while IFS= read -r nome; do
  [ -n "$nome" ] || continue
  printf '%s\n' "$em_uso" | grep -qxF "$nome" || livres+=("$nome")
done < <(jqr ".$prefixo[] | ascii_downcase" "$ROOT/roster.json")

[ ${#livres[@]} -gt 0 ] || die "pool $prefixo esgotado; amplie roster.json" 1

if [ -n "${SDD_SEED:-}" ]; then
  idx=0
else
  idx=$((RANDOM % ${#livres[@]}))
fi
printf '%s\n' "${livres[$idx]}" | capitalizar
