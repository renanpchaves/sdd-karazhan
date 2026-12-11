#!/usr/bin/env bash
# Funções comuns dos hooks de guarda (path-guard.sh e bash-guard.sh). Uso: . "<skill>/lib/guard.sh"
# Pode ser carregado sozinho: não executa nada ao carregar e não depende de common.sh.
# guard_regra_bld usa glob_match de lib/tasks.sh, que o hook carrega antes. Roda em bash 3.2.

# canon <path>: colapsa "//", remove segmentos "." e "./" inicial, até estabilizar.
canon() {
  local p="$1" n
  while :; do
    n="$(printf '%s' "$p" | sed 's|//*|/|g; s|/\./|/|g; s|^\./||; s|/\.$||')"
    [ "$n" != "$p" ] || break
    p="$n"
  done
  printf '%s' "$p"
}

# norm <path>: barras normais, sem "/" final.
norm() {
  local p
  p="$(printf '%s' "$1" | tr '\134' '/')"
  while [ "${#p}" -gt 1 ] && [ "${p%/}" != "$p" ]; do p="${p%/}"; done
  printf '%s' "$p"
}

# guard_gitdir <D>: diretório git de D sem chamar o git (D/.git, ou o "gitdir:" do arquivo D/.git).
guard_gitdir() {
  local g
  if [ -d "$1/.git" ]; then printf '%s' "$1/.git"; return 0; fi
  [ -f "$1/.git" ] || return 1
  g="$(sed -n 's/^gitdir: *//p' "$1/.git" | head -n 1 | tr -d '\r')"
  [ -n "$g" ] || return 1
  case "$g" in /*|[A-Za-z]:/*) ;; *) g="$1/$g" ;; esac
  printf '%s' "$g"
}

# guard_papel <raiz>: arquivo do papel: <git-dir>/sdd-role, senão <raiz>/.sdd-role (legado); vazio sem papel.
guard_papel() {
  local g
  if g="$(guard_gitdir "$1")" && [ -f "$g/sdd-role" ]; then printf '%s' "$g/sdd-role"; return 0; fi
  if [ -f "$1/.sdd-role" ]; then printf '%s' "$1/.sdd-role"; fi
  return 0
}

# guard_raiz <cwd normalizado>: sobe do cwd até / e devolve o primeiro diretório com papel;
# vazio sem papel. Um .git sem papel (repo aninhado) não para a busca.
guard_raiz() {
  local d="$1"
  while :; do
    if [ -n "$(guard_papel "$d")" ]; then printf '%s' "$d"; return 0; fi
    case "$d" in */*) d="${d%/*}" ;; *) return 0 ;; esac
  done
}

# guard_campo <role_file> <chave>: valor da primeira linha "chave=", sem CR.
guard_campo() { grep "^$2=" "$1" | head -n 1 | cut -d= -f2- | tr -d '\r'; }

# guard_role <role_file>: role sem espaços/CR, em minúsculas. rev (Reviewer) e ui (UIUX Reviewer)
# não escrevem nada; qualquer outro role (bld ou o legado eng) segue as regras do Builder.
guard_role() { guard_campo "$1" role | tr -d '[:space:]' | tr 'A-Z' 'a-z'; }

