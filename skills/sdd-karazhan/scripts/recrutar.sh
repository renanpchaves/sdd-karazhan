#!/usr/bin/env bash
# recrutar.sh <Papel> <Nome> --preset <p> --dir <dir> --nota <arquivo> [--timeout s] [--intervalo s]
# Recruta o agente no Maestri com role, ícone e cor do papel; cria a nota tasks-<nome final> com o
# conteúdo do arquivo; conecta; lê a tela até ocioso, mandando só as teclas da tabela `maestri.telas`
# do config.json (uma vez por tela). Imprime o nome final na primeira linha do stdout em 0, 4 e 5.
# Saídas: 0 ok; 2 argumento inválido (sem chamar o maestri); 3 comando do maestri falhou;
# 4 tela que pede decisão; 5 timeout. Em 4 e 5, as últimas linhas da tela vão para o stderr.
. "$(dirname "$0")/../lib/common.sh"
. "$ROOT/lib/maestri.sh"

AJUDA="uso: recrutar.sh <Architect|Builder|Reviewer|Git Manager> <Nome> --preset <p> --dir <dir> --nota <arquivo> [--timeout s] [--intervalo s]"
case "${1:-}" in -h|--help) usage "$AJUDA" ;; esac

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
