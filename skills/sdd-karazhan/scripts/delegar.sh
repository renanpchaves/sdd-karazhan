#!/usr/bin/env bash
# delegar.sh <dispatchId> --wp <WP-NN> --nota <arquivo>
# Modo Orca (spec 003, D3): manda a nota reescrita ao worker do dispatch com
# `orca orchestration send --to dispatch:<id> --type handoff --subject <WP-NN> --body-file <nota>`.
# Worker já parado recebe isso como Task de continuação, no mesmo worker e no mesmo worktree.
# Nos modos Maestri e subagente a nota vai pelo nota.sh; aqui o delegar.sh recusa (sai 2).
# Saídas: 0 ok; 2 argumento inválido ou modo errado (sem chamar o orca); 3 orca falhou (saída em stderr).
. "$(dirname "$0")/../lib/common.sh"
. "$ROOT/lib/orca.sh"

AJUDA="uso: delegar.sh <dispatchId> --wp <WP-NN> --nota <arquivo>"
case "${1:-}" in -h|--help) usage "$AJUDA" ;; esac

[ $# -ge 1 ] || die "$AJUDA" 2
disp="$1"
shift
case "$disp" in ""|-*) die "dispatchId inválido: '$disp'" 2 ;; esac
wp=""
nota=""
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage "$AJUDA" ;;
    --wp|--nota)
      [ $# -ge 2 ] || die "$1 exige um valor" 2
      case "$1" in
        --wp) wp="$2" ;;
        --nota) nota="$2" ;;
      esac
      shift 2
      ;;
    *) die "argumento desconhecido: $1" 2 ;;
  esac
done
[ -n "$wp" ] || die "--wp é obrigatório" 2
[[ $wp =~ ^WP-[0-9]+$ ]] || die "WP inválida: '$wp' (use WP-NN)" 2
[ -n "$nota" ] || die "--nota é obrigatório" 2
[ -f "$nota" ] && [ -r "$nota" ] || die "nota ilegível: $nota" 2
# O CLI do orca lê "-" como stdin: caminho relativo que começa com "-" ganha "./".
case "$nota" in -*) nota="./$nota" ;; esac
modo="$(sdd_modo)"
[ "$modo" = orca ] || die "delegar.sh é do modo Orca (modo atual: $modo); nos outros modos a nota vai pelo nota.sh" 2
need orca

rc=0
out="$(com_prazo "$(orca_prazo)" orca orchestration send --to "dispatch:$disp" --type handoff --subject "$wp" \
  --body-file "$nota" --environment local </dev/null 2>&1)" || rc=$?
if [ "$rc" -ne 0 ]; then
  [ "$rc" -ne 124 ] || out="${out:+$out
}orca orchestration send: sem resposta em $(orca_prazo)s"
  o_falhou "$out"
fi
[ -z "$out" ] || printf '%s\n' "$out"
