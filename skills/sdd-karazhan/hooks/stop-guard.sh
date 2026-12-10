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
cwd="$(norm "$(printf '%s' "$entrada" | jq -r '.cwd // empty' 2>/dev/null | tr -d '\r')")"
[ -n "$cwd" ] || exit 0
top="$(guard_raiz "$cwd")"
[ -n "$top" ] || exit 0
rf="$(guard_papel "$top")"

# Alterados: status (sem ignorados) mais o que a branch feat/<X>-WP-NN já commitou desde feat/<X>.
lista="$(git -C "$top" status --porcelain=v1 -z --untracked-files=all --no-renames 2>/dev/null | tr '\0' '\n' | cut -c4-)"
br="$(git -C "$top" symbolic-ref --short -q HEAD 2>/dev/null || true)"
case "$br" in
  feat/*-WP-[0-9]*)
    base="${br%-WP-*}"
    if git -C "$top" rev-parse --verify -q "refs/heads/$base" >/dev/null; then
      lista="$lista
$(git -C "$top" diff --name-only --no-renames "$base...HEAD" 2>/dev/null)"
    fi
    ;;
esac

role="$(guard_role "$rf")"
fora=""
n=0
while IFS= read -r rel; do
  case "$rel" in
    ''|.claude/*|__pycache__/*|*/__pycache__/*|.pytest_cache/*|*/.pytest_cache/*|.ruff_cache/*|*/.ruff_cache/*|*.pyc) continue ;;
  esac
  case "$role" in
    rev|ui) ;;
    *) guard_regra_bld "$rf" "$rel" && continue ;;
  esac
  n=$((n + 1))
  [ "$n" -le 20 ] && fora="${fora:+$fora, }$rel"
done <<EOT
$(printf '%s\n' "$lista" | sort -u)
EOT
[ "$n" -gt 0 ] || exit 0
[ "$n" -gt 20 ] && fora="$fora e mais $((n - 20))"

case "$role" in
  rev) msg="o Reviewer não deixa arquivo no worktree: $fora. Apague ou desfaça antes de terminar." ;;
  ui) msg="o UIUX Reviewer não deixa arquivo no worktree: $fora. Apague ou desfaça antes de terminar." ;;
  *) msg="fora dos paths da $(guard_campo "$rf" wp): $fora. Desfaça antes de terminar (git checkout -- <arquivo> ou apague o que criou)." ;;
esac
jq -nc --arg r "sdd-karazhan: $msg" '{decision: "block", reason: $r}'
