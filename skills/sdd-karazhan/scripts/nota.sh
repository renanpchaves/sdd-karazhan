#!/usr/bin/env bash
# nota.sh <builder|reviewer|ui|pouso> WP-NN --tasks <tasks.md> --orch <Nome> --git <Nome>
#         [--sha <SHA>] [--rodada <1|2> --defeitos <arquivo>] [--desde <SHA>]
# Imprime no stdout o texto da nota tasks-<Nome> do agente. Quem cria a nota no Maestri é o Orchestrator.
# T = --tasks absoluto (cd + pwd, sem resolver links); S = <dir de T>/spec.md;
# B e D = bloqueios.md e decisoes.md três níveis acima de T (<repo>/.claude/specs/);
# slug = nome do diretório de T; L = sk_link (link estável da skill), sem resolver.
# builder: cabeçalho, bloco da WP no tasks.md, linha Spec, seção da WP na spec, Bloqueios, Decisões,
# wp-check e Base. reviewer: igual, sem Decisões e com --regressao. pouso: sem bloco nem seção, com --tudo.
# ui (UIUX Reviewer): a nota reviewer com, antes de Base, a linha UI, a seção "## UI" literal da spec,
# DESIGN.md (<raiz do repo>/DESIGN.md ou "ausente"; raiz = acima de .claude/specs/, sem resolver links)
# e Capturas ($TMPDIR literal, que o revisor expande).
# Antes de Base (spec 005, D13): --sha dá "Revisar: <SHA>" ("Commit em revisão: <SHA>" no builder);
# --rodada 2 dá, no reviewer e no ui, "Diff da correção: git diff <desde>..<SHA ou HEAD>", e em todos
# "Rodada: 2 de 2", a instrução do papel e o arquivo de defeitos literal, sem as linhas em branco finais.
# Exit 0 com a nota; 2, com mensagem em stderr e stdout vazio, se o papel é inválido, falta argumento,
# tasks.md ou spec.md não existe, a WP não está no tasks.md, a seção não está na spec (builder,
# reviewer e ui), a spec não tem "## UI" (ui) ou <L>/scripts/wp-check.sh não existe; também se a
# rodada não é 1 nem 2, a rodada 2 não tem --defeitos existente (ou --desde, no reviewer e no ui) ou o
# pouso recebe uma das opções de revisão.
. "$(dirname "$0")/../lib/common.sh"
. "$ROOT/lib/tasks.sh"

AJUDA="uso: nota.sh <builder|reviewer|ui|pouso> WP-NN --tasks <tasks.md> --orch <Nome> --git <Nome> [--sha <SHA>] [--rodada <1|2> --defeitos <arquivo>] [--desde <SHA>]"
case "${1:-}" in -h|--help) usage "$AJUDA" ;; esac

papel=""
wp=""
tasks=""
orch=""
git_m=""
sha=""
rodada=1
defeitos=""
desde=""
revisao=""
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage "$AJUDA" ;;
    --tasks) [ $# -ge 2 ] || die "$AJUDA"; tasks="$2"; shift 2 ;;
    --orch) [ $# -ge 2 ] || die "$AJUDA"; orch="$2"; shift 2 ;;
    --git) [ $# -ge 2 ] || die "$AJUDA"; git_m="$2"; shift 2 ;;
    --sha) [ $# -ge 2 ] || die "$AJUDA"; sha="$2"; revisao=1; shift 2 ;;
    --rodada) [ $# -ge 2 ] || die "$AJUDA"; rodada="$2"; revisao=1; shift 2 ;;
    --defeitos) [ $# -ge 2 ] || die "$AJUDA"; defeitos="$2"; revisao=1; shift 2 ;;
    --desde) [ $# -ge 2 ] || die "$AJUDA"; desde="$2"; revisao=1; shift 2 ;;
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
  builder|reviewer|ui|pouso) ;;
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
[ "$papel" != pouso ] || [ -z "$revisao" ] || die "pouso não aceita --sha, --rodada, --defeitos nem --desde"
case "$rodada" in
  1|2) ;;
  *) die "não existe rodada $rodada: depois da segunda, a WP vai ao usuário (ciclo.md §6)" ;;
