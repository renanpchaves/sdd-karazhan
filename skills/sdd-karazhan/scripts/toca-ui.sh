#!/usr/bin/env bash
# toca-ui.sh [--spec <spec.md>] [--tasks <tasks.md>] [--base <branch>]
# Gatilho do UIUX Reviewer (spec 004, D1): diz se a mudança toca UI/UX, sobre fatos do repo.
# Linha 1: "ui: sim" ou "ui: não". Linha 2: "motivos: <m1> · <m2> ...", ou "motivos: nenhum".
# Arquivos examinados: primeiro token de cada linha "- " da seção "## Dentro" de --spec; os itens
# de cada linha "- Possui:" de --tasks (separados por vírgula, fora de comentários HTML); git diff
# --name-only <base>...HEAD com --base. Sem nenhuma das três, git ls-files. Glob (*) vale pelos
# arquivos rastreados que casam. O nome conta mesmo que o arquivo não exista; o conteúdo dos
# arquivos de código só é lido se ele existe (chamadas em várias linhas contam).
# Sinais, na ordem dos rótulos: e-mail HTML, relatório HTML, ext, caminho, arquivo de sistema,
# Python de tela, palavra na spec, seção ## UI na spec. Motivo repetido sai uma vez.
# Exit 0 em sim e em não; 2 em argumento inválido (nada no stdout). Executar na raiz do repo.
. "$(dirname "$0")/../lib/common.sh"
. "$ROOT/lib/tasks.sh"

AJUDA="uso: toca-ui.sh [--spec <spec.md>] [--tasks <tasks.md>] [--base <branch>], executado na raiz do repo"
case "${1:-}" in -h|--help) usage "$AJUDA" ;; esac
need git awk grep sed xargs
spec=""
tasks=""
base=""
tem_spec=0
tem_tasks=0
tem_base=0
# valor <opção> <valor...>: o valor existe, não é vazio e não é outra opção.
valor() {
  [ $# -ge 2 ] || die "$1 sem valor
$AJUDA"
  case "$2" in
    ''|-*) die "$1 sem valor
$AJUDA" ;;
  esac
}
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage "$AJUDA" ;;
    --spec) valor "$@"; spec="$2"; tem_spec=1; shift 2 ;;
    --tasks) valor "$@"; tasks="$2"; tem_tasks=1; shift 2 ;;
    --base) valor "$@"; base="$2"; tem_base=1; shift 2 ;;
    *) die "opção desconhecida: $1
$AJUDA" ;;
  esac
done
[ "$tem_spec" -eq 0 ] || [ -f "$spec" ] || die "spec não encontrada: $spec"
[ "$tem_tasks" -eq 0 ] || [ -f "$tasks" ] || die "tasks não encontrado: $tasks"
em_git=0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 && em_git=1
if [ "$tem_base" -eq 1 ]; then
  [ "$em_git" -eq 1 ] || die "não é um repositório git"
  git rev-parse --verify --quiet "$base^{commit}" >/dev/null 2>&1 || die "--base não é ref do git: $base"
fi
[ "$tem_spec$tem_tasks$tem_base" != 000 ] || [ "$em_git" -eq 1 ] || die "não é um repositório git"

TMPD="$(mktemp -d)"
trap 'rm -rf "$TMPD"' EXIT

# linhas_de_nul (stdin): registros separados por NUL (git -z, sem aspas nem escape) viram um por
# linha. Nome com quebra de linha não é suportado (vira espaço; o arquivo real não é lido).
linhas_de_nul() {
  local r nl
  nl="$(printf '\nx')"; nl="${nl%x}"
  while IFS= read -r -d '' r; do
    case "$r" in *"$nl"*) r="$(printf '%s' "$r" | tr '\n' ' ')" ;; esac
    printf '%s\n' "$r"
  done
}

# rastreados: arquivo com o git ls-files (cache), para a varredura sem opção e para os globs.
rastreados() {
  if [ ! -f "$TMPD/ls" ]; then
    if [ "$em_git" -eq 1 ]; then git ls-files -z | linhas_de_nul > "$TMPD/ls"; else : > "$TMPD/ls"; fi
  fi
  printf '%s\n' "$TMPD/ls"
}

