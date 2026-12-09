#!/usr/bin/env bash
# Funções comuns dos scripts que falam com o Orca (worktree.sh; recrutar.sh e delegar.sh no modo Orca).
# Uso, depois do common.sh: . "$ROOT/lib/orca.sh"
# Saídas usadas pelos scripts: 0 ok; 2 argumento inválido; 3 orca falhou (saída do orca em stderr).
# Toda chamada leva --environment local (o worker fala com o Orca da própria máquina) e roda com prazo
# (com_prazo): um orca travado não trava o script.

# Prazo, em segundos, de chamadas lentas ao orca, como `worktree create` ($SDD_ORCA_PRAZO_LONGO, padrão 120).
orca_prazo_longo() { printf '%s\n' "${SDD_ORCA_PRAZO_LONGO:-120}"; }

# o_falhou <saída>: imprime a saída do orca em stderr e sai 3.
o_falhou() {
  [ -z "$1" ] || printf '%s\n' "$1" >&2
  exit 3
}

# o_json <prazo> <args...>: roda `orca <args...> --environment local --json` com prazo e põe o stdout em
# OJSON. Sai 3 (o_falhou, com stdout e stderr do orca) se o orca sair diferente de 0, estourar o prazo,
# não devolver exatamente um objeto JSON (nada, lixo ou dois objetos) ou devolver "ok": false.
o_json() {
  local prazo="$1" err rc=0
  shift
  need orca jq
  err="$(mktemp)"
  OJSON="$(com_prazo "$prazo" orca "$@" --environment local --json </dev/null 2>"$err")" || rc=$?
  if [ "$rc" -eq 124 ]; then
    printf 'orca %s: sem resposta em %ss\n' "$*" "$prazo" >>"$err"
  fi
  if [ "$rc" -ne 0 ] || ! printf '%s' "$OJSON" |
    jq -es 'length == 1 and (.[0] | type == "object" and .ok != false)' >/dev/null 2>&1; then
    local tudo
    tudo="$({ [ -z "$OJSON" ] || printf '%s\n' "$OJSON"; cat "$err"; })"
    rm -f "$err"
    [ "$rc" -ne 0 ] || tudo="${tudo:-orca $*: resposta sem JSON válido}"
    o_falhou "$tudo"
  fi
  rm -f "$err"
}

# o_worktree_create <nome> <branch> <base>: cria o worktree pelo Orca, filho do worktree ativo, sem o
# setup do Orca (quem chama roda o setup.sh), e imprime o caminho (result.worktree.path). Sai 3 se falhar.
o_worktree_create() {
  local caminho
  o_json "$(orca_prazo_longo)" worktree create --name "$1" --branch "$2" --base-branch "$3" \
    --parent-worktree active --setup skip
  caminho="$(printf '%s' "$OJSON" | jqr '.result.worktree.path // empty')"
  [ -n "$caminho" ] || o_falhou "orca worktree create: resposta sem result.worktree.path: $OJSON"
  printf '%s\n' "$caminho"
}
