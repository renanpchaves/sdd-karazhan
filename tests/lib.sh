#!/usr/bin/env bash
# Helpers de teste compartilhados. Uso: . "$(dirname "$0")/lib.sh"
set -eu

PWD_PLUGIN="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." >/dev/null && pwd)"
export PWD_PLUGIN
CDPATH='' cd -- "$PWD_PLUGIN" >/dev/null
TMP="$(mktemp -d)"
export TMP
trap 'rm -rf "$TMP"' EXIT
# Link estável da skill (inventario.sh) dentro do $TMP: nenhum teste cria o link no HOME real.
SDD_SK_LINK="$TMP/sdd-karazhan/sk"
export SDD_SK_LINK
# maestri falso na frente do PATH: nenhum teste consulta o canvas real (lista vazia, exit 0).
# Testes que precisam de outro comportamento põem o próprio stub antes deste.
mkdir -p "$TMP/maestri-falso"
printf '#!/bin/sh\nexit 0\n' > "$TMP/maestri-falso/maestri"
chmod +x "$TMP/maestri-falso/maestri"
# orca falso noutro diretório (um teste que tira do PATH os diretórios com maestri não o perde):
# nenhum teste chama o orca real, mesmo dentro de uma sessão do Orca (exit 0; listas vazias em JSON válido).
mkdir -p "$TMP/orca-falso"
cat > "$TMP/orca-falso/orca" <<'ORCA'
#!/bin/sh
case "$1 ${2:-}" in
  "orchestration worker-list") echo '{"ok":true,"result":{"workers":[]}}' ;;
  "terminal list") echo '{"ok":true,"result":{"terminals":[]}}' ;;
  "worktree list") echo '{"ok":true,"result":{"worktrees":[]}}' ;;
esac
exit 0
ORCA
chmod +x "$TMP/orca-falso/orca"
PATH="$TMP/orca-falso:$TMP/maestri-falso:$PATH"
export PATH
# Modo fixo em maestri: a detecção (sdd_modo) não consulta orca nem maestri. Teste de outro modo passa SDD_MODO.
SDD_MODO=maestri
export SDD_MODO

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

assert_eq() { # <esperado> <obtido> <msg>
  [ "$1" = "$2" ] || fail "$3 (esperado '$1', obtido '$2')"
}

assert_contains() { # <texto> <trecho> <msg>
  case "$1" in
    *"$2"*) ;;
    *) fail "$3 (trecho '$2' ausente em '$1')" ;;
  esac
}

assert_exit() { # <código> <cmd...>
  local esperado="$1" rc=0
  shift
  "$@" >/dev/null 2>&1 || rc=$?
  [ "$rc" -eq "$esperado" ] || fail "exit $rc, esperado $esperado: $*"
}

# sed_i <expr> <arquivo>: edição in-place portátil (sem sed -i, que difere entre GNU e BSD).
sed_i() { sed "$1" "$2" > "$2.tmp" && mv "$2.tmp" "$2"; }

# fixture_repo [padrao|plano] -> cria repo git em $TMP, com commit inicial; imprime o caminho
fixture_repo() {
  local tipo="${1:-padrao}" dir
  dir="$(mktemp -d "$TMP/repo.XXXXXX")"
  (
    CDPATH='' cd -- "$dir" >/dev/null
    git init -q -b main
    git config user.email "teste@example.com"
    git config user.name "Teste"
    git config core.autocrlf false
    # Commits de teste sem assinatura, mesmo com commit.gpgsign global.
    git config commit.gpgsign false
    case "$tipo" in
      padrao)
        mkdir -p pkg tests deploy config
        : > pkg/__init__.py
        for m in cli coleta envio relatorio; do
          printf 'def main():\n    return "%s"\n' "$m" > "pkg/$m.py"
        done
        printf 'from pkg import cli\n\n\ndef test_cli():\n    assert cli.main() == "cli"\n' > tests/test_cli.py
        printf '<?xml version="1.0"?>\n<plist version="1.0"><dict><key>Label</key><string>com.exemplo.x</string></dict></plist>\n' > deploy/com.exemplo.x.plist
        printf '#!/usr/bin/env bash\npython -m pkg.cli "$@"\n' > run.sh
        printf '#!/usr/bin/env bash\npip install -r requirements.txt\n' > setup.sh
        printf 'DEBUG = False\n' > config/settings.py
        chmod +x run.sh setup.sh
        ;;
      plano)
        printf 'print("ola")\n' > script.py
        printf '# Projeto plano\n' > README.md
        ;;
      *) echo "fixture_repo: tipo desconhecido '$tipo'" >&2; exit 2 ;;
    esac
    git add -A
    git -c commit.gpgsign=false commit -q -m "inicial"
  )
  echo "$dir"
}