# glob_re <glob>: a mesma tradução de glob_match (lib/tasks.sh) para ERE, feita uma vez por glob,
# para filtrar a lista inteira com um grep só.
glob_re() {
  local g="$1" re="^" i=0 n c
  g="${g#./}"; g="${g#/}"
  case "$g" in */) g="$g**" ;; esac
  n=${#g}
  while [ "$i" -lt "$n" ]; do
    c="${g:$i:1}"
    case "$c" in
      '*')
        if [ "${g:$((i + 1)):1}" = '*' ]; then
          if [ "${g:$((i + 2)):1}" = '/' ]; then re="$re(.*/)?"; i=$((i + 2)); else re="$re.*"; i=$((i + 1)); fi
        else
          re="$re[^/]*"
        fi
        ;;
      '/') if [ "${g:$i}" = '/**' ]; then re="$re(/.*)?"; i=$n; else re="$re/"; fi ;;
      '?') re="$re[^/]" ;;
      '^') re="$re\\^" ;;
      '.'|'+'|'('|')'|'['|']'|'{'|'}'|'|'|'$'|'\') re="$re[$c]" ;;
      *) re="$re$c" ;;
    esac
    i=$((i + 1))
  done
  printf '%s$\n' "$re"
}

# Coleta dos nomes candidatos (podem ter glob), um por linha.
: > "$TMPD/itens"
if [ "$tem_spec" -eq 1 ]; then
  # Dentro: primeiro token de cada linha "- ", sem crases e sem pontuação final.
  awk '
    { sub(/\r$/, "") }
    /^## / { em = ($0 ~ /^## +Dentro[[:space:]]*$/); next }
    em && /^- / { print substr($0, 3) }
  ' "$spec" | tr -d '`' | awk '{ t = $1; sub(/[:;,]+$/, "", t); if (t != "") print t }' >> "$TMPD/itens"
fi
if [ "$tem_tasks" -eq 1 ]; then
  # Possui: separado por vírgula; o item inteiro, sem crases e sem espaços nas pontas.
  tasks_sem_comentarios "$tasks" |
    awk '/^[[:space:]]*- Possui:/ { sub(/^[[:space:]]*- Possui:/, ""); print }' |
    tr ',' '\n' | tr -d '`' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' >> "$TMPD/itens"
fi
if [ "$tem_base" -eq 1 ]; then
  # Falha do git (sem merge-base, por exemplo) sai 2 sem stdout, como os outros erros de --base.
  git diff -z --name-only "$base...HEAD" > "$TMPD/diff" 2>/dev/null ||
    die "git diff --name-only $base...HEAD falhou (sem merge-base?)"
  linhas_de_nul < "$TMPD/diff" >> "$TMPD/itens"
fi
if [ "$tem_spec$tem_tasks$tem_base" = 000 ]; then
  cat "$(rastreados)" >> "$TMPD/itens"
fi

