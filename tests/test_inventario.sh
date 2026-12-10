. "$(dirname -- "$0")/lib.sh"; SK=$PWD/skills/sdd-karazhan; I=$SK/scripts/inventario.sh
# PATH sem um codex real da máquina: só o stub em $TMP/bin decide se há Codex. Diretórios com
# codex saem do PATH; as ferramentas necessárias que moravam neles ganham wrapper em $TMP/ferr.
mkdir -p "$TMP/bin" "$TMP/ferr"
P=""; set -f; IFS=:
for d in $PATH; do [ -x "$d/codex" ] || [ -x "$d/maestri" ] || P="$P:$d"; done
unset IFS; set +f
for c in bash jq git sed awk grep tr iconv mktemp sha1sum shasum cut head tail date cat basename dirname sort; do
  p="$(command -v "$c" 2>/dev/null)" || continue
  case "$p" in /*) ;; *) continue ;; esac
  { [ -x "${p%/*}/codex" ] || [ -x "${p%/*}/maestri" ]; } || continue
  printf '#!/bin/sh\nexec "%s" "$@"\n' "$p" > "$TMP/ferr/$c"; chmod +x "$TMP/ferr/$c"
done
export PATH="$TMP/bin:$TMP/ferr$P"
linha() { printf '%s\n' "$1" | grep "^$2:" || true; } # <saída> <chave>: a linha que começa com a chave

# --- fixture padrão com scaffold, presets e mapa carimbado ---
R=$(fixture_repo padrao); cd $R; bash $SK/scripts/scaffold.sh 001-x >/dev/null
jq '.presets={"cc":{"family":"claude","tier":"capaz"},"cc-mini":{"family":"claude","tier":"barato"},"cx":{"family":"codex","tier":"capaz"}}' .claude/specs/karazhan.json > k && mv k .claude/specs/karazhan.json
bash $SK/scripts/mapa-check.sh --stamp >/dev/null
out=$(bash $I); code=$?
assert_eq 0 $code "exit 0"
assert_eq 9 "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" "nove linhas"
assert_eq "repo: $(basename "$R") · raiz: $(git rev-parse --show-toplevel)" "$(printf '%s\n' "$out" | sed -n 1p)" "linha repo"
assert_eq "módulos: cli, coleta, envio, relatorio, settings" "$(linha "$out" módulos)" "módulos ordenados, sem tests nem dunder"
assert_eq "áreas: pacote, deploy, config, tests" "$(linha "$out" áreas)" "áreas"
assert_eq "specs: 001-x (vazia)" "$(linha "$out" specs)" "spec sem WP é vazia"
assert_eq "mapa: ok · esqueleto: padrao · testes: sim · dry-run: não" "$(linha "$out" mapa)" "linha do mapa"
assert_eq "presets: cc=claude/capaz cc-mini=claude/barato cx=codex/capaz · codex: não" "$(linha "$out" presets)" "presets sem codex no PATH"
assert_eq "conectados: nenhum" "$(linha "$out" conectados)" "sem conectados"
assert_eq "bld_max: 3" "$(linha "$out" bld_max)" "bld_max do plugin"
assert_eq "modo: maestri" "$(linha "$out" modo)" "modo fixado por tests/lib.sh"
# a ordem das linhas é fixa
assert_eq "repo módulos áreas specs mapa presets conectados bld_max modo" "$(printf '%s\n' "$out" | sed 's/:.*//' | tr '\n' ' ' | sed 's/ $//')" "ordem das linhas"

# --- codex: preset codex E binário ---
printf '#!/bin/sh\nexit 0\n' > $TMP/bin/codex; chmod +x $TMP/bin/codex
assert_contains "$(bash $I)" "· codex: sim" "codex com preset e binário"
jq '.presets={"cc":{"family":"claude","tier":"capaz"}}' .claude/specs/karazhan.json > k && mv k .claude/specs/karazhan.json
assert_contains "$(bash $I)" "presets: cc=claude/capaz · codex: não" "binário sem preset codex"
rm $TMP/bin/codex

