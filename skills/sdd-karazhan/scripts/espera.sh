#!/usr/bin/env bash
# espera.sh <Nome> [--timeout s] [--intervalo s]
# Lê a tela do agente (`maestri check`) até ocioso (duas leituras seguidas em pronto); nunca manda tecla.
# Saídas: 0 ocioso, com as últimas linhas da tela no stdout; 2 argumento inválido (sem chamar o maestri);
# 3 comando do maestri falhou; 4 tela da tabela ou desconhecida; 5 timeout.
# Em 4 e 5, as últimas linhas da tela vão para o stderr.
. "$(dirname "$0")/../lib/common.sh"
. "$ROOT/lib/maestri.sh"

AJUDA="uso: espera.sh <Nome> [--timeout s] [--intervalo s]"
case "${1:-}" in -h|--help) usage "$AJUDA" ;; esac

[ $# -ge 1 ] && [ -n "$1" ] || die "$AJUDA" 2
nome="$1"
shift

m_carregar
timeout="$TIMEOUT_ESPERA"
intervalo="$INTERVALO"
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage "$AJUDA" ;;
    --timeout|--intervalo)
      [ $# -ge 2 ] || die "$1 exige um valor" 2
      if [ "$1" = --timeout ]; then timeout="$2"; else intervalo="$2"; fi
      shift 2
      ;;
    *) die "argumento desconhecido: $1" 2 ;;
  esac
done
num_ok "$timeout" || die "--timeout inválido: $timeout" 2
num_ok "$intervalo" || die "--intervalo inválido: $intervalo" 2
num_ok "$JANELA" || die "maestri.janela inválido no config" 2

rc=0
m_esperar "$nome" "$timeout" "$intervalo" 0 || rc=$?
if [ "$rc" -eq 0 ]; then
  printf '%s\n' "$TELA"
else
  m_linhas_stderr
fi
exit "$rc"
