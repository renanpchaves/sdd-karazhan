#!/usr/bin/env bash
# toca-ui.sh [--spec <spec.md>] [--tasks <tasks.md>] [--base <branch>]
# Gatilho do UIUX Reviewer (spec 004, D1): diz se a mudança toca UI/UX, sobre fatos do repo.
# Linha 1: "ui: sim" ou "ui: não". Linha 2: "motivos: <m1> · <m2> ...", ou "motivos: nenhum".
# Arquivos examinados: primeiro token de cada linha "- " da seção "## Dentro" de --spec; os itens
# de cada linha "- Possui:" de --tasks (fora de comentários HTML); git diff --name-only <base>...HEAD
# com --base. Sem nenhuma das três, git ls-files. Glob (*) vale pelos arquivos rastreados que casam.
# O nome conta mesmo que o arquivo não exista; o conteúdo (Python) só é lido se ele existe.
# Sinais, na ordem dos rótulos: e-mail HTML, relatório HTML, ext, caminho, arquivo de sistema,
# Python de tela, palavra na spec, seção ## UI na spec. Motivo repetido sai uma vez.
# Exit 0 em sim e em não; 2 em argumento inválido (nada no stdout). Executar na raiz do repo.
. "$(dirname "$0")/../lib/common.sh"
. "$ROOT/lib/tasks.sh"

AJUDA="uso: toca-ui.sh [--spec <spec.md>] [--tasks <tasks.md>] [--base <branch>], executado na raiz do repo"
case "${1:-}" in -h|--help) usage "$AJUDA" ;; esac
need git awk grep sed
spec=""
tasks=""
base=""
tem_base=0
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage "$AJUDA" ;;
    --spec) [ $# -ge 2 ] || die "$AJUDA"; spec="$2"; shift 2 ;;
    --tasks) [ $# -ge 2 ] || die "$AJUDA"; tasks="$2"; shift 2 ;;
    --base) [ $# -ge 2 ] || die "$AJUDA"; base="$2"; tem_base=1; shift 2 ;;
    *) die "opção desconhecida: $1
$AJUDA" ;;
  esac
done
[ -z "$spec" ] || [ -f "$spec" ] || die "spec não encontrada: $spec"
[ -z "$tasks" ] || [ -f "$tasks" ] || die "tasks não encontrado: $tasks"
em_git=0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 && em_git=1
if [ "$tem_base" -eq 1 ]; then
  [ -n "$base" ] || die "$AJUDA"
  [ "$em_git" -eq 1 ] || die "não é um repositório git"
  git rev-parse --verify --quiet "$base^{commit}" >/dev/null 2>&1 || die "--base não é ref do git: $base"
fi
[ -n "$spec$tasks" ] || [ "$tem_base" -eq 1 ] || [ "$em_git" -eq 1 ] || die "não é um repositório git"

TMPD="$(mktemp -d)"
trap 'rm -rf "$TMPD"' EXIT

# rastreados: git ls-files (cache), para a varredura sem opção e para expandir globs.
rastreados() {
  if [ ! -f "$TMPD/ls" ]; then
    if [ "$em_git" -eq 1 ]; then git ls-files > "$TMPD/ls"; else : > "$TMPD/ls"; fi
  fi
  cat "$TMPD/ls"
}

# limpa_itens (stdin): um item por linha -> primeiro token, sem crases e sem pontuação final.
limpa_itens() {
  tr -d '`\r' | awk '{ t = $1; sub(/[:;,]+$/, "", t); if (t != "") print t }'
}

# Coleta dos nomes candidatos (podem ter glob).
: > "$TMPD/itens"
if [ -n "$spec" ]; then
  awk '
    { sub(/\r$/, "") }
    /^## / { em = ($0 ~ /^## +Dentro[[:space:]]*$/); next }
    em && /^- / { print substr($0, 3) }
  ' "$spec" | limpa_itens >> "$TMPD/itens"
fi
if [ -n "$tasks" ]; then
  tasks_sem_comentarios "$tasks" |
    awk '/^[[:space:]]*- Possui:/ { sub(/^[[:space:]]*- Possui:/, ""); print }' |
    tr ',' '\n' | limpa_itens >> "$TMPD/itens"
fi
if [ "$tem_base" -eq 1 ]; then
  git diff --name-only "$base...HEAD" >> "$TMPD/itens"
fi
if [ -z "$spec$tasks" ] && [ "$tem_base" -eq 0 ]; then
  rastreados >> "$TMPD/itens"
fi

# Expande os globs pelos arquivos rastreados; o resto entra como está.
: > "$TMPD/arquivos"
while IFS= read -r it; do
  [ -n "$it" ] || continue
  case "$it" in
    *'*'*)
      while IFS= read -r f; do
        glob_match "$it" "$f" && printf '%s\n' "$f" >> "$TMPD/arquivos"
      done <<EOF
$(rastreados)
EOF
      ;;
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

# Grupos 1, 2 e 6, pelo conteúdo dos .py que existem.
grep -E '\.py$' "$TMPD/unicos" | while IFS= read -r f; do [ -f "$f" ] && printf '%s\n' "$f"; done > "$TMPD/py" || true
q="[\"']"
# casa <arquivo> <grep-opções...>: exit 0 se o arquivo casa algum padrão.
casa() { local f="$1"; shift; grep -q "$@" -- "$f" 2>/dev/null; }
while IFS= read -r f; do
  [ -n "$f" ] || continue
  if casa "$f" -E -e "MIMEText\(.*${q}html${q}" -e "(set_content|add_alternative)\(.*subtype[[:space:]]*=[[:space:]]*${q}html${q}" \
      -e "MIMEMultipart\([[:space:]]*${q}alternative${q}" -e 'text/html' \
      -e '^[[:space:]]*(import|from)[[:space:]]+(premailer|yagmail|redmail|mjml)([^A-Za-z0-9_]|$)' ||
    casa "$f" -iE "contenttype${q}?[[:space:]]*[:=][[:space:]]*${q}html${q}"; then
    printf '1\te-mail HTML (%s)\n' "$f" >> "$M"
  fi
  if casa "$f" -E -e '\.to_html\(' -e "\.html?${q}" -e '^[[:space:]]*(import|from)[[:space:]]+(weasyprint|pdfkit|xhtml2pdf)([^A-Za-z0-9_]|$)' ||
    casa "$f" -iE '<(table|html)' ||
    { casa "$f" -E '^[[:space:]]*(import|from)[[:space:]]+jinja2([^A-Za-z0-9_]|$)' && casa "$f" -E "\.(j2|jinja2?)${q}"; }; then
    printf '2\trelatório HTML (%s)\n' "$f" >> "$M"
  fi
  grep -hoE '^[[:space:]]*(import|from)[[:space:]]+(streamlit|gradio|dash|flet|nicegui|textual)([^A-Za-z0-9_]|$)' -- "$f" 2>/dev/null |
    awk '{ l = $2; sub(/[^A-Za-z0-9_].*$/, "", l); print "6\tPython de tela (" l ")" }' >> "$M" || true
done < "$TMPD/py"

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
