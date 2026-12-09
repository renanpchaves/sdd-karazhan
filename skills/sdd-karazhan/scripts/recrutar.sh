#!/usr/bin/env bash
# recrutar.sh <Papel> <Nome> --preset <p> --dir <dir> --nota <arquivo> [--timeout s] [--intervalo s]
# Recruta o agente no Maestri com role, ícone e cor do papel; cria a nota tasks-<nome final> com o
# conteúdo do arquivo; conecta; lê a tela até ocioso, mandando só as teclas da tabela `maestri.telas`
# do config.json (uma vez por tela). Imprime o nome final na primeira linha do stdout em 0, 4 e 5.
# Saídas: 0 ok; 2 argumento inválido (sem chamar o maestri), inclusive `uiux-reviewer`, que no Maestri é
# subagente (spec 004, D2); 3 comando do maestri falhou;
# 4 tela que pede decisão; 5 timeout. Em 4 e 5, as últimas linhas da tela vão para o stderr.
#
# Modo Orca (sdd_modo imprime orca; spec 003, D3 e D5), rodado no checkout principal:
# recrutar.sh <Papel> <Nome> --dir <worktree> --nota <arquivo> --titulo "<NNN WP-NN>" [--tier <t>] [--contingencia-claude]
# O papel vem de `orca.papeis` no config.json (forma, familia, tier, role, rotulo); papel de forma `subagente`
# não sobe worker. Monta a --spec-file com o role (<SK> trocado pelo link estável), a nota e o bloco
# "Retorno no Orca" de references/orca.md; dá o nome no worktree (`orca worktree set --display-name
# "<Nome> · <rótulo>"`, com o `rotulo` da entrada ou a chave sem ele, que também vai no --task-title;
# falha só avisa; o Architect, no checkout do Orchestrator, não renomeia e só avisa) e sobe o worker
# (`orca orchestration worker-start`) com --model/--effort da entrada
# <familia>/<tier> de `orca.tiers` em .claude/specs/karazhan.json do cwd. Worker Codex: confere antes a
# regra de execpolicy e avisa no stderr se faltar (nunca grava em ~/.codex). Nunca passa flag de bypass.
# O Reviewer só sai em Claude com --contingencia-claude (o Orchestrator passa depois do sim do usuário).
# Stdout: nome na primeira linha e dispatchId na segunda. Saídas: 0 ok; 2 argumento inválido (sem chamar
# orca nem codex); 3 orca falhou (saída em stderr).
. "$(dirname "$0")/../lib/common.sh"
. "$ROOT/lib/maestri.sh"

AJUDA="uso: recrutar.sh <Architect|Builder|Reviewer|Git Manager> <Nome> --preset <p> --dir <dir> --nota <arquivo> [--timeout s] [--intervalo s]"
AJUDA_ORCA="uso (modo Orca): recrutar.sh <Papel> <Nome> --dir <worktree> --nota <arquivo> --titulo \"<NNN WP-NN>\" [--tier <tier>] [--contingencia-claude]"
case "${1:-}" in -h|--help) usage "$AJUDA"$'\n'"$AJUDA_ORCA" ;; esac

REGRA_CODEX='prefix_rule(pattern=["orca", ["orchestration", "status", "skills"]], decision="allow", justification="Worker do Orca falando com o coordenador.")'

# bloco_retorno: imprime o primeiro bloco cercado (```) depois de "## Retorno no Orca" em references/orca.md.
bloco_retorno() {
  awk '
    /^## Retorno no Orca/ { sec = 1; next }
    sec && !dentro && /^```/ { dentro = 1; next }
    dentro && /^```/ { exit }
    dentro { print }
  ' "$ROOT/references/orca.md"
}

# troca_sk <texto> <link>: imprime o texto com cada <SK> trocado pelo link (sem o & especial do bash 5.2).
troca_sk() {
  local resto="$1"
  while :; do
    case "$resto" in
      *"<SK>"*) printf '%s%s' "${resto%%"<SK>"*}" "$2"; resto="${resto#*"<SK>"}" ;;
      *) printf '%s' "$resto"; break ;;
    esac
  done
}