# --- modo: SDD_MODO válida vence; inválida cai na detecção (maestri falso responde 0; sem ORCA_*) ---
for m in orca maestri subagente; do
  assert_eq "modo: $m" "$(linha "$(SDD_MODO=$m bash $I)" modo)" "SDD_MODO=$m"
done
printf '#!/bin/sh\nexit 0\n' > $TMP/bin/maestri; chmod +x $TMP/bin/maestri
assert_eq "modo: maestri" "$(linha "$(SDD_MODO=canvas ORCA_TERMINAL_HANDLE= ORCA_WORKSPACE_ID= bash $I)" modo)" "SDD_MODO inválida é ignorada"
rm $TMP/bin/maestri
assert_eq "modo: subagente" "$(linha "$(SDD_MODO= ORCA_TERMINAL_HANDLE= ORCA_WORKSPACE_ID= bash $I)" modo)" "sem maestri nem orca"

# --- bld_max do karazhan.json vence o do plugin ---
jq '.config.bld_max=2' .claude/specs/karazhan.json > k && mv k .claude/specs/karazhan.json
assert_contains "$(bash $I)" "bld_max: 2" "bld_max sobrescrito"
# compat: karazhan.json antigo com config.eng_max (sem bld_max) ainda vale; bld_max vence se houver os dois
jq 'del(.config.bld_max) | .config.eng_max=4' .claude/specs/karazhan.json > k && mv k .claude/specs/karazhan.json
assert_contains "$(bash $I)" "bld_max: 4" "eng_max legado lido como bld_max"
jq '.config.bld_max=2' .claude/specs/karazhan.json > k && mv k .claude/specs/karazhan.json
assert_contains "$(bash $I)" "bld_max: 2" "bld_max vence eng_max"
jq 'del(.config.eng_max)' .claude/specs/karazhan.json > k && mv k .claude/specs/karazhan.json
jq 'del(.config.bld_max) | .presets={}' .claude/specs/karazhan.json > k && mv k .claude/specs/karazhan.json
assert_contains "$(bash $I)" "presets: nenhum · codex: não" "sem presets"

# --- specs: aprovada, em curso, vazia ---
for s in 002-y 003-z 004-w 005-v; do bash $SK/scripts/scaffold.sh $s >/dev/null; done
printf '### WP-01 — a\n- Lane: aprovado\n### WP-02 — b\n- Lane: pronto\n' > .claude/specs/current/001-x/tasks.md
printf '### WP-01 — a
- Lane: aprovado
### WP-02 — b
- Lane: em andamento
' > .claude/specs/current/002-y/tasks.md
# WP sem Lane lida de fato: depois de uma WP aprovada, e como primeira WP
printf '### WP-01 — a
- Lane: aprovado
### WP-02 — sem lane
- Dono: x
' > .claude/specs/current/004-w/tasks.md
printf '### WP-01 — sem lane
- Dono: x
' > .claude/specs/current/005-v/tasks.md
assert_eq "specs: 001-x (aprovada), 002-y (em curso), 003-z (vazia), 004-w (em curso), 005-v (em curso)" "$(linha "$(bash $I)" specs)" "estados das specs, WP sem Lane lida"
# pousada: tasks.md sem WP e WPs em tasks-done.md é aprovada, não vazia
printf '### WP-01 — a\n- Lane: pronto\n' >> .claude/specs/current/003-z/tasks-done.md
assert_contains "$(linha "$(bash $I)" specs)" "003-z (aprovada)" "feature pousada é aprovada"
# lane com anotação, nos delimitadores do painel.sh e tab (spec 005, D15); "prontidão" não é pronto
mkdir -p .claude/specs/current/006-u
printf '### WP-01 — a\n- Lane: pronto(merge ca9a5d3 em feat/x)\n### WP-02 — b\n- Lane: pronto, merge ca9a5d3\n### WP-03 — c\n- Lane: aprovado\t(rodada 2)\n' > .claude/specs/current/006-u/tasks.md
assert_contains "$(linha "$(bash $I)" specs)" "006-u (aprovada)" "lane com anotação é pronta"
printf '### WP-04 — d\n- Lane: prontidão\n' >> .claude/specs/current/006-u/tasks.md
assert_contains "$(linha "$(bash $I)" specs)" "006-u (em curso)" "prontidão não é pronto"
rm -r .claude/specs/current/006-u

