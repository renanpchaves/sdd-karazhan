#!/usr/bin/env bash
# worktree.sh wp NNN-slug WP-NN --paths <csv>
# worktree.sh rev NNN-slug
# worktree.sh ui NNN-slug
# Cria o worktree de uma WP (branch feat/NNN-slug-WP-NN), o do Reviewer ou o do UIUX Reviewer (desanexados), a partir de
# feat/NNN-slug, e imprime o caminho na primeira linha do stdout. Rodar no checkout principal; só o
# Git Manager roda (spec 003, D4).
# - Modo Orca (sdd_modo): `orca worktree create --name <repo>-NNN-slug-<WP-NN|rev|ui> --branch ... --base-branch
#   feat/NNN-slug --parent-worktree active --setup skip`; o caminho vem de result.worktree.path. O do Reviewer
#   leva a branch feat/NNN-slug-rev e o do UIUX Reviewer feat/NNN-slug-ui; os dois são desanexados em seguida.
# - Modos Maestri e subagente: `git worktree add` em <repo>/.worktrees/WP-NN, <repo>/.worktrees/rev ou
#   <repo>/.worktrees/ui (os dois últimos desanexados).
# Nos dois: guard-install.sh (bld com WP e paths; rev; ui) e setup.sh do worktree, se existir. As saídas deles
# vão para o stderr.
# Exit: 0 ok; 2 argumento inválido ou feat/NNN-slug inexistente (nada é criado); 3 orca ou git worktree falhou
# (saída em stderr); 4 setup.sh falhou (o worktree fica criado e o caminho é impresso). Erro do
# guard-install.sh sai com o código dele.
. "$(dirname "$0")/../lib/common.sh"
. "$ROOT/lib/orca.sh"

AJUDA="uso: worktree.sh wp NNN-slug WP-NN --paths <csv> | worktree.sh rev NNN-slug | worktree.sh ui NNN-slug"
case "${1:-}" in -h|--help) usage "$AJUDA" ;; esac

tipo="${1:-}"
slug="${2:-}"
case "$tipo" in
  wp)
    [ "$#" -eq 5 ] && [ "$4" = --paths ] || die "$AJUDA"
    wp="$3"
    paths="$5"
    [[ $wp =~ ^WP-[0-9]+$ ]] || die "WP inválida: '$wp' (use WP-NN)"
    [ -n "$paths" ] || die "--paths vazio"
    ;;
  rev|ui)
    [ "$#" -eq 2 ] || die "$AJUDA"
    wp="-"
    paths=""
    ;;
  *) die "$AJUDA" ;;
esac
[[ $slug =~ ^[0-9]{3}-[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || die "slug inválido: '$slug' (use NNN-slug)"

need git
# Checkout principal: pai do diretório git comum (o mesmo de qualquer worktree do repo).
comum="$(git rev-parse --git-common-dir 2>/dev/null)" || die "não é um repositório git: $PWD"
principal="$(dirname "$(CDPATH='' cd -- "$comum" >/dev/null && pwd)")"
[ -d "$principal" ] || die "checkout principal não encontrado: $principal"
base="feat/$slug"
git -C "$principal" rev-parse -q --verify "refs/heads/$base" >/dev/null || die "branch base inexistente: $base"

if [ "$tipo" = wp ]; then
  sufixo="$wp"
  role=bld
else
  sufixo="$tipo"
  role="$tipo"
fi
branch="$base-$sufixo"
modo="$(sdd_modo)"

if [ "$modo" = orca ]; then
  caminho="$(o_worktree_create "$(basename "$principal")-$slug-$sufixo" "$branch" "$base")" || exit $?
  [ -d "$caminho" ] || o_falhou "orca worktree create: caminho inexistente: $caminho"
  if [ "$tipo" != wp ]; then
    git -C "$caminho" checkout -q --detach >&2 || die "git checkout --detach falhou em $caminho" 3
  fi
else
  caminho="$principal/.worktrees/$sufixo"
  if [ "$tipo" != wp ]; then
    git -C "$principal" worktree add -q --detach "$caminho" "$base" >&2 || die "git worktree add falhou: $caminho" 3
  else
    git -C "$principal" worktree add -q -b "$branch" "$caminho" "$base" >&2 || die "git worktree add falhou: $caminho" 3
  fi
fi

printf '%s\n' "$caminho"
bash "$ROOT/scripts/guard-install.sh" "$caminho" "$role" "$wp" "$paths" >&2
if [ -f "$caminho/setup.sh" ]; then
  (cd "$caminho" && bash ./setup.sh) </dev/null >&2 || die "setup.sh falhou em $caminho" 4
else
  echo "sem setup.sh em $caminho" >&2
fi