# guard_abs <cwd> <alvo>: alvo normalizado, absoluto (relativo vale a partir do cwd) e canônico.
guard_abs() {
  local a
  a="$(norm "$2")"
  case "$a" in
    /*|[A-Za-z]:/*) ;;
    *) a="$1/$a" ;;
  esac
  canon "$a"
}

# guard_rel <abs> <top>: caminho relativo à raiz; fora dela, devolve o próprio abs.
# Letra de drive ignora maiúsculas (C:/ vs c:/).
guard_rel() {
  local arq="$1" top="$2" rel="$1"
  case "$arq" in
    "$top"/*) rel="${arq#"$top"/}" ;;
    [A-Za-z]:/*)
      if [ "$(printf '%s' "${arq:0:${#top}}" | tr 'A-Z' 'a-z')" = "$(printf '%s' "$top" | tr 'A-Z' 'a-z')" ] && [ "${arq:${#top}:1}" = "/" ]; then
        rel="${arq:$((${#top} + 1))}"
      fi
      ;;
  esac
  canon "$rel"
}

# guard_dentro <rel>: 0 se rel está dentro do worktree (relativo e sem "..").
guard_dentro() {
  case "$1" in
    /*|[A-Za-z]:/*|..|../*|*/..|*/../*) return 1 ;;
  esac
  return 0
}

# guard_regra_bld <role_file> <rel>: regras do Builder, na ordem do path-guard.
# Retorna 0 (permitido), 1 (.git ou .sdd-role), 2 (tests/aceite) ou 3 (fora dos paths/worktree).
guard_regra_bld() {
  local rf="$1" rel="$2" min aceite paths globs g
  min="$(printf '%s' "$rel" | tr 'A-Z' 'a-z')"
  # Em qualquer nível: um .sdd-role ou .git num subdiretório seria achado antes pela busca do papel.
  case "$min" in .sdd-role|*/.sdd-role|.git|.git/*|*/.git|*/.git/*) return 1 ;; esac
  # tests/aceite é do Architect: o Builder não escreve ali, mesmo que paths case.
  aceite="$(guard_campo "$rf" aceite)"
  if [ -n "$aceite" ] && glob_match "$(printf '%s' "$aceite" | tr 'A-Z' 'a-z')" "$min"; then
    return 2
  fi
  # Absoluto restante (fora do worktree) ou com ".." não é confiável.
  guard_dentro "$rel" || return 3
  paths="$(guard_campo "$rf" paths)"
  globs="$(printf '%s\n' "$paths" | tr ',' '\n' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | grep -v '^$' || true)"
  while IFS= read -r g; do
    [ -n "$g" ] || continue
    if glob_match "$g" "$rel"; then return 0; fi
  done <<EOT
$globs
EOT
  return 3
}

# guard_sp <abs>: sem o componente /private do início (no macOS /private/var e /var são o mesmo lugar).
guard_sp() { case "$1" in /private/*) printf '%s' "${1#/private}" ;; *) printf '%s' "$1" ;; esac; }

# guard_tmp <abs>: 0 se está sob /tmp ou $TMPDIR (com ou sem /private) e não tem "..".
guard_tmp() {
  local a t
  a="$(guard_sp "$1")"
  case "/$1/" in */../*) return 1 ;; esac
  t="$(norm "${TMPDIR:-/tmp}")"
  t="$(guard_sp "$t")"
  case "$a" in /tmp/*) return 0 ;; esac
  [ -n "$t" ] && [ "$t" != "/" ] && case "$a" in "$t"/*) return 0 ;; esac
  return 1
}

# guard_alvo <role_file> <raiz> <abs>: regra comum de alvo das duas guardas (spec D2).
# 0 se pode escrever; senão 1, com o motivo no stdout.
guard_alvo() {
  local rf="$1" top="$2" abs="$3" rel rc=0 mk
  case "$abs" in /dev/null|/dev/stdout|/dev/stderr|/dev/tty|/dev/fd/*) return 0 ;; esac
  # O papel e o marcador moram no diretório git, que pode estar sob um temporário (spec D1).
  mk="$(git -C "$top" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)/sdd-guardados"
  case "$(guard_sp "$abs" | tr 'A-Z' 'a-z')" in
    "$(guard_sp "$rf" | tr 'A-Z' 'a-z')"|"$(guard_sp "$mk" | tr 'A-Z' 'a-z')") echo "o papel é protegido: $abs"; return 1 ;;
  esac
  # Sem o /private, um alvo dentro da raiz não passa como temporário.
  rel="$(guard_rel "$(guard_sp "$abs")" "$(guard_sp "$top")")"
  if ! guard_dentro "$rel"; then
    guard_tmp "$abs" && return 0
    echo "fora do worktree: $abs"; return 1
  fi
  guard_regra_bld "$rf" "$rel" || rc=$?
  case "$rc" in
    1) case "$(printf '%s' "$rel" | tr 'A-Z' 'a-z')" in *.sdd-role) echo ".sdd-role é protegido" ;; *) echo ".git é protegido" ;; esac
       return 1 ;;
    2) echo "$rel — tests/aceite é do Architect"; return 1 ;;
  esac
  git -C "$top" check-ignore -q -- "$rel" 2>/dev/null && return 0
  case "$(guard_role "$rf")" in
    rev) echo "Reviewer não edita arquivos"; return 1 ;;
    ui) echo "UIUX Reviewer não edita arquivos"; return 1 ;;
  esac
  [ "$rc" -eq 0 ] && return 0
  echo "fora dos paths da $(guard_campo "$rf" wp): $rel"; return 1
}
