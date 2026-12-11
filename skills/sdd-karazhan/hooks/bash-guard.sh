#!/usr/bin/env bash
# Hook PreToolUse (Bash), guarda contra acidente e não fronteira de segurança (spec 005, D3): com papel, confere os
# alvos óbvios pela regra comum (guard_alvo); o resto é da conferência depois do fato. Barra = exit 2. Bash 3.2.
set -f  # alvos e paths são texto
lib="$(dirname "$0")/../lib"
barra() { echo "bash-guard: $1" >&2; exit 2; }
# Sem jq ou sem lib/ não dá para decidir: barra só se o cwd do processo está num worktree com papel.
if ! jq -n . >/dev/null 2>&1 || [ ! -f "$lib/guard.sh" ] || [ ! -f "$lib/tasks.sh" ]; then
  { [ -f "$(git rev-parse --absolute-git-dir 2>/dev/null)/sdd-role" ] || [ -f "$PWD/.sdd-role" ] ||
    [ -f "$(git rev-parse --show-toplevel 2>/dev/null)/.sdd-role" ]; } && barra "jq ou lib/ ausente"
  exit 0
fi
entrada="$(cat)"
campo_json() { printf '%s' "$entrada" | jq -r "$1 // empty" 2>/dev/null | tr -d '\r'; }
[ "$(campo_json .tool_name)" = "Bash" ] || exit 0
. "$lib/guard.sh"; . "$lib/tasks.sh"
cwd="$(norm "$(campo_json .cwd)")"; [ -n "$cwd" ] || exit 0
top="$(guard_raiz "$cwd")"; [ -n "$top" ] || exit 0
rf="$(guard_papel "$top")"
comando_bash="$(campo_json .tool_input.command)"; [ -n "$comando_bash" ] || exit 0
# Leitura do comando (não é parser de shell), uma linha por item: "W<tab>palavra", "R<tab>alvo de saída", "S"
# (separador), "I" (<<<), "Q" (aspas sem par). Aspas resolvidas; * ? [ { sem aspas levam o marcador \034 antes;
# quebra de linha dentro de palavra vira \036; corpo de here-doc é pulado.
read -r -d '' TOK <<'AWK'
function flush(  w) {
  if (inw) { gsub(/\n/, "\036", buf); w = buf; gsub(/\034/, "", w)
    if (pend == 1) print "R\t" buf; else if (pend == 3) { nh++; hd[nh] = w; hdt[nh] = tab }
    else if (pend != 2) { print "W\t" buf; if (!bq && w == "[[" && cp) dbl = 1; if (w == "]]") dbl = 0; cp = cp && !bq && w ~ /^(!|if|elif|while|until|then|do|else|\{)$/ } }
  buf = ""; inw = bq = pend = 0
}
function corpos(  k, j, l) {
  for (k = 1; k <= nh; k++) for (l = ""; i <= n && l != hd[k]; i += j) {
    j = index(substr(s, i) "\n", "\n"); l = substr(s, i, j - 1); if (hdt[k]) sub(/^\t+/, "", l) }
  nh = 0
}
BEGIN {
  s = ENVIRON["GUARD_CMD"]; n = length(s); i = cp = 1
  while (i <= n) {
    c = substr(s, i, 1); d = substr(s, i + 1, 1)
    if (c == "\\") { if (d != "\n") { buf = buf d; inw = bq = 1 } i += 2; continue }
    if (c == "'") { j = index(substr(s, i + 1), "'"); if (!j) { print "Q"; exit }
      buf = buf substr(s, i + 1, j - 1); inw = bq = 1; i += j + 1; continue }
    if (c == "\"") { for (i++; i <= n && (e = substr(s, i, 1)) != "\""; i++)
        buf = buf ((e == "\\" && i < n && index("\"\\$`", substr(s, i + 1, 1))) ? substr(s, ++i, 1) : e)
      if (i > n) { print "Q"; exit }
      i++; inw = bq = 1; continue }
    if (c == "#" && !inw) { while (i <= n && substr(s, i, 1) != "\n") i++; continue }
    if (c == " " || c == "\t") { if (inw) flush(); i++; continue }
    if (c == "\n" || index(";&|()", c) && !(c == "&" && d == ">")) { flush(); print "S"; dbl = 0; cp = 1; i++; if (c == "\n" && nh) corpos(); continue }
    if (c == "&" || (c == ">" || c == "<") && !dbl) {  # dentro de [[ ]], > e < são comparação
      if (c != "&" && inw && !bq && buf ~ /^[0-9]+$/) { buf = ""; inw = 0 } else flush()  # N> e N<
      if (c == "&") i++; cp = 0
      d = substr(s, ++i, 1)
      if (c == "<" && d == "<" && substr(s, ++i, 1) == "<") { i++; print "I"; pend = 2; continue }
      if (c == "<" && d == "<") { tab = (substr(s, i, 1) == "-"); i += tab; pend = 3; continue }
      if (d == "&" && substr(s, i + 1, 1) ~ /[0-9-]/) { for (i++; substr(s, i, 1) ~ /[0-9-]/; i++); continue }
      if (d == "(") continue
      if (c != "<" && (d == ">" || d == "|" || d == "&")) i++
      pend = (c == "<") ? 2 : 1; continue
    }
    if (index("*?[{", c)) buf = buf "\034"
    buf = buf c; inw = 1; i++
  }
  flush()
}
AWK
M=$'\034'; NLM=$'\036'; NL=$'\n'; AL=()
VIGIA=" rm unlink touch tee mv cp sed bash sh zsh dash ksh git source . guard-install.sh worktree.sh "
reinstala() { case "${1##*/}" in guard-install.sh|worktree.sh) barra "${1##*/} reinstala a guarda" ;; esac; }
# analisa <comando> <nível de -c>: barra o que barra sempre e junta em AL os alvos.
analisa() {
  local l hs=0; local -a w; w=()
  [ "$2" -le 4 ] || barra "mais de 4 níveis de -c aninhados"
  while IFS= read -r l; do
    case "$l" in Q) barra "aspas sem par" ;; I) hs=1 ;; R*) AL+=("${l:2}") ;; W*) w+=("${l:2}") ;;
      S) [ ${#w[@]} -eq 0 ] || comando "$2" "$hs" "${w[@]}"; w=(); hs=0 ;; esac
  done <<EOT
$(GUARD_CMD="$1" awk "$TOK" </dev/null)
S
EOT
}
# comando <nível> <tem <<<> palavras...: um comando simples. NO = argumentos que não são opção.
comando() {
  local niv="$1" hs="$2" n a t="" ant="" fim=0 c=0 o=0 sub="" i=0 s=0
  shift 2
  while [ $# -gt 0 ]; do  # atribuições e palavras reservadas
    case "${1//$M/}" in '!'|if|then|elif|else|while|until|do|'{'|time) ;; *) [[ "$1" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]] || break ;; esac; shift
  done
  case "${1##*/}" in sudo|env|command|builtin|exec|nohup|nice|timeout|stdbuf|caffeinate)
    while shift && [ $# -gt 0 ]; do case "$VIGIA" in *" ${1##*/} "*) break ;; esac; done ;;
  esac
  [ $# -gt 0 ] || return 0
  n="${1##*/}"; shift; NO=(); reinstala "$n"
  for a; do [ $fim = 0 ] && case "$a" in --) fim=1; continue ;; -?*) continue ;; esac; NO+=("$a"); done
  case "$n" in
    source|.) reinstala "$1" ;;
    rm|unlink|touch|tee|mv) AL+=(${NO[@]+"${NO[@]}"}) ;;
    cp) for a; do [ "$ant" = -t ] && t="$a"; case "$a" in --target-directory=*) t="${a#*=}" ;; esac; ant="$a"; done
      if [ -n "$t" ]; then AL+=("$t"); elif [ ${#NO[@]} -ge 2 ]; then AL+=("${NO[${#NO[@]}-1]}"); fi ;;
    sed) NO=()
      while [ $# -gt 0 ]; do
        a="$1"; shift
        case "$a" in --in-place*) i=1 ;; --expression=*|--file=*) s=1 ;; --expression|--file) s=1; shift ;; --*) ;;
          # agrupadas: i leva o resto como sufixo (-i '' no BSD); e/f levam o resto ou o próximo argumento
          -?*) a="${a#-}"; ant="${a%%[ief]*}"; a="${a:${#ant}}"
            case "$a" in i) i=1; [ $# -gt 0 ] && [ -z "$1" ] && shift ;; i*) i=1 ;; [ef]) s=1; shift ;; [ef]*) s=1 ;; esac ;;
          *) NO+=("$a") ;;
        esac
      done
      [ $s = 1 ] || NO=(${NO[@]+"${NO[@]:1}"})  # sem -e/-f, o primeiro é o script
      [ $i = 0 ] || AL+=(${NO[@]+"${NO[@]}"}) ;;
    git) for a; do
        case "$a" in --no-verify|*[Hh][Oo][Oo][Kk][Ss][Pp][Aa][Tt][Hh]*) barra "git $a pula a guarda" ;; esac
        if [ $o = 1 ]; then o=0; elif [ -z "$sub" ]; then case "$a" in -c|-C) o=1 ;; -*) ;; *) sub="$a" ;; esac
        else case "$sub:$a" in *:--*) ;; commit:-*n*|clean:-*[xX]*) barra "git $sub $a pula a guarda" ;; esac; fi
      done ;;
    bash|sh|zsh|dash|ksh) [ "$hs" = 0 ] || barra "$n lendo do stdin"
      for a; do
        if [ $o = 1 ]; then o=0; continue; fi
        case "$a" in -o|+o) o=1 ;; --*) ;; [-+]*) case "$a" in *s*) barra "$n lendo do stdin" ;; -*c*) c=1 ;; esac ;;
          *) a="${a//$M/}"; [ $c = 0 ] || { analisa "${a//$NLM/$NL}" $((niv + 1)); return 0; }  # script em /dev ou /proc é stdin
             case "$(canon "$( (cd "$cwd" && cd "$(dirname "$a")" && pwd -P) 2>/dev/null || dirname "$(guard_abs "$cwd" "$a")")")/" in /dev/*|/proc/*|*/../*) barra "$n lendo do stdin" ;; esac; reinstala "$a"; return 0 ;;
        esac
      done
      barra "$n lendo do stdin" ;;
  esac
  return 0
}
# verifica <alvo>: sai 2 com o motivo se o alvo não pode ser escrito (regra comum, spec D2).
verifica() {
  local a="$1" lit="${1//$M/}" d m p
  case "$a" in ""|-|*'$'*|*'`'*|*'~'*) return 0 ;; esac  # desconhecido
  p="$(guard_campo "$rf" aceite)"; p="${p%%[*?[]*}"; [ -z "$p" ] || p="$(printf %s "$top/$p" | tr A-Z a-z)"  # ancestral do aceite barra
  case "$a" in *"$M"*) ;; *)
    d="$(guard_abs "$cwd" "$lit")"; [ -n "$p" ] && case "$p" in "$(printf %s "${d%/}/" | tr A-Z a-z)"*) barra "$lit — tests/aceite é do Architect" ;; esac
    m="$(guard_alvo "$rf" "$top" "$d")" && return 0
    # Só nas etapas de paths e de Reviewer, e só para diretório ou alvo ausente: vale o .gitignore com "node_modules/".
    case "$m" in fora\ dos\ paths*|*Reviewer*) { [ -d "$d" ] || [ ! -e "$d" ]; } && guard_alvo "$rf" "$top" "$d/" >/dev/null && return 0 ;; esac; barra "$m" ;;
  esac
  # Glob sem aspas vale o diretório dele: <dir>/* pela regra comum; diretório que contém o aceite barra.
  d="${a%%"$M"*}"; case "$d" in */*) d="${d%/*}" ;; *) d="" ;; esac
  case "$lit" in *..*|*/.[*?[]*|.[*?[]*|*[{,].*|*.[{,}]*) barra "glob que pode subir com ..: $lit" ;; /*) d="${d:-/}" ;; esac; d="$(guard_abs "$cwd" "${d:-.}")"
  [ -n "$p" ] && case "$p" in "$(printf %s "${d%/}/" | tr A-Z a-z)"*) barra "$lit — tests/aceite é do Architect" ;; esac
  m="$(guard_alvo "$rf" "$top" "${d%/}/*")" || barra "$m"
}

analisa "$comando_bash" 0
[ ${#AL[@]} -le 64 ] || barra "mais de 64 alvos no comando"
for a in ${AL[@]+"${AL[@]}"}; do verifica "$a"; done
exit 0
