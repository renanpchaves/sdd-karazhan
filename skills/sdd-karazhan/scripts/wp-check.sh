#!/usr/bin/env bash
# wp-check.sh WP-NN [--base <ref>] [--tasks <arquivo>] [--regressao|--tudo]
# Base padrão: feat/<NNN-slug> (slug tirado do caminho do tasks.md) se existir; senão a branch da WP
# (feat/NNN-slug-WP-NN, de HEAD ou da branch que aponta para HEAD desanexado) sem o sufixo -WP-NN;
# senão main, com aviso no resumo; se o ref não existir, o primeiro commit. Arquivos em .claude/ são ignorados em fora-dos-paths.
# Reúne evidência de uma WP para o Reviewer. Etapas: lint, testes, aceite, dry-run, diff, fora-dos-paths, aceite-intacto.
# aceite roda tests/aceite/test_wp<NN>_*.py da WP (sem nenhum test_wp*, tests/aceite inteiro);
# --regressao soma os das WPs pronto, já integradas (Reviewer, após o merge de integração);
# --tudo força o inteiro (pouso).
# ruff e pytest vêm do .venv do repo, se existir; senão do PATH. Com tests/run.sh, a etapa testes roda ele.
# aceite tem teto de $SDD_ACEITE_TETO s (padrão 120) por arquivo; dry-run só se o run.sh passa a flag (tem_dry_run).
# Cada etapa imprime "== <etapa>", a saída (últimas 30 linhas) e "<etapa>: ok|falha|ausente";
# o rodapé "== resumo" repete uma linha por etapa.
# Exit 0 se nenhuma etapa falhou e nada está fora dos paths, 1 caso contrário,
# 2 se a WP não existe, não tem Possui ou os argumentos são inválidos.
# Executar no worktree da feature (a raiz do git é usada).
. "$(dirname "$0")/../lib/common.sh"
. "$ROOT/lib/tasks.sh"

AJUDA="uso: wp-check.sh WP-NN [--base <ref>] [--tasks <arquivo>] [--regressao|--tudo]"
case "${1:-}" in -h|--help) usage "$AJUDA" ;; esac
need git
wp=""
base=""
tasks=""
tudo=0
com_regressao=0
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage "$AJUDA" ;;
    --base) [ $# -ge 2 ] || die "$AJUDA"; base="$2"; shift 2 ;;
    --tasks) [ $# -ge 2 ] || die "$AJUDA"; tasks="$2"; shift 2 ;;
    --tudo) tudo=1; shift ;;
    --regressao) com_regressao=1; shift ;;
    -*) die "opção desconhecida: $1
$AJUDA" ;;
    *) [ -z "$wp" ] || die "$AJUDA"; wp="$1"; shift ;;
  esac
done
[ -n "$wp" ] || die "$AJUDA"

top="$(git rev-parse --show-toplevel 2>/dev/null)" || die "não é um repositório git"
# --tasks relativo vale a partir do cwd de origem; resolver antes do cd.
# Barras invertidas (caminho Windows) viram "/" para o slug sair do caminho.
if [ -n "$tasks" ]; then
  tasks="$(printf '%s' "$tasks" | tr '\\' '/')"
  case "$tasks" in /*|[A-Za-z]:*) ;; *) tasks="$PWD/$tasks" ;; esac
fi
cd "$top"

if [ -z "$tasks" ]; then
  achados=""
  n=0
  for f in .claude/specs/current/*/tasks.md; do
    [ -f "$f" ] || continue
    achados="$f"
    n=$((n + 1))
  done
  [ "$n" -eq 1 ] || die "informe --tasks: $n tasks.md em .claude/specs/current/ (esperado exatamente 1)"
  tasks="$achados"
fi
[ -f "$tasks" ] || die "tasks não encontrado: $tasks"

wp_list "$tasks" | grep -qx "$wp" || die "$wp não existe em $tasks"
globs="$(wp_paths "$tasks" "$wp")" || exit 2

# Globs -> pathspecs do git (:(glob), com "dir/" virando "dir/**").
specs=()
while IFS= read -r g; do
  [ -n "$g" ] || continue
  g="${g#./}"
  g="${g#/}"
  case "$g" in */) g="$g**" ;; esac
  specs+=(":(glob)$g")
done <<EOT
$globs
EOT