# --- conectados: nome do roster como palavra inteira, sem diferenciar maiúsculas; terminal e equipe.md ---
# git-gazlowe é o formato antigo (v0.1.0): ainda conta. GROM repete Grom. digit-foo e Grommash são armadilhas.
printf '| Grom | Builder | cc | pkg/** | 1 |\n| Uther | Reviewer | cx | - | 1 |\n| git-gazlowe | Git Manager | cc | - | 1 |\n| GROM | de novo | | | |\n' >> .claude/specs/equipe.md
printf '| digit-foo | Grommash | Armadilha |
' >> .claude/specs/equipe.md
assert_eq "conectados: Grom (Builder, equipe.md), Uther (Reviewer, equipe.md), Gazlowe (Git Manager, equipe.md)" "$(linha "$(bash $I)" conectados)" "conectados via equipe.md, sem repetir"
printf '#!/bin/sh\n[ "$1" = list ] && printf "Gazlowe  claude\nAlexstrasza\n"\nexit 0\n' > $TMP/bin/maestri; chmod +x $TMP/bin/maestri
assert_eq "conectados: Gazlowe (Git Manager, terminal), Alexstrasza (Architect, terminal), Grom (Builder, equipe.md), Uther (Reviewer, equipe.md)" "$(linha "$(bash $I)" conectados)" "terminal primeiro, depois equipe.md sem repetir"
# nota não é agente: tasks-Gazlowe (hífen) e a seção de notas não rendem nome; You: e agentes rendem
printf '#!/bin/sh\n[ "$1" = list ] && printf "You: Antonidas\\nAgents:\\n  Mathias (Codex)\\nNotes:\\n  tasks-Gazlowe\\n  Brann\\n"\nexit 0\n' > $TMP/bin/maestri; chmod +x $TMP/bin/maestri
mv .claude/specs/equipe.md $TMP/equipe.bak
assert_eq "conectados: Antonidas (Orchestrator, terminal), Mathias (Recon, terminal)" "$(linha "$(bash $I)" conectados)" "notas de maestri list não contam"
mv $TMP/equipe.bak .claude/specs/equipe.md
rm $TMP/bin/maestri
# roster com maiúscula é normalizado (cópia da skill em $TMP, o roster real fica intacto)
cp -R $SK $TMP/sk; jq '.bld[0] = "Grom"' $SK/roster.json > $TMP/sk/roster.json
assert_contains "$(linha "$(bash $TMP/sk/scripts/inventario.sh)" conectados)" "Grom (Builder, equipe.md)" "roster normalizado em minúsculas"
# pool ui: um Ancestral em equipe.md sai como UIUX Reviewer
cp .claude/specs/equipe.md $TMP/equipe.ui; printf '| Cenarius | UIUX Reviewer | cc | - | 1 |\n' >> .claude/specs/equipe.md
assert_contains "$(linha "$(bash $I)" conectados)" "Cenarius (UIUX Reviewer, equipe.md)" "Ancestral é UIUX Reviewer"
mv $TMP/equipe.ui .claude/specs/equipe.md

# --- dry-run ---
printf 'import argparse\np = argparse.ArgumentParser()\np.add_argument("--dry-run")\n' > pkg/cli.py
assert_contains "$(bash $I)" "dry-run: sim" "--dry-run em *.py de pacote com run.sh"
rm run.sh
assert_contains "$(bash $I)" "dry-run: não" "sem run.sh"