# avisa_execpolicy: confere a regra do Codex em ~/.codex/rules/default.rules; avisa no stderr se faltar.
avisa_execpolicy() {
  local regras="$HOME/.codex/rules/default.rules" out=""
  if command -v codex >/dev/null 2>&1; then
    out="$(com_prazo "$(orca_prazo)" codex execpolicy check --rules "$regras" orca orchestration check </dev/null 2>/dev/null)" || out=""
  fi
  if ! printf '%s' "$out" | jq -e '.decision == "allow"' >/dev/null 2>&1; then
    printf 'aviso: sem a regra de execpolicy do Codex, o worker não fala com o coordenador (EPERM). Acrescente em %s a linha:\n%s\n' \
      "$regras" "$REGRA_CODEX" >&2
  fi
}

recrutar_orca() {
  local AJ="$AJUDA_ORCA" papel nome dir="" nota="" titulo="" tier="" contingencia=0 cfg entrada
  [ $# -ge 2 ] || die "$AJ" 2
  papel="$1"
  nome="$2"
  shift 2
  [ -n "$nome" ] || die "nome vazio" 2
  while [ $# -gt 0 ]; do
    case "$1" in
      --contingencia-claude) contingencia=1; shift ;;
      --dir|--nota|--titulo|--tier)
        [ $# -ge 2 ] || die "$1 exige um valor" 2
        case "$1" in
          --dir) dir="$2" ;;
          --nota) nota="$2" ;;
          --titulo) titulo="$2" ;;
          --tier) tier="$2"; [ -n "$tier" ] || die "--tier vazio" 2 ;;
        esac
        shift 2
        ;;
      *) die "argumento desconhecido: $1" 2 ;;
    esac
  done
  need jq git
  cfg="$ROOT/config.json"
  entrada="$(jq -c --arg p "$papel" '.orca.papeis[$p] // empty' "$cfg")" || die "config.json inválido: $cfg" 2
  [ -n "$entrada" ] || die "papel inválido: $papel (use um de: $(jq -r '.orca.papeis | keys | join(", ")' "$cfg"))" 2
  local forma familia role_arq rotulo
  forma="$(printf '%s' "$entrada" | jqr '.forma // empty')"
  familia="$(printf '%s' "$entrada" | jqr '.familia // empty')"
  role_arq="$(printf '%s' "$entrada" | jqr '.role // empty')"
  # Rótulo de exibição (spec 004, D2): o campo `rotulo` da entrada ou, sem ele, a própria chave.
  rotulo="$(printf '%s' "$entrada" | jqr '.rotulo // empty')"
  [ -n "$rotulo" ] || rotulo="$papel"
  [ -n "$tier" ] || tier="$(printf '%s' "$entrada" | jqr '.tier // empty')"
  [ "$forma" != subagente ] ||
    die "$papel é subagente do Orchestrator no modo Orca: não sobe worker (convoque como subagente)" 2
  [ "$forma" = worker ] || die "orca.papeis[$papel].forma inválida: '$forma' (worker ou subagente)" 2
  case "$familia" in claude|codex) ;; *) die "orca.papeis[$papel].familia inválida: '$familia'" 2 ;; esac
  if [ "$contingencia" -eq 1 ]; then
    [ "$familia" = codex ] || die "--contingencia-claude só vale para papel em Codex ($papel já é $familia)" 2
    familia=claude
  fi
  [ -n "$tier" ] || die "orca.papeis[$papel] sem tier" 2
  [ -n "$role_arq" ] && [ -f "$ROOT/agents/$role_arq" ] || die "role ausente para $papel: agents/$role_arq" 2
  [ -n "$dir" ] || die "--dir é obrigatório" 2
  [ -n "$nota" ] || die "--nota é obrigatório" 2
  [ -n "$titulo" ] || die "--titulo é obrigatório" 2
  [ -f "$nota" ] && [ -r "$nota" ] || die "nota ilegível: $nota" 2
  [ -d "$dir" ] && git -C "$dir" rev-parse --git-dir >/dev/null 2>&1 || die "--dir fora de um repo git: $dir" 2
  dir="$(CDPATH='' cd -- "$dir" >/dev/null && pwd)"

  # Modelo e esforço: entrada <familia>/<tier> de orca.tiers no karazhan.json do cwd; sem entrada, nada.
  local kz=".claude/specs/karazhan.json" chave="$familia/$tier" modelo="" esforco=""
  if [ -f "$kz" ]; then
    jq -e 'type == "object"' "$kz" >/dev/null 2>&1 || die "karazhan.json inválido: $kz" 2
    jq -e --arg k "$chave" '.orca.tiers[$k] // {} | type == "object" and
      ([.model, .effort] | all(. == null or type == "string"))' "$kz" >/dev/null 2>&1 ||
      die "orca.tiers[$chave] inválido em $kz: model e effort têm de ser string" 2
    modelo="$(jqr --arg k "$chave" '.orca.tiers[$k].model // empty' "$kz")"
    esforco="$(jqr --arg k "$chave" '.orca.tiers[$k].effort // empty' "$kz")"
  fi
  # Valor que começa com "-" viraria opção do orca (por exemplo, uma flag de bypass): recusado.
  case "$modelo" in -*) die "orca.tiers[$chave].model inválido: $modelo" 2 ;; esac
  case "$esforco" in -*) die "orca.tiers[$chave].effort inválido: $esforco" 2 ;; esac

  local bloco
  bloco="$(bloco_retorno)"
  [ -n "$bloco" ] || die "bloco \"Retorno no Orca\" ausente em $ROOT/references/orca.md" 2

  # Spec-file: role com <SK> trocado, nota e bloco de retorno, nesta ordem.
  local spec role link
  link="$(sk_link)"
  role="$(cat "$ROOT/agents/$role_arq")"
  spec="$(mktemp "${TMPDIR:-/tmp}/sdd-spec.XXXXXX")"
  SPEC_TMP="$spec"
  trap 'rm -f "$SPEC_TMP"' EXIT
  {
    troca_sk "$role" "$link"
    printf '\n\n'
    cat <"$nota"
    printf '\n%s\n' "$bloco"
  } >"$spec"

  [ "$familia" != codex ] || avisa_execpolicy

  # Nome de exibição no worktree: o worker-start recusa --display-name em worktree existente (D3).
  # O Architect trabalha no checkout do Orchestrator (D3): renomear o worktree trocaria o nome do card
  # do próprio Orchestrator, então o nome dele fica só no equipe.md.
  local out rc=0
  if [ "$papel" = Architect ]; then
    printf 'aviso: o Architect usa o checkout do Orchestrator; o worktree não é renomeado e o nome %s fica só no equipe.md.\n' \
      "$nome" >&2
  else
    out="$(com_prazo "$(orca_prazo)" orca worktree set --worktree "path:$dir" --display-name "$nome · $rotulo" \
      --environment local </dev/null 2>&1)" || rc=$?
    if [ "$rc" -ne 0 ]; then
      printf 'aviso: orca worktree set falhou (exit %s); o worker sobe sem o nome no worktree.\n' "$rc" >&2
      [ -z "$out" ] || printf '%s\n' "$out" >&2
    fi
  fi

  set -- --spec-file "$spec" --agent "$familia" --worktree "path:$dir" --task-title "$titulo $rotulo"
  [ -z "$modelo" ] || set -- "$@" --model "$modelo"
  [ -z "$esforco" ] || set -- "$@" --effort "$esforco"
  o_json "$(orca_prazo_longo)" orchestration worker-start "$@"
  local disp
  disp="$(printf '%s' "$OJSON" | jqr 'first(.. | objects | select(has("dispatchId")) | .dispatchId) // empty')"
  [ -n "$disp" ] || o_falhou "orca orchestration worker-start: resposta sem dispatchId: $OJSON"
  printf '%s\n%s\n' "$nome" "$disp"
}

