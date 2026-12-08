#!/usr/bin/env bash
# nota.sh <builder|reviewer|pouso> WP-NN --tasks <tasks.md> --orch <Nome> --git <Nome>
# Imprime no stdout o texto da nota tasks-<Nome> do agente. Quem cria a nota no Maestri é o Orchestrator.
# T = --tasks absoluto (cd + pwd, sem resolver links); S = <dir de T>/spec.md;
# B e D = bloqueios.md e decisoes.md três níveis acima de T (<repo>/.claude/specs/);
# slug = nome do diretório de T; L = sk_link (link estável da skill), sem resolver.
# builder: cabeçalho, bloco da WP no tasks.md, linha Spec, seção da WP na spec, Bloqueios, Decisões,
# wp-check e Base. reviewer: igual, sem Decisões e com --regressao. pouso: sem bloco nem seção, com --tudo.
# Exit 0 com a nota; 2, com mensagem em stderr e stdout vazio, se o papel é inválido, falta argumento,
# tasks.md ou spec.md não existe, a WP não está no tasks.md, a seção não está na spec (builder e
# reviewer) ou <L>/scripts/wp-check.sh não existe.
. "$(dirname "$0")/../lib/common.sh"
. "$ROOT/lib/tasks.sh"

AJUDA="uso: nota.sh <builder|reviewer|pouso> WP-NN --tasks <tasks.md> --orch <Nome> --git <Nome>"
case "${1:-}" in -h|--help) usage "$AJUDA" ;; esac

papel=""
wp=""
tasks=""
orch=""
git_m=""
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage "$AJUDA" ;;
    --tasks) [ $# -ge 2 ] || die "$AJUDA"; tasks="$2"; shift 2 ;;
    --orch) [ $# -ge 2 ] || die "$AJUDA"; orch="$2"; shift 2 ;;
    --git) [ $# -ge 2 ] || die "$AJUDA"; git_m="$2"; shift 2 ;;
    -*) die "opção desconhecida: $1
$AJUDA" ;;
    *)
      if [ -z "$papel" ]; then papel="$1"
      elif [ -z "$wp" ]; then wp="$1"
      else die "argumento a mais: $1
$AJUDA"
      fi
      shift
      ;;
  esac
done

case "$papel" in
  builder|reviewer|pouso) ;;
  "") die "$AJUDA" ;;
  *) die "papel inválido: $papel
$AJUDA" ;;
esac
[ -n "$wp" ] || die "falta WP-NN
$AJUDA"
[[ "$wp" =~ ^WP-[0-9]+$ ]] || die "WP inválida: $wp
$AJUDA"
[ -n "$tasks" ] || die "falta --tasks
$AJUDA"
[ -n "$orch" ] || die "falta --orch
$AJUDA"
[ -n "$git_m" ] || die "falta --git
$AJUDA"

# Caminhos
[ -f "$tasks" ] || die "tasks não encontrado: $tasks"
tdir="$(CDPATH='' cd -- "$(dirname -- "$tasks")" >/dev/null && pwd)" || die "tasks não encontrado: $tasks"
T="$tdir/$(basename -- "$tasks")"
S="$tdir/spec.md"
[ -f "$S" ] || die "spec não encontrado: $S"
specs="$(dirname -- "$(dirname -- "$tdir")")"
B="$specs/bloqueios.md"
D="$specs/decisoes.md"
slug="$(basename -- "$tdir")"
L="$(sk_link)"
[ -f "$L/scripts/wp-check.sh" ] || die "wp-check.sh não encontrado em $L/scripts (link da skill)"

# _recorte <início> <fim>: do stdin, da linha cujos dois primeiros campos são <início> e o id da WP
# até antes da próxima linha que começa com um dos prefixos de <fim> (separados por |), sem as
# linhas em branco finais. Retorna 3 se a linha inicial não existe.
_recorte() {
  awk -v id="$wp" -v ini="$1" -v fim="$2" '
    BEGIN { nf = split(fim, pre, "|") }
    em {
      for (k = 1; k <= nf; k++)
        if (substr($0, 1, length(pre[k])) == pre[k]) { em = 0; parou = 1; break }
    }
    parou { exit }
    !em && !achou && $1 == ini && $2 == id { em = 1; achou = 1 }
    em { n++; l[n] = $0; if ($0 !~ /^[ \t]*$/) u = n }
    END {
      for (k = 1; k <= u; k++) print l[k]
      exit achou ? 0 : 3
    }'
}

bloco="$(tasks_sem_comentarios "$T" | _recorte '###' '### |## ')" || die "$wp não está em $T"

if [ "$papel" = pouso ]; then
  printf '%s\n' \
    "Orchestrator: $orch · Git Manager: $git_m" \
    "WP: andar (pouso)" \
    "Spec: $S" \
    "Bloqueios: $B" \
    "wp-check: $L/scripts/wp-check.sh $wp --tasks $T --tudo" \
    "Critério: aprovar = aceite: ok com --tudo e testes: ok; diff vazio esperado" \
    "Base: feat/$slug"
  exit 0
fi

secao="$(tasks_sem_comentarios "$S" | _recorte '##' '## WP-')" || die "seção $wp não está em $S"
titulo="$(printf '%s\n' "$secao" | head -n 1)"

{
  printf '%s\n' "Orchestrator: $orch · Git Manager: $git_m" "$bloco" "Spec: $S, seção \"$titulo\"" "$secao" "Bloqueios: $B"
  if [ "$papel" = builder ]; then
    printf '%s\n' "Decisões: $D" "wp-check: $L/scripts/wp-check.sh $wp --tasks $T"
  else
    printf '%s\n' "wp-check: $L/scripts/wp-check.sh $wp --tasks $T --regressao"
  fi
  printf '%s\n' "Base: feat/$slug"
}