# --- mapa vencido pela árvore ---
printf 'x = 1\n' > pkg/novo.py; git add -A; git commit -qm novo
out=$(bash $I); assert_contains "$out" "mapa: vencido-arvore" "mapa vencido"
assert_contains "$out" "novo" "módulo novo listado"

# --- subdiretório usa a raiz do repo ---
cd pkg; assert_contains "$(bash $I)" "áreas: pacote, deploy, config, tests" "subdiretório usa a raiz"; cd ..

# --- deploy: run.sh ou setup.sh sem deploy/ também formam a área ---
R4=$(fixture_repo padrao); cd $R4; rm -rf deploy; git add -A
assert_contains "$(bash $I)" "áreas: pacote, deploy, config, tests" "run.sh e setup.sh sem deploy/ valem deploy"
rm setup.sh; git add -A
assert_contains "$(bash $I)" "áreas: pacote, deploy, config, tests" "run.sh sem deploy/ vale deploy"
rm run.sh; printf '#!/usr/bin/env bash\n' > setup.sh; git add -A
assert_contains "$(bash $I)" "áreas: pacote, deploy, config, tests" "setup.sh sem deploy/ vale deploy"
rm setup.sh; git add -A
assert_contains "$(bash $I)" "áreas: pacote, config, tests" "sem deploy/, run.sh nem setup.sh"

# --- alembic/ vira a área migracoes e não entra em módulos ---
R5=$(fixture_repo padrao); cd $R5
mkdir -p alembic/versions; printf 'x = 1
' > alembic/env.py; printf 'y = 2
' > alembic/versions/x.py
git add -A; git commit -qm alembic
out=$(bash $I)
assert_eq "áreas: pacote, deploy, config, migracoes, tests" "$(linha "$out" áreas)" "alembic é migracoes"
assert_eq "módulos: cli, coleta, envio, relatorio, settings" "$(linha "$out" módulos)" "alembic fora de módulos"

# --- plano: esqueleto fora ---
R2=$(fixture_repo plano); cd $R2
out=$(bash $I)
assert_contains "$out" "esqueleto: fora" "plano fora do esqueleto"
assert_eq "módulos: script" "$(linha "$out" módulos)" "módulo do plano"
assert_eq "áreas: nenhuma" "$(linha "$out" áreas)" "plano sem áreas"
assert_eq "specs: nenhuma" "$(linha "$out" specs)" "plano sem specs"
assert_contains "$out" "mapa: ausente" "plano sem mapa"
assert_contains "$out" "testes: não" "plano sem testes"

# --- fora de repo git: repo novo, exit 0, presets ainda lidos ---
N=$(mktemp -d "$TMP/novo.XXXXXX"); cd $N
out=$(bash $I); code=$?
assert_eq 0 $code "exit 0 fora de git"
assert_eq "repo: novo" "$(printf '%s\n' "$out" | sed -n 1p)" "repo novo na primeira linha"
assert_eq "módulos: nenhum" "$(linha "$out" módulos)" "novo sem módulos"
assert_contains "$out" "mapa: ausente · esqueleto: nenhum · testes: não · dry-run: não" "novo: linha do mapa"
assert_contains "$out" "presets: nenhum · codex: não" "novo sem presets"
assert_contains "$out" "bld_max: 3" "novo com bld_max"
mkdir -p .claude/specs; echo '{"presets":{"cx":{"family":"codex","tier":"capaz"}},"config":{"bld_max":1}}' > .claude/specs/karazhan.json
printf '| Alexstrasza | Architect |\n' > .claude/specs/equipe.md
out=$(bash $I)
assert_contains "$out" "presets: cx=codex/capaz · codex: não" "novo lê presets"
assert_contains "$out" "conectados: Alexstrasza (Architect, equipe.md)" "novo lê equipe.md"
assert_contains "$out" "bld_max: 1" "novo lê bld_max"

