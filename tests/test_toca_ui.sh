. "$(dirname "$0")/lib.sh"; S=$PWD/skills/sdd-karazhan/scripts/toca-ui.sh
# toca-ui.sh (spec 004, D1; 006): ui: sim|não, motivos na ordem dos grupos, indícios, fontes e saídas de erro.
R=$(fixture_repo padrao); cd "$R"
# --help e argumentos inválidos: 2 sem stdout
assert_contains "$(bash $S --help)" "uso:" "--help"
printf -- '- Possui: pkg/cli.py\n' > "$TMP/t0.md"
# 2 sem stdout: opção desconhecida, sem valor, valor vazio, opção no lugar do valor, arquivo ou ref inexistente
inval() {
  local out rc=0
  out=$(bash $S "$@" 2>/dev/null) || rc=$?
  assert_eq 2 "$rc" "exit de: $*"; assert_eq "" "$out" "stdout vazio em: $*"
}
inval --xyz; inval --spec; inval --spec "$TMP/nao.md"; inval --tasks "$TMP/nao.md"; inval --base nao-existe
inval --spec ""; inval --tasks ""; inval --base ""; inval --spec "" --tasks "$TMP/t0.md"
inval --spec --tasks "$TMP/t0.md"; inval --tasks --base main
# sem opção: repo só Python sem tela dá não
assert_eq "ui: não
motivos: nenhum
indícios: nenhum" "$(bash $S)" "repo só Python"
# e-mail HTML e relatório HTML pelo conteúdo, só de Python que existe
printf 'from email.mime.text import MIMEText\nm = MIMEText(c, "html")\n' > pkg/envio.py
printf 'from email.mime.text import MIMEText\nm = MIMEText(c, "plain")\n' > pkg/texto.py
printf 'def f(df):\n    return df.to_html()\n' > pkg/relatorio.py
printf 'import jinja2\nT = "mensal.j2"\n' > pkg/jinja.py
printf 'import streamlit as st\n' > pkg/app_tela.py
printf 'import dash_extra\n' > pkg/falso_dash.py
cat > "$TMP/tasks.md" <<'EOF'
# Tasks
<!--
- Possui: web/comentado.tsx
-->
### WP-01 — x
- Possui: `pkg/envio.py`, pkg/texto.py, pkg/relatorio.py, pkg/jinja.py
### WP-02 — y
- Possui: pkg/app_tela.py, pkg/falso_dash.py, web/novo.tsx, pkg/novo.tsx
EOF
out=$(bash $S --tasks "$TMP/tasks.md")
assert_eq "ui: sim
motivos: e-mail HTML (pkg/envio.py) · relatório HTML (pkg/relatorio.py) · relatório HTML (pkg/jinja.py) · ext .tsx · Python de tela (streamlit)
indícios: nenhum" "$out" "ordem dos grupos e motivo único"
case "$out" in *texto.py*|*comentado*|*dash*) fail "sinal indevido: $out" ;; esac
# só texto puro: não
printf -- '- Possui: pkg/texto.py\n' > "$TMP/t2.md"
assert_contains "$(bash $S --tasks "$TMP/t2.md")" "ui: não" "MIMEText plain"
# caminho, arquivo de sistema e app/ só com package.json
printf -- '- Possui: pkg/ui/a.txt, tailwind.config.ts, .storybook/main.js, app/rotas.txt\n' > "$TMP/t3.md"
out=$(bash $S --tasks "$TMP/t3.md")
assert_eq "motivos: caminho ui/ · arquivo de sistema tailwind.config.ts · arquivo de sistema .storybook/" "$(echo "$out" | sed -n 2p)" "nome sem package.json"
: > package.json
assert_contains "$(bash $S --tasks "$TMP/t3.md")" "caminho app/" "app/ com package.json"
rm package.json
# glob do Possui vale pelos arquivos rastreados que casam
mkdir -p web; printf 'a {}\n' > web/a.scss; git add web/a.scss; git commit -qm scss
printf -- '- Possui: web/**, outro/*.vue\n' > "$TMP/t4.md"
assert_eq "motivos: ext .scss" "$(bash $S --tasks "$TMP/t4.md" | sed -n 2p)" "glob"
# spec: Dentro, palavra sem acento e maiúsculas (indício, não motivo), seção ## UI
printf '# Spec\n\n## Objetivo\n\nMudar o RELATORIO mensal.\n\n## Dentro\n\n- `pkg/cli.py`: entrada\n- pkg/estilos.LESS\n\n## Fora\n\n- web/x.vue\n' > "$TMP/spec.md"
out=$(bash $S --spec "$TMP/spec.md")
assert_eq 'motivos: ext .less' "$(echo "$out" | sed -n 2p)" "spec"
assert_eq 'indícios: relatório' "$(echo "$out" | sed -n 3p)" "palavra vira indício"
printf '\n## UI\n\n- nada\n' >> "$TMP/spec.md"
assert_contains "$(bash $S --spec "$TMP/spec.md")" "seção ## UI na spec" "## UI"
printf '# Spec\n\n## Dentro\n\n- pkg/cli.py\n\nConstruir a Fortela sem uix.\n' > "$TMP/s2.md"
assert_eq "indícios: nenhum" "$(bash $S --spec "$TMP/s2.md" | sed -n 3p)" "palavra inteira"
printf '# Spec\n\nMudar o botão e a tela.\n\n## Dentro\n\n- pkg/cli.py\n' > "$TMP/s3.md"
assert_eq "ui: não
motivos: nenhum
indícios: tela · botão" "$(bash $S --spec "$TMP/s3.md")" "só palavra dá não"
# --base lê só o diff
git switch -qc feat/x; printf 'X = 1\n' > pkg/novo.py; git add pkg/novo.py; git commit -qm py
assert_contains "$(bash $S --base main)" "ui: não" "diff só Python (web/a.scss fora do diff)"
mkdir -p pkg/templates; printf '<p>\n' > pkg/templates/m.txt; git add pkg/templates; git commit -qm tpl
assert_eq "motivos: caminho templates/" "$(bash $S --base main | sed -n 2p)" "diff com templates/"
# sem opção: rastreados
assert_contains "$(bash $S)" "ext .scss" "ls-files"
# regressões da rodada 2 (parecer do Reviewer)
git switch -q main
# 1. chamada em várias linhas
printf 'from email.mime.text import MIMEText\nm = MIMEText(\n    corpo,\n    "html",\n)\n' > pkg/multi_mail.py
printf 'from email.message import EmailMessage\nm.add_alternative(\n    render(x),\n    subtype="html")\n' > pkg/multi_alt.py
printf -- '- Possui: pkg/multi_mail.py, pkg/multi_alt.py\n' > "$TMP/r1.md"
assert_eq "motivos: e-mail HTML (pkg/multi_mail.py) · e-mail HTML (pkg/multi_alt.py)" "$(bash $S --tasks "$TMP/r1.md" | sed -n 2p)" "multilinha"
# regra de arquivo (emenda 15): chamada e marcador em qualquer ponto do arquivo
printf 'm = MIMEText(corpo, "plain")\nx = "texto"\n' > pkg/plain_depois.py
printf -- '- Possui: pkg/plain_depois.py\n' > "$TMP/r1b.md"
assert_contains "$(bash $S --tasks "$TMP/r1b.md")" "ui: não" "MIMEText plain sem marcador de HTML"
printf 'msg.add_alternative(\n    corpo,\n    a,\n    b,\n    c,\n    subtype = \047html\047)\n' > pkg/sexta.py
{ printf 'm = MIMEMultipart(tipo)\n'; i=0; while [ $i -lt 50 ]; do echo "x$i = $i"; i=$((i + 1)); done; echo 'TIPO = "alternative"'; } > pkg/longe.py
printf -- '- Possui: pkg/sexta.py, pkg/longe.py\n' > "$TMP/r1c.md"
assert_eq "motivos: e-mail HTML (pkg/sexta.py) · e-mail HTML (pkg/longe.py)" "$(bash $S --tasks "$TMP/r1c.md" | sed -n 2p)" "marcador na sexta e na 51ª linha"
# 2. sinais independentes de linguagem em código não Python
printf 'const body = {\n  contentType: "HTML",\n  content: "<p>Olá</p>" }\n' > pkg/mail.js
printf 'return new Response(html, { headers: { "content-type": "text/html" } })\n' > pkg/edge.ts
printf 'const t = `<table>${linhas}</table>`\n' > pkg/tabela.mjs
printf 'MIMEText(c, "html") e <table> num texto\n' > pkg/notas.md
printf -- '- Possui: pkg/mail.js, pkg/edge.ts, pkg/tabela.mjs, pkg/notas.md\n' > "$TMP/r2.md"
assert_eq "motivos: e-mail HTML (pkg/mail.js) · e-mail HTML (pkg/edge.ts) · relatório HTML (pkg/tabela.mjs)" "$(bash $S --tasks "$TMP/r2.md" | sed -n 2p)" "código não Python"
# 3. imports compostos
printf 'import json, streamlit\n' > pkg/t1.py
printf 'import os\nimport gradio as gr\n' > pkg/t2.py
printf 'from textual.app import App\n' > pkg/t3.py
printf 'try:\n    import json as j, nicegui.ui as n\nexcept ImportError:\n    pass\n' > pkg/t4.py
printf 'import dashboard_util\nfrom dashing import x\n' > pkg/t5.py
printf -- '- Possui: pkg/t1.py, pkg/t2.py, pkg/t3.py, pkg/t4.py, pkg/t5.py\n' > "$TMP/r3.md"
assert_eq "motivos: Python de tela (streamlit) · Python de tela (gradio) · Python de tela (textual) · Python de tela (nicegui)" "$(bash $S --tasks "$TMP/r3.md" | sed -n 2p)" "imports compostos"
# 4. item do Possui com espaço; Dentro segue pelo primeiro token
printf -- '- Possui: `pkg/sub/a b.j2` , pkg/cli.py\n' > "$TMP/r4.md"
assert_eq "motivos: ext .j2" "$(bash $S --tasks "$TMP/r4.md" | sed -n 2p)" "Possui com espaço"
printf '# S\n\n## Dentro\n\n- pkg/cli.py (troca a b.j2)\n' > "$TMP/r4s.md"
assert_contains "$(bash $S --spec "$TMP/r4s.md")" "ui: não" "Dentro pelo primeiro token"
# 5. nome com acento e caractere especial: ls-files, glob e diff com -z
R5=$(fixture_repo plano); cd "$R5"
mkdir -p pkg; printf 'x\n' > "pkg/café.j2"; git add -A; git commit -qm acento
assert_eq "motivos: ext .j2" "$(bash $S | sed -n 2p)" "ls-files com acento"
printf -- '- Possui: pkg/*.j2\n' > "$TMP/r5.md"
assert_eq "motivos: ext .j2" "$(bash $S --tasks "$TMP/r5.md" | sed -n 2p)" "glob com acento"
git switch -qc feat/z; printf 'x\n' > "pkg/tab	\"aspas\".css"; git add -A; git commit -qm especial
assert_eq "motivos: ext .css" "$(bash $S --base main | sed -n 2p)" "diff com tab e aspas"
# desempenho: alguns milhares de arquivos sem opção, em poucos segundos
R6=$(fixture_repo plano); cd "$R6"; mkdir -p m
i=0; while [ $i -lt 3000 ]; do printf 'import json\n\n\ndef f():\n    return json.dumps(%d)\n' $i > m/f$i.py; i=$((i + 1)); done
git add -A; git commit -qm muitos
t0=$(date +%s); out=$(bash $S); t1=$(date +%s)
assert_contains "$out" "ui: não" "3000 .py neutros"
[ $((t1 - t0)) -le 20 ] || fail "varredura de 3000 arquivos levou $((t1 - t0)) s"
# regressões da rodada 3
cd "$R"; git switch -q main
# 1. parêntese aninhado ou dentro de string: fallback por proximidade
printf 'msg.add_alternative(render(context(user)), subtype="html")\n' > pkg/aninhado.py
printf 'm = MIMEText("(hello", "html")\n' > pkg/parens_str.py
printf 'm = MIMEText(\n    montar(a, (b, c)),\n    "html")\n' > pkg/aninhado_multi.py
for f in aninhado parens_str aninhado_multi; do
  printf -- '- Possui: pkg/%s.py\n' "$f" > "$TMP/r31.md"
  assert_eq "motivos: e-mail HTML (pkg/$f.py)" "$(bash $S --tasks "$TMP/r31.md" | sed -n 2p)" "chamada difícil: $f"