# relativo <item>: caminho absoluto que aponta para dentro da raiz (cwd, lógico ou físico)
# vira relativo a ela; o resto volta como está.
RAIZ_L="$PWD"
RAIZ_F="$(pwd -P)"
relativo() {
  local it="$1" d
  case "$it" in
    "$RAIZ_L"/*) printf '%s\n' "${it#"$RAIZ_L"/}"; return ;;
    "$RAIZ_F"/*) printf '%s\n' "${it#"$RAIZ_F"/}"; return ;;
    /*) ;;
    *) printf '%s\n' "$it"; return ;;
  esac
  case "$it" in
    *'*'*) ;;
    *)
      d="$(CDPATH='' cd -- "$(dirname -- "$it")" 2>/dev/null && pwd -P)" || d=""
      case "$d/" in
        "$RAIZ_F"/*) d="${d#"$RAIZ_F"}"; d="${d#/}"; printf '%s\n' "${d:+$d/}$(basename -- "$it")"; return ;;
      esac
      ;;
  esac
  printf '%s\n' "$it"
}

# Expande os globs pelos arquivos rastreados (um grep por glob); o resto entra como está.
: > "$TMPD/arquivos"
while IFS= read -r it; do
  [ -n "$it" ] || continue
  case "$it" in /*) it="$(relativo "$it")" ;; esac
  case "$it" in
    *'*'*) grep -E -- "$(glob_re "$it")" "$(rastreados)" >> "$TMPD/arquivos" || true ;;
    *) printf '%s\n' "${it#./}" >> "$TMPD/arquivos" ;;
  esac
done < "$TMPD/itens"
awk 'NF && !visto[$0]++' "$TMPD/arquivos" > "$TMPD/unicos"

# Motivos: "<grupo>\t<rótulo>", ordenados pelo grupo no fim.
M="$TMPD/motivos"
: > "$M"
tab="$(printf '\t')"

# Grupos 3 a 5, pelo nome: extensão, segmento de caminho e arquivo de sistema.
pkg=0
[ -f package.json ] && pkg=1
awk -v pkg="$pkg" '
  BEGIN {
    n = split(".html .htm .j2 .jinja .jinja2 .mjml .eml .css .scss .sass .less .styl .pcss .jsx .tsx .vue .svelte .astro .mdx .hbs .handlebars .njk .liquid .twig .ejs .pug .erb .razor .cshtml .xib .storyboard .xaml", e, " ")
    for (i = 1; i <= n; i++) ext[e[i]] = 1
    n = split("components ui pages views layouts styles theme themes screens widgets public static assets fonts icons locales i18n messages templates emails email relatorios relatorio reports report", s, " ")
    for (i = 1; i <= n; i++) seg[s[i]] = 1
    if (pkg) seg["app"] = 1
  }
  {
    n = split($0, p, "/")
    nome = p[n]
    for (i = 1; i < n; i++) {
      if (p[i] in seg) print "4\tcaminho " p[i] "/"
      if (p[i] == ".storybook") print "5\tarquivo de sistema .storybook/"
    }
    if (nome == "") next
    if (match(nome, /\.[^.]+$/) && RSTART > 1) {
      x = tolower(substr(nome, RSTART))
      if (x in ext) print "3\text " x
    }
    if (nome ~ /^tailwind\.config\./ || nome ~ /^postcss\.config\./ || nome ~ /^theme\./ ||
        nome ~ /^tokens\./ || nome ~ /\.tokens\.json$/ || nome == "DESIGN.md" || nome == "PRODUCT.md" ||
        nome ~ /\.stories\./)
      print "5\tarquivo de sistema " nome
  }
' "$TMPD/unicos" >> "$M"

# Grupos 1, 2 e 6, pelo conteúdo dos arquivos de código que existem: um awk só para a lista
# inteira (em lotes do xargs). Cada arquivo é lido inteiro, com as linhas unidas por espaço, para
# casar chamada e argumento em linhas diferentes. Sinais independentes de linguagem (text/html,
# contentType HTML do Graph, <table ou <html em string) valem para todo arquivo de código; os de
# Python (MIMEText, set_content, to_html, imports) só para .py. Imports: import a, b as c; from a.b import x.
CODIGO=" py pyw js mjs cjs ts mts cts jsx tsx vue svelte php rb go java kt kts cs vb fs swift rs scala dart lua pl pm r ex exs sh bash zsh ps1 psm1 "
awk -v codigo="$CODIGO" '
  { n = split($0, p, "/"); if (match(p[n], /\.[^.]+$/) && RSTART > 1 &&
      index(codigo, " " tolower(substr(p[n], RSTART + 1)) " ")) print }
' "$TMPD/unicos" | while IFS= read -r f; do
  [ -f "$f" ] && [ -r "$f" ] || continue
  case "$f" in /*) printf '%s\0' "$f" ;; *) printf './%s\0' "$f" ;; esac
done > "$TMPD/codigo" || true
if [ -s "$TMPD/codigo" ]; then
  # Lotes do xargs preservam a ordem da lista; o prefixo ./ (ou o / do absoluto) impede que o awk
  # leia "a=b.py" como atribuição. Erro de leitura não derruba o veredito: as duas linhas saem sempre.
  xargs -0 awk -v q="[\"'\`]" '
    function arg(nome) { return nome "\\(([^()]|\\([^()]*\\))*" }
    function modulo(m) { sub(/^[ \t(]+/, "", m); sub(/[ \t).,;].*$/, "", m); if (m != "") mods[m] = 1 }
    function importa(l,   n, i, partes) {
      sub(/#.*/, "", l)
      if (l ~ /^[ \t]*import[ \t]/) {
        sub(/^[ \t]*import[ \t]+/, "", l)
        n = split(l, partes, ",")
        for (i = 1; i <= n; i++) modulo(partes[i])
      } else if (l ~ /^[ \t]*from[ \t]+[A-Za-z_]/) {
        sub(/^[ \t]*from[ \t]+/, "", l)
        modulo(l)
      }
    }
    # proximo: fallback conservador para a chamada que o casamento por parênteses perde (parêntese
    # aninhado ou dentro de string): nome da chamada e argumento html até 5 linhas depois.
    function proximo(l) {
      if (l ~ /MIMEText\(/) lm = FNR
      if (l ~ /(set_content|add_alternative)\(/) la = FNR
      if (l ~ /MIMEMultipart\(/) lmm = FNR
      if (lm && FNR - lm <= 5 && l ~ (q "html" q)) perto = 1
      if (la && FNR - la <= 5 && l ~ ("subtype[ \t]*=[ \t]*" q "html" q)) perto = 1
      if (lmm && FNR - lmm <= 5 && l ~ (q "alternative" q)) perto = 1
    }
    function fecha(   rel, b, bl, email, rela, i, n, telas) {
      if (arq == "") return
      rel = arq; sub(/^\.\//, "", rel)
      b = buf; bl = tolower(buf)
      email = perto || (index(bl, "text/html") > 0) || (bl ~ ("contenttype" q "?[ \t]*[:=][ \t]*" q "html" q))
      rela = (bl ~ (q "[^\"\047`]*<(table|html)"))
      if (py) {
        if (b ~ (arg("MIMEText") q "html" q) || b ~ (arg("(set_content|add_alternative)") "subtype[ \t]*=[ \t]*" q "html" q) ||
            b ~ ("MIMEMultipart\\([ \t]*" q "alternative" q) ||
            ("premailer" in mods) || ("yagmail" in mods) || ("redmail" in mods) || ("mjml" in mods)) email = 1
        if (index(b, ".to_html(") || b ~ ("\\.html?" q) || ("weasyprint" in mods) || ("pdfkit" in mods) ||
            ("xhtml2pdf" in mods) || (("jinja2" in mods) && b ~ ("\\.(j2|jinja2?)" q))) rela = 1
      }
      if (email) print "1\te-mail HTML (" rel ")"
      if (rela) print "2\trelatório HTML (" rel ")"
      n = split("streamlit gradio dash flet nicegui textual", telas, " ")
      for (i = 1; i <= n; i++) if (telas[i] in mods) print "6\tPython de tela (" telas[i] ")"
    }
    FNR == 1 { fecha(); arq = FILENAME; buf = ""; py = (tolower(arq) ~ /\.pyw?$/); split("", mods); lm = la = lmm = perto = 0 }
    { sub(/\r$/, ""); buf = buf " " $0; if (py) { importa($0); proximo($0) } }
    END { fecha() }
  ' < "$TMPD/codigo" >> "$M" || true
fi

# Grupos 7 e 8, pelo texto da spec. Palavras sem diferenciar maiúsculas e acento, palavra inteira.
if [ -n "$spec" ]; then
  # Acentos por sequência de bytes (UTF-8), sem depender do locale.
  LC_ALL=C sed \
    -e 's/á/a/g; s/à/a/g; s/â/a/g; s/ã/a/g; s/ä/a/g; s/Á/a/g; s/À/a/g; s/Â/a/g; s/Ã/a/g; s/Ä/a/g' \
    -e 's/é/e/g; s/è/e/g; s/ê/e/g; s/ë/e/g; s/É/e/g; s/È/e/g; s/Ê/e/g; s/Ë/e/g' \
    -e 's/í/i/g; s/ì/i/g; s/î/i/g; s/ï/i/g; s/Í/i/g; s/Ì/i/g; s/Î/i/g; s/Ï/i/g' \
    -e 's/ó/o/g; s/ò/o/g; s/ô/o/g; s/õ/o/g; s/ö/o/g; s/Ó/o/g; s/Ò/o/g; s/Ô/o/g; s/Õ/o/g; s/Ö/o/g' \
    -e 's/ú/u/g; s/ù/u/g; s/û/u/g; s/ü/u/g; s/Ú/u/g; s/Ù/u/g; s/Û/u/g; s/Ü/u/g' \
    -e 's/ç/c/g; s/Ç/c/g' "$spec" | LC_ALL=C tr 'A-Z' 'a-z' > "$TMPD/spec"
  while IFS='|' read -r norm exib; do
    [ -n "$norm" ] || continue
    if LC_ALL=C grep -qE "(^|[^a-z0-9_])${norm}([^a-z0-9_]|$)" "$TMPD/spec"; then
      printf '7\tpalavra "%s" na spec\n' "$exib" >> "$M"
    fi
  done <<'EOF'
tela|tela
pagina|página
interface|interface
ui|UI
ux|UX
layout|layout
botao|botão
formulario|formulário
campo|campo
modal|modal
dialogo|diálogo
menu|menu
componente|componente
painel|painel
dashboard|dashboard
relatorio|relatório
e-mail|e-mail
template|template
estilo|estilo
css|CSS
cor|cor
tema|tema
fonte|fonte
tipografia|tipografia
icone|ícone
responsivo|responsivo
celular|celular
mobile|mobile
acessibilidade|acessibilidade
wcag|WCAG
leitor de tela|leitor de tela
texto da tela|texto da tela
mensagem de erro|mensagem de erro
copy|copy
onboarding|onboarding
estado vazio|estado vazio
carregando|carregando
EOF
  if tr -d '\r' < "$spec" | grep -qE '^##[[:space:]]+UI[[:space:]]*$'; then
    printf '8\tseção ## UI na spec\n' >> "$M"
  fi
fi

motivos="$(sort -s -t "$tab" -k1,1n "$M" | cut -f2- | awk '!visto[$0]++' | awk 'NR > 1 { printf " · " } { printf "%s", $0 }')"
if [ -n "$motivos" ]; then
  echo "ui: sim"
  echo "motivos: $motivos"
else
  echo "ui: não"
  echo "motivos: nenhum"
fi