# --- repo git sem arquivo rastreado: novo; com arquivo e sem .py: não é novo (spec 005, D15) ---
G=$(mktemp -d "$TMP/vazio.XXXXXX"); cd $G; git init -q -b main; printf '# x\n' > README.md
out=$(bash $I); code=$?
assert_eq 0 $code "exit 0 repo sem arquivo rastreado"
assert_eq "repo: novo" "$(printf '%s\n' "$out" | sed -n 1p)" "repo sem arquivo rastreado é novo"
git add -A; git -c commit.gpgsign=false -c user.email=t@e -c user.name=T commit -qm i
out=$(bash $I)
assert_contains "$(printf '%s\n' "$out" | sed -n 1p)" "repo: vazio." "repo com arquivo não é novo"
assert_eq "módulos: nenhum (só .py é contado)" "$(linha "$out" módulos)" "sem .py não parece vazio"
# scripts.test só com \r não é teste, como no wp-check.sh
printf '{"scripts":{"test":"\\r"}}\n' > package.json
assert_contains "$(bash $I)" "testes: não" "scripts.test com só \r"
rm package.json

# --- argumentos e erros ---
assert_exit 0 bash $I --help
assert_exit 2 bash $I "pedido qualquer"
cd $R; echo '{quebrado' > .claude/specs/karazhan.json; assert_exit 2 bash $I