done
# 2. caminho absoluto dentro do repo no Possui (lógico e físico); fora do repo conta pelo nome
printf 'from email.mime.text import MIMEText\nm = MIMEText(body, "html")\n' > pkg/sender.py
printf -- '- Possui: %s/pkg/sender.py, %s/pkg/sender.py\n' "$R" "$(cd "$R" && pwd -P)" > "$TMP/r32.md"
assert_eq "ui: sim
motivos: e-mail HTML (pkg/sender.py)
indícios: nenhum" "$(bash $S --tasks "$TMP/r32.md")" "absoluto dentro do repo"
mkdir -p "$TMP/fora"; printf 'x = "text/html"\n' > "$TMP/fora/x.js"
printf -- '- Possui: %s/fora/x.js\n' "$TMP" > "$TMP/r32b.md"
assert_contains "$(bash $S --tasks "$TMP/r32b.md")" "e-mail HTML ($TMP/fora/x.js)" "absoluto fora do repo"
# arquivo ilegível não derruba as duas linhas
printf 'x = 1\n' > pkg/fechado.py; chmod 000 pkg/fechado.py
printf -- '- Possui: pkg/fechado.py, pkg/sender.py\n' > "$TMP/r32c.md"
out=$(bash $S --tasks "$TMP/r32c.md"); rc=$?; chmod 644 pkg/fechado.py
assert_eq 0 "$rc" "exit com ilegível"; assert_eq "ui: sim" "$(echo "$out" | sed -n 1p)" "duas linhas com ilegível"
# 3. --base sem merge-base: 2 sem stdout
R7=$(fixture_repo plano); cd "$R7"
git switch -q --orphan orfa; printf 'a {}\n' > file.css; git add file.css; git commit -qm orfa
inval --base main
echo ok