if [ "$(sdd_modo)" = orca ]; then
  . "$ROOT/lib/orca.sh"
  recrutar_orca "$@"
  exit 0
fi

# O UIUX Reviewer (spec 004, D2) não existe no Maestri: ali ele roda como subagente do Orchestrator.
[ "${1:-}" != uiux-reviewer ] ||
  die "uiux-reviewer não sobe no Maestri: o UIUX Reviewer roda como subagente da sessão do Orchestrator" 2
[ $# -ge 2 ] || die "$AJUDA" 2
papel="$1"
nome="$2"
shift 2
case "$papel" in
  Architect) icone=pencil.and.ruler; cor=purple ;;
  Builder) icone=hammer; cor=orange ;;
  Reviewer) icone=shield.checkered; cor=red ;;
  "Git Manager") icone=gearshape; cor=cyan ;;
  *) die "papel inválido: $papel (use Architect, Builder, Reviewer ou Git Manager)" 2 ;;
esac
[ -n "$nome" ] || die "nome vazio" 2

m_carregar
preset=""
dir=""
nota=""
timeout="$TIMEOUT_RECRUTAR"
intervalo="$INTERVALO"
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage "$AJUDA" ;;
    --preset|--dir|--nota|--timeout|--intervalo)
      [ $# -ge 2 ] || die "$1 exige um valor" 2
      case "$1" in
        --preset) preset="$2" ;;
        --dir) dir="$2" ;;
        --nota) nota="$2" ;;
        --timeout) timeout="$2" ;;
        --intervalo) intervalo="$2" ;;
      esac
      shift 2
      ;;
    *) die "argumento desconhecido: $1" 2 ;;
  esac