# --- link estável para a raiz física da skill ($SDD_SK_LINK vem do lib.sh, dentro do $TMP) ---
FIS=$(CDPATH='' cd -- $SK >/dev/null && pwd -P); cd $N
fisico() { (CDPATH='' cd -- "$1" >/dev/null 2>&1 && pwd -P); }
assert_eq "$TMP/sdd-karazhan/sk" "$(. $SK/lib/common.sh; sk_link)" "sk_link lê SDD_SK_LINK"
assert_eq "$HOME/.claude/sdd-karazhan/sk" "$(SDD_SK_LINK= bash -c ". $SK/lib/common.sh; sk_link")" "sk_link vazio usa o padrão"
L=$TMP/lk/a/sk
assert_eq 9 "$(SDD_SK_LINK=$L bash $I | wc -l | tr -d ' ')" "nove linhas criando o link"
[ -L $L ] || fail "link não criado com os pais"
assert_eq "$FIS" "$(fisico $L)" "link aponta para a raiz física"
SDD_SK_LINK=$L bash $L/scripts/inventario.sh >/dev/null
assert_eq "$FIS" "$(readlink $L)" "invocado pelo link, o alvo segue físico"
mkdir -p $TMP/outro; rm $L; ln -s $TMP/outro $L; SDD_SK_LINK=$L bash $I >/dev/null
assert_eq "$FIS" "$(fisico $L)" "troca link para outro diretório"
[ -d $TMP/outro ] || fail "apagou o diretório antigo"
rm $L; ln -s $TMP/sumiu $L; SDD_SK_LINK=$L bash $I >/dev/null
assert_eq "$FIS" "$(fisico $L)" "troca link quebrado"
D=$TMP/lk/dir; mkdir -p $D
err=$(SDD_SK_LINK=$D bash $I 2>&1 >/dev/null); [ -n "$err" ] || fail "sem aviso para não-link"
! [ -L $D ] || fail "tocou no diretório que não é link"
mkdir -p $TMP/tranca; chmod 500 $TMP/tranca
out=$(SDD_SK_LINK=$TMP/tranca/sub/sk bash $I 2>$TMP/err); code=$?; chmod 755 $TMP/tranca
assert_eq 0 $code "exit 0 sem permissão"
assert_eq 9 "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" "nove linhas sem permissão"
[ -s $TMP/err ] || fail "sem aviso sem permissão"
# sk_link imprime valor que parece opção do echo
assert_eq "-n" "$(SDD_SK_LINK=-n bash -c ". $SK/lib/common.sh; sk_link")" "sk_link com SDD_SK_LINK=-n"
# com CDPATH=. e link relativo que já resolve para a raiz (por um apelido), não toca
mkdir -p $TMP/cdp; ln -s $FIS $TMP/apelido; ln -s $TMP/apelido $TMP/cdp/sk
(cd $TMP/cdp && CDPATH=. SDD_SK_LINK=sk bash $I >/dev/null)
assert_eq "$TMP/apelido" "$(readlink $TMP/cdp/sk)" "CDPATH=.: não recria link que já resolve para a raiz"
# hífen inicial no caminho do link (SDD_SK_LINK=-n, relativo ao cwd): criar, trocar obsoleto, trocar quebrado
H=$TMP/hifen; mkdir -p $H; cd $H
assert_eq 9 "$(SDD_SK_LINK=-n bash $I 2>/dev/null | wc -l | tr -d ' ')" "nove linhas com SDD_SK_LINK=-n"
[ -L ./-n ] || fail "SDD_SK_LINK=-n: link ausente não criado"
assert_eq "$FIS" "$(readlink ./-n)" "SDD_SK_LINK=-n: cria link para a raiz física"
rm ./-n; ln -s $TMP/outro ./-n; SDD_SK_LINK=-n bash $I >/dev/null 2>&1
assert_eq "$FIS" "$(readlink ./-n)" "SDD_SK_LINK=-n: troca link obsoleto"
rm ./-n; ln -s $TMP/sumiu ./-n; SDD_SK_LINK=-n bash $I >/dev/null 2>&1
assert_eq "$FIS" "$(readlink ./-n)" "SDD_SK_LINK=-n: troca link quebrado"
# executado pelo próprio link, com caminho relativo e CDPATH=.: ROOT é uma linha só e o config.json é lido
C=$TMP/cdp2; mkdir -p $C; ln -s $FIS $C/sk; cd $C
assert_eq "$C/sk" "$(CDPATH=. bash -c '. sk/lib/common.sh; printf "%s\n" "$ROOT"')" "CDPATH=.: ROOT de uma linha"
out=$(CDPATH=. SDD_SK_LINK=$TMP/lk2/sk bash sk/scripts/inventario.sh); code=$?
assert_eq 0 $code "CDPATH=.: exit 0 pelo próprio link"
assert_eq 9 "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" "CDPATH=.: nove linhas pelo próprio link"
assert_eq "bld_max: 3" "$(linha "$out" bld_max)" "CDPATH=.: config.json lido pelo próprio link"
assert_eq "$FIS" "$(readlink $TMP/lk2/sk)" "CDPATH=.: link aponta para a raiz física"
# SDD_SK_LINK=- (relativo ao cwd): "cd -- -" iria para OLDPWD; o link é lido como ./-
M=$TMP/menos; mkdir -p $M; cd $M
SDD_SK_LINK=- bash $I >/dev/null 2>&1
assert_eq "$FIS" "$(readlink ./-)" "SDD_SK_LINK=-: cria link para a raiz física"
rm ./-; ln -s $TMP/apelido ./-
OLDPWD=$TMP/outro SDD_SK_LINK=- bash $I >/dev/null 2>&1
assert_eq "$TMP/apelido" "$(readlink ./-)" "SDD_SK_LINK=-: com OLDPWD em outro lugar, não toca link que já resolve para a raiz"
rm ./-; ln -s $TMP/outro ./-
OLDPWD=$FIS SDD_SK_LINK=- bash $I >/dev/null 2>&1
assert_eq "$FIS" "$(readlink ./-)" "SDD_SK_LINK=-: com OLDPWD na raiz, troca link para outro diretório"
# script num diretório chamado "-" (bash -- -/inventario.sh): SCRIPTS não vira OLDPWD
cp -R $SK $R5/skc; mv $R5/skc/scripts $R5/skc/-; cd $R5/skc
esperado=$(bash $I 2>/dev/null)
assert_contains "$esperado" "esqueleto: padrao" "referência lê o mapa-check"
assert_eq "$esperado" "$(OLDPWD=$TMP/outro bash -- -/inventario.sh 2>/dev/null)" "diretório do script chamado -: mesma saída"
cd $R5; rm -rf $R5/skc
