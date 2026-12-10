#!/usr/bin/env bash
# Hook PreToolUse do Claude Code (Edit|Write|MultiEdit|NotebookEdit). Lê o JSON do stdin.
# Age só se houver papel (<git-dir>/sdd-role ou .sdd-role) subindo do cwd. Bloquear = exit 2 com o motivo em stderr.
# Autocontido: usa ../lib/guard.sh e ../lib/tasks.sh a partir de si mesmo, sem depender do
# root= do papel. A regra de alvo fica em lib/guard.sh, compartilhada com o bash-guard.sh.
set -f  # os globs de paths nunca são expandidos pelo shell

lib="$(dirname "$0")/../lib"

# guardado <dir>: 0 se dir está num worktree com papel (só para falhar fechado sem jq ou sem lib).
guardado() {
  local g t
  g="$(git -C "$1" rev-parse --absolute-git-dir 2>/dev/null || true)"
  t="$(git -C "$1" rev-parse --show-toplevel 2>/dev/null || true)"
  [ -f "$1/.sdd-role" ] || { [ -n "$g" ] && [ -f "$g/sdd-role" ]; } || { [ -n "$t" ] && [ -f "$t/.sdd-role" ]; }
}

if ! jq -n . >/dev/null 2>&1; then
  # Sem jq não dá para ler o JSON: bloqueia só se o cwd do processo estiver num worktree guardado.
  if guardado "$PWD"; then
    echo "path-guard: jq ausente" >&2
    exit 2
  fi
  exit 0
fi

entrada="$(cat)"
campo_json() { printf '%s' "$entrada" | jq -r "$1 // empty" 2>/dev/null | tr -d '\r'; }

tool="$(campo_json .tool_name)"
case "$tool" in Edit|Write|MultiEdit|NotebookEdit) ;; *) exit 0 ;; esac

# Sem os helpers não dá para decidir: fail-closed onde houver papel.
falta=""
for f in tasks.sh guard.sh; do
  [ -f "$lib/$f" ] || { falta="lib/$f"; break; }
done
if [ -n "$falta" ]; then
  c="$(campo_json .cwd)"
  if guardado "${c:-.}"; then
    echo "path-guard: $falta ausente" >&2
    exit 2
  fi
  exit 0
fi
. "$lib/guard.sh"
. "$lib/tasks.sh"

cwd="$(norm "$(campo_json .cwd)")"
[ -n "$cwd" ] || exit 0
top="$(guard_raiz "$cwd")"
[ -n "$top" ] || exit 0

arq="$(campo_json .tool_input.file_path)"
# NotebookEdit traz o caminho em notebook_path.
[ -n "$arq" ] || arq="$(campo_json .tool_input.notebook_path)"
[ -n "$(norm "$arq")" ] || exit 0

motivo="$(guard_alvo "$(guard_papel "$top")" "$top" "$(guard_abs "$cwd" "$arq")")" && exit 0
echo "path-guard: $motivo" >&2
exit 2