# Base: --base; senão feat/<slug> (slug do caminho do tasks.md) se existir; senão a branch da WP
# (feat/NNN-slug-WP-NN) sem o sufixo; senão main, com aviso no resumo; se o ref não existir, o primeiro commit.
base_aviso=""
if [ -z "$base" ]; then
  slug=""
  case "/$tasks" in
    */.claude/specs/current/*/tasks.md)
      slug="/$tasks"
      slug="${slug#*/.claude/specs/current/}"
      slug="${slug%/tasks.md}"
      ;;
  esac
  case "$slug" in */*) slug="" ;; esac
  if [ -n "$slug" ] && git rev-parse --verify -q "feat/$slug^{commit}" >/dev/null 2>&1; then
    base="feat/$slug"
  else
    # Branch da WP: a de HEAD ou, com HEAD desanexado (worktree do Reviewer), a primeira feat/*-WP-NN que aponta para HEAD.
    ramo="$(git symbolic-ref --short -q HEAD 2>/dev/null || true)"
    if [ -z "$ramo" ]; then
      ramo="$(git for-each-ref --format='%(refname:short)' --points-at HEAD 'refs/heads/feat/*' 2>/dev/null \
        | while IFS= read -r r; do case "$r" in (feat/*-WP-[0-9][0-9]) echo "$r"; break ;; esac; done)"
    fi
    case "$ramo" in
      feat/*-WP-[0-9][0-9])
        cand="${ramo%-WP-[0-9][0-9]}"
        if git rev-parse --verify -q "$cand^{commit}" >/dev/null 2>&1; then base="$cand"; fi
        ;;
    esac
    if [ -z "$base" ]; then
      base="main"
      base_aviso="feat/${slug:-<slug>} ausente e branch fora do padrão feat/NNN-slug-WP-NN; o diff pode trazer commits de fora da WP"
    fi
  fi
fi
base_nota=" (base $base)"
[ -z "$base_aviso" ] || base_nota=" (base main: $base_aviso)"
if ! git rev-parse --verify -q "$base^{commit}" >/dev/null 2>&1; then
  primeiro="$(git rev-list --max-parents=0 HEAD | tail -1)"
  [ -n "$primeiro" ] || die "repositório sem commits"
  base_nota=" (base $base ausente; usando o primeiro commit ${primeiro:0:7})"
  base="$primeiro"
fi

resumo=""
falhou=0

# etapa <nome> <status> <saída>: imprime cabeçalho, saída e linha de status.
etapa() {
  local nome="$1" status="$2" saida="${3:-}" cab="${4:-}"
  echo "== $nome$cab"
  [ -z "$saida" ] || printf '%s\n' "$saida" | tail -n 30
  echo "$nome: $status"
  resumo="$resumo$nome: $status
"
  [ "$status" != falha ] || falhou=1
  return 0
}

# roda <cmd...>: executa, captura saída e define $saida e $rc (sem abortar com set -e).
roda() {
  rc=0
  saida="$("$@" 2>&1)" || rc=$?
}

# com_teto <s> <cmd...>: roda pelo timeout ou gtimeout com SIGKILL (teste que ignora TERM não passa do prazo);
# estourou = 1 se o prazo cortou (exit 124 ou 137 depois de <s> s; antes, é SIGKILL de outra origem).
# Sem nenhum dos dois, sem limite e $cab ganha " (sem timeout)".
com_teto() {
  local s="$1" to="" t0=$SECONDS
  shift
  estourou=0
  if command -v timeout >/dev/null 2>&1; then
    to=timeout
  elif command -v gtimeout >/dev/null 2>&1; then
    to=gtimeout
  fi
  if [ -n "$to" ]; then
    roda "$to" -s KILL "$s" "$@"
    case "$rc" in 124|137) [ $((SECONDS - t0)) -lt "$s" ] || estourou=1 ;; esac
  else
    roda "$@"
    cab="$cab (sem timeout)"
  fi
}

# ferramenta <nome>: a do .venv do repo, se existir; senão a do PATH; vazio se nenhuma.
ferramenta() {
  if [ -x ".venv/bin/$1" ]; then
    echo ".venv/bin/$1"
  elif [ -x ".venv/Scripts/$1.exe" ]; then
    echo ".venv/Scripts/$1.exe"
  elif command -v "$1" >/dev/null 2>&1; then
    echo "$1"
  fi
}
ruff_bin="$(ferramenta ruff)"
pytest_bin="$(ferramenta pytest)"

# lint
if [ -n "$ruff_bin" ]; then
  roda "$ruff_bin" check .
  etapa lint "$([ "$rc" -eq 0 ] && echo ok || echo falha)" "$saida"
else
  etapa lint ausente "ruff não encontrado"
fi

# testes
if [ -f tests/run.sh ]; then
  roda bash tests/run.sh
  etapa testes "$([ "$rc" -eq 0 ] && echo ok || echo falha)" "$saida"
elif [ -d tests ] && [ -n "$pytest_bin" ]; then
  # tests/aceite tem etapa própria, filtrada por WP.
  roda "$pytest_bin" -q --ignore=tests/aceite
  # exit 5 = nenhum teste coletado: não há evidência, não é falha.
  case "$rc" in 0) st=ok ;; 5) st=ausente ;; *) st=falha ;; esac
  etapa testes "$st" "$saida"
elif [ -d tests ]; then
  etapa testes ausente "tests/ existe, mas pytest não foi encontrado"
elif [ -f package.json ] && command -v npm >/dev/null 2>&1 \
  && [ "$(jq -r '.scripts.test // empty' package.json 2>/dev/null | tr -d '\r')" != "" ]; then
  roda npm test --silent
  etapa testes "$([ "$rc" -eq 0 ] && echo ok || echo falha)" "$saida"
else
  etapa testes ausente "sem tests/ nem script test em package.json"
fi

# aceite: o oráculo precisa rodar de verdade; skip, xfail ou nada coletado é falha.
# Skip e xfail só contam na linha de resumo do pytest (-rsx), não num caminho com "xfail".
# Por WP: tests/aceite/test_wp<nn>_*.py (nn = dois dígitos de WP-NN); com --regressao, mais os das
# WPs com lane pronto, já integradas em feat/<slug>. Nenhum test_wp* no diretório: tests/aceite inteiro.
# Há test_wp*, mas nenhum desta WP: falha. --tudo: tests/aceite inteiro (pouso do andar).

# arquivos_da_wp <WP-NN>: os tests/aceite/test_wp<nn>_*.py existentes, um por linha.
arquivos_da_wp() {
  local n="${1#[Ww][Pp]-}" f
  case "$n" in [0-9][0-9]) ;; *) return 0 ;; esac
  for f in tests/aceite/test_wp"$n"_*.py; do
    if [ -f "$f" ]; then echo "$f"; fi
  done
}

if [ -d tests/aceite ] && [ -z "$pytest_bin" ]; then
  etapa aceite falha "pytest ausente com oráculo presente"
elif [ -d tests/aceite ]; then
  alvo=()
  cab=""
  algum=0
  for f in tests/aceite/test_wp*.py; do
    if [ -f "$f" ]; then algum=1; break; fi
  done
  if [ "$tudo" -eq 1 ]; then
    alvo=(tests/aceite)
    cab=" (--tudo: tests/aceite inteiro)"
  elif [ "$algum" -eq 0 ]; then
    alvo=(tests/aceite)
    cab=" (nenhum test_wp* em tests/aceite: rodando o diretório inteiro)"
  else
    while IFS= read -r f; do
      if [ -n "$f" ]; then alvo+=("$f"); fi
    done <<EOT
$(arquivos_da_wp "$wp")
EOT
    if [ "${#alvo[@]}" -gt 0 ]; then
      regressao=""
      lista=""
      if [ "$com_regressao" -eq 1 ]; then lista="$(wp_list "$tasks")"; fi
      for w in $lista; do
        [ "$w" != "$wp" ] || continue
        lane="$(wp_field "$tasks" "$w" Lane 2>/dev/null | tr -d '`')" || lane=""
        case "$lane" in pronto*) ;; *) continue ;; esac
        achou=0
        while IFS= read -r f; do
          if [ -n "$f" ]; then alvo+=("$f"); achou=1; fi
        done <<EOT
$(arquivos_da_wp "$w")
EOT
        if [ "$achou" -eq 1 ]; then regressao="${regressao:+$regressao, }$w"; fi
      done
      cab=" ($wp${regressao:+; regressão: $regressao})"
    fi
  fi
  # Teto total = teto por arquivo × arquivos que a etapa roda (no modo diretório, os test_*.py e *_test.py dele).
  teto="${SDD_ACEITE_TETO:-120}"
  case "$teto" in *[!0-9]*) teto=0 ;; *) teto=$((10#$teto)) ;; esac
  narq=${#alvo[@]}
  if [ "${alvo[0]:-}" = tests/aceite ]; then
    narq=$(find tests/aceite -type f \( -name 'test_*.py' -o -name '*_test.py' \) | wc -l | tr -d ' ')
    [ "$narq" -gt 0 ] || narq=1
  fi
  if [ "${#alvo[@]}" -eq 0 ]; then
    etapa aceite falha "sem arquivo da WP (tests/aceite/test_wp${wp#[Ww][Pp]-}_*.py)"
  elif [ "$teto" -le 0 ]; then
    etapa aceite falha "SDD_ACEITE_TETO inválido: $SDD_ACEITE_TETO (esperado inteiro positivo, em segundos)" "$cab"
  else
    teto=$((teto * narq))
    com_teto "$teto" "$pytest_bin" "${alvo[@]}" -rsx -p no:cacheprovider
    st=ok
    [ "$rc" -eq 0 ] || st=falha
    if [ "$estourou" -eq 1 ]; then saida="$saida
teto de $teto s estourado"; fi
    if printf '%s\n' "$saida" | grep -Eq '^(SKIPPED|XFAIL)( |\[)'; then st=falha; fi
    etapa aceite "$st" "$saida" "$cab"
  fi
elif grep -q 'tests/aceite' "$(dirname "$tasks")/spec.md" 2>/dev/null; then
  etapa aceite falha "oráculo declarado na spec mas ausente"
else
  etapa aceite ausente "sem tests/aceite"
fi

# dry-run
if tem_dry_run; then
  cab=""
  com_teto 120 ./run.sh --dry-run
  etapa dry-run "$([ "$rc" -eq 0 ] && echo ok || echo falha)" "${saida:+$saida
}exit=$rc" "$cab"
else
  etapa dry-run ausente "sem run.sh com --dry-run"
fi

# diff
roda git -c core.quotepath=off diff --stat "$base...HEAD" -- "${specs[@]}"
etapa diff "$([ "$rc" -eq 0 ] && echo ok || echo falha)" "$saida" "$base_nota"

# fora-dos-paths
fora=""
rc=0
saida="$(git -c core.quotepath=off diff --name-only --no-renames "$base...HEAD" 2>/dev/null)" || rc=$?
if [ "$rc" -ne 0 ]; then
  etapa fora-dos-paths falha "$saida"
else
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    case "$f" in .claude/*) continue ;; esac
    dentro=0
    while IFS= read -r g; do
      [ -n "$g" ] || continue
      if glob_match "$g" "$f"; then dentro=1; break; fi
    done <<EOT
$globs
EOT
    [ "$dentro" -eq 1 ] || fora="${fora:+$fora
}$f"
  done <<EOT
$saida
EOT
  if [ -z "$fora" ]; then
    etapa fora-dos-paths ok ""
  else
    etapa fora-dos-paths falha "$fora"
  fi
fi

# aceite-intacto: tests/aceite é do Architect; qualquer mudança na WP reprova.
# Config do pytest também: pytest.ini, pytest.toml e .pytest.toml reprovam sempre.
# pyproject.toml, setup.cfg e tox.ini só reprovam se uma linha +/- é seção ou chave do pytest
# (dependência como "pytest>=8" passa); conftest.py só se mexe em hook de coleta ou skip/xfail
# (fixture comum passa).
cfg_pytest='^[+-][[:space:]]*(\[(tool\.pytest|tool:pytest|pytest)|(testpaths|addopts|python_files|python_classes|python_functions|pythonpath|norecursedirs|required_plugins|minversion|xfail_strict|usefixtures|filterwarnings)[[:space:]]*=)'
hook_coleta='^[+-].*(pytest_collection_modifyitems|pytest_ignore_collect|collect_ignore|pytest_pycollect|pytest_runtest_setup|mark\.skip|mark\.xfail|pytest\.skip|pytest\.xfail)'
rc=0
saida="$(git -c core.quotepath=off diff --name-only --no-renames "$base...HEAD" -- tests/aceite pytest.ini pytest.toml .pytest.toml 2>&1)" || rc=$?
# toca <regex> <arquivo...>: acrescenta a $saida cada arquivo cujo diff tem linha +/- que casa.
toca() {
  local re="$1" f hunks
  shift
  for f in "$@"; do
    hunks="$(git -c core.quotepath=off diff --no-color --no-ext-diff --no-renames "$base...HEAD" -- "$f" 2>/dev/null || true)"
    if printf '%s\n' "$hunks" | grep -Eq "$re"; then
      saida="${saida:+$saida
}$f"
    fi
  done
}
if [ "$rc" -eq 0 ]; then
  toca "$cfg_pytest" pyproject.toml setup.cfg tox.ini
  toca "$hook_coleta" conftest.py tests/conftest.py
fi
if [ "$rc" -eq 0 ] && [ -z "$saida" ]; then
  etapa aceite-intacto ok ""
else
  etapa aceite-intacto falha "$saida"
fi

echo "== resumo"
printf '%s' "$resumo"
[ -z "$base_aviso" ] || echo "base: main (aviso: $base_aviso)"
exit "$falhou"