esac
if [ "$rodada" = 2 ]; then
  [ -f "$defeitos" ] || die "rodada 2 exige --defeitos <arquivo> existente"
  [ "$papel" = builder ] || [ -n "$desde" ] || die "rodada 2 do $papel exige --desde <SHA>"
  def="$(awk '{ n++; l[n] = $0; if ($0 !~ /^[ \t]*$/) u = n } END { for (k = 1; k <= u; k++) print l[k] }' < "$defeitos")" \
    || die "não li $defeitos"
fi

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

secao="$(tasks_sem_comentarios "$S" | _recorte '##' '## ')" || die "seção $wp não está em $S"
titulo="$(printf '%s\n' "$secao" | head -n 1)"

if [ "$papel" = ui ]; then
  # Seção "## UI" da spec, do título até antes do próximo "## ", sem as linhas em branco finais.
  # Os limites saem da versão sem comentários (um "## UI" comentado não conta; ela mantém uma
  # linha por linha); o texto sai literal do arquivo, com os comentários, só sem CR.
  lim="$(tasks_sem_comentarios "$S" | awk '
    em && substr($0, 1, 3) == "## " { fim = NR - 1; exit }
    !em && $0 ~ /^## UI[ \t]*$/ { em = 1; ini = NR }
    END {
      if (!ini) exit 3
      if (!fim) fim = NR
      print ini, fim
    }')" || die "seção \"## UI\" não está em $S"
  ui="$(awk -v ini="${lim% *}" -v fim="${lim#* }" '
    { sub(/\r$/, "") }
    NR >= ini + 0 && NR <= fim + 0 { n++; l[n] = $0; if ($0 !~ /^[ \t]*$/) u = n }
    NR > fim + 0 { exit }
    END { for (k = 1; k <= u; k++) print l[k] }' "$S")"
  raiz="$(dirname -- "$(dirname -- "$specs")")"
  if [ -f "$raiz/DESIGN.md" ]; then design="$raiz/DESIGN.md"; else design="ausente"; fi
fi

{
  printf '%s\n' "Orchestrator: $orch · Git Manager: $git_m" "$bloco" "Spec: $S, seção \"$titulo\"" "$secao" "Bloqueios: $B"
  if [ "$papel" = builder ]; then
    printf '%s\n' "Decisões: $D" "wp-check: $L/scripts/wp-check.sh $wp --tasks $T"
  else
    printf '%s\n' "wp-check: $L/scripts/wp-check.sh $wp --tasks $T --regressao"
  fi
  if [ "$papel" = ui ]; then
    printf '%s\n' "UI: $S, seção \"## UI\"" "$ui" "DESIGN.md: $design"
    printf 'Capturas: $TMPDIR/sdd-ui/%s/%s\n' "$slug" "$wp"
  fi
  if [ -n "$sha" ]; then
    if [ "$papel" = builder ]; then echo "Commit em revisão: $sha"; else echo "Revisar: $sha"; fi
  fi
  if [ "$rodada" = 2 ]; then
    if [ "$papel" = builder ]; then
      printf '%s\n' "Rodada: 2 de 2" "Corrija só: os defeitos da rodada 1, abaixo. Não há rodada 3: reprovou de novo, a WP vai ao usuário."
    else
      printf '%s\n' "Diff da correção: git diff $desde..${sha:-HEAD}" "Rodada: 2 de 2" \
        "Confira só: os defeitos da rodada 1, abaixo, e a evidência automática. Nada novo reprova, salvo regressão no wp-check.sh."
    fi
    [ -z "$def" ] || printf '%s\n' "$def"
  fi
  printf '%s\n' "Base: feat/$slug"
}
