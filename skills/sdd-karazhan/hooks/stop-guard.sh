#!/usr/bin/env bash
# Hook Stop/SubagentStop do Claude Code: confere o estado do worktree no fim do turno (spec D6).
# Lê o JSON do stdin. Com algo fora da regra do papel, sai 0 com {"decision":"block","reason":…}.
# Sem jq, sem papel ou com stop_hook_active: deixa parar (o wp-check.sh segura no merge).
set -f  # os globs de paths nunca são expandidos pelo shell

lib="$(dirname "$0")/../lib"
jq -n . >/dev/null 2>&1 || exit 0
. "$lib/guard.sh" && . "$lib/tasks.sh" || exit 0

entrada="$(cat)"
[ "$(printf '%s' "$entrada" | jq -r '.stop_hook_active // false' 2>/dev/null)" = "true" ] && exit 0
cwd="$(printf '%s' "$entrada" | jq -r '.cwd // empty' 2>/dev/null)"
cwd="${cwd%$'\r'}"
# A barra invertida é separador só em caminho com letra de unidade; fora dele é parte do nome.
case "$cwd" in
  [A-Za-z]:*) cwd="$(norm "$cwd")" ;;
  *) while [ "${#cwd}" -gt 1 ] && [ "${cwd%/}" != "$cwd" ]; do cwd="${cwd%/}"; done ;;
esac
[ -n "$cwd" ] || exit 0
top="$(guard_raiz "$cwd")"
[ -n "$top" ] || exit 0
rf="$(guard_papel "$top")"

# alterados: status (sem ignorados) mais o que a branch feat/<X>-WP-NN já commitou desde feat/<X>,
# um nome por registro terminado em NUL (nome com quebra de linha ou aspas chega inteiro).
alterados() {
  local r br base
  git -C "$top" status --porcelain=v1 -z --untracked-files=all --no-renames 2>/dev/null |
    while IFS= read -r -d '' r; do printf '%s\0' "${r:3}"; done
  # Ref completa: uma tag de mesmo nome não torna a branch ambígua.
  br="$(git -C "$top" symbolic-ref -q HEAD 2>/dev/null || true)"
  case "$br" in
    refs/heads/feat/*-WP-[0-9]*)
      base="${br%-WP-*}"
      git -C "$top" rev-parse --verify -q "$base" >/dev/null &&
        git -C "$top" diff --name-only -z --no-renames "$base...HEAD" -- 2>/dev/null
      ;;
  esac
  return 0
}

role="$(guard_role "$rf")"
fora=""
n=0
while IFS= read -r -d '' rel; do
  case "$rel" in
    ''|.claude/*|__pycache__/*|*/__pycache__/*|.pytest_cache/*|*/.pytest_cache/*|.ruff_cache/*|*/.ruff_cache/*|*.pyc) continue ;;
  esac
  case "$role" in
    rev|ui) ;;
    *) guard_regra_bld "$rf" "$rel" && continue ;;
  esac
  n=$((n + 1))
  [ "$n" -le 20 ] && fora="${fora:+$fora, }$rel"
done < <(alterados | sort -zu)
[ "$n" -gt 0 ] || exit 0
[ "$n" -gt 20 ] && fora="$fora e mais $((n - 20))"

case "$role" in
  rev) msg="o Reviewer não deixa arquivo no worktree: $fora. Apague ou desfaça antes de terminar." ;;
  ui) msg="o UIUX Reviewer não deixa arquivo no worktree: $fora. Apague ou desfaça antes de terminar." ;;
  *) msg="fora dos paths da $(guard_campo "$rf" wp): $fora. Desfaça antes de terminar (git checkout -- <arquivo> ou apague o que criou)." ;;
esac
jq -nc --arg r "sdd-karazhan: $msg" '{decision: "block", reason: $r}'