done
[ -n "$preset" ] || die "--preset é obrigatório" 2
[ -n "$dir" ] || die "--dir é obrigatório" 2
[ -n "$nota" ] || die "--nota é obrigatório" 2
[ -f "$nota" ] && [ -r "$nota" ] || die "nota ilegível: $nota" 2
[ -d "$dir" ] && git -C "$dir" rev-parse --git-dir >/dev/null 2>&1 || die "--dir fora de um repo git: $dir" 2
num_ok "$timeout" || die "--timeout inválido: $timeout" 2
num_ok "$intervalo" || die "--intervalo inválido: $intervalo" 2
num_ok "$JANELA" || die "maestri.janela inválido no config" 2

# .maestri/ uma vez no info/exclude comum (vale para worktree ligado).
exclude="$(git -C "$dir" rev-parse --git-path info/exclude)"
case "$exclude" in /*) ;; *) exclude="$dir/$exclude" ;; esac
mkdir -p "$(dirname "$exclude")"
if ! grep -qxF '.maestri/' "$exclude" 2>/dev/null; then
  if [ -s "$exclude" ] && [ -n "$(tail -c 1 "$exclude")" ]; then printf '\n' >> "$exclude"; fi
  printf '.maestri/\n' >> "$exclude"
fi

# Nome final só pelo stdout do recruit: o stderr não decide para qual agente vão nota, connect e check.
errf="$(mktemp)"
rrc=0
out="$(maestri recruit "$nome" --preset "$preset" --role "$papel" --dir "$dir" --icon "$icone" --color "$cor" 2>"$errf")" \
  || rrc=$?
err="$(cat "$errf")"
rm -f "$errf"
if [ "$rrc" -ne 0 ]; then
  [ -n "$out" ] && [ -n "$err" ] && out="$out"$'\n'
  m_falhou "$out$err"
fi

final="$(printf '%s\n' "$out" | grep -oE "$(re_escape "$nome") #[0-9]+" | head -n 1 || true)"
if [ -z "$final" ]; then
  if printf '%s\n' "$out" | grep -qF -- "$nome"; then
    final="$nome"
  else
    m_falhou "nome final ausente na saída do recruit: $out"
  fi
fi

out="$(maestri note create --name "tasks-$final" "$(cat "$nota")" 2>&1)" || m_falhou "$out"
out="$(maestri connect "$final" "tasks-$final" 2>&1)" || m_falhou "$out"

rc=0
m_esperar "$final" "$timeout" "$intervalo" 1 || rc=$?
printf '%s\n' "$final"
[ "$rc" -eq 0 ] || m_linhas_stderr
exit "$rc"
