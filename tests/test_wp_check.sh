. "$(dirname "$0")/lib.sh"; SK=$PWD/skills/sdd-karazhan; W=$SK/scripts/wp-check.sh
R=$(fixture_repo padrao); cd $R; bash $SK/scripts/scaffold.sh 001-x >/dev/null
T=.claude/specs/current/001-x/tasks.md
printf '### WP-01 — coleta\n- Dono: Grom\n- Possui: pkg/coleta.py\n' > $T
printf 'def test_ok():\n    assert True\n' > tests/test_cli.py
printf '#!/bin/sh\n[ "$1" = --dry-run ] && exit 0\nexit 1\n' > run.sh
git commit -qam preparo
# feat/001-x no commit de preparo; a WP vive numa branch própria por cima dela
git branch feat/001-x; git checkout -qb feat/001-x-WP-01; echo "# coleta" >> pkg/coleta.py; git commit -qam coleta
out=$(bash $W WP-01 --tasks $T); code=$?
assert_eq 0 $code "tudo ok"
assert_contains "$out" "== dry-run" "dry-run rodou"; assert_contains "$out" "== resumo" "resumo"
assert_contains "$out" "dry-run: ok" "dry-run ok"
assert_contains "$out" "== diff (base feat/001-x)" "base padrão é feat/<slug>"
assert_contains "$out" "pkg/coleta.py" "diff só do commit da WP"
case "$out" in *"testes: ok"*|*"testes: ausente"*) ;; *) fail "testes deve ser ok ou ausente: $out" ;; esac
case "$out" in *"testes: falha"*|*"lint: falha"*) fail "etapa falhou: $out" ;; esac
case "$out" in *run.sh*|*test_cli.py*) fail "arquivos do preparo vazaram para a WP: $out" ;; esac
# tem_dry_run: .py de topo com nome começando por hífen não vira opção do grep
printf '#!/bin/sh\necho "$@"\n' > run.sh; printf 'flag = "--dry-run"\n' > ./-cli.py
assert_contains "$(bash $W WP-01 --tasks $T || true)" "dry-run: ok" "./-cli.py conta para o dry-run"
rm ./-cli.py; git checkout -q -- run.sh
# --base explícito vence
out=$(bash $W WP-01 --tasks $T --base main)
assert_contains "$out" "== diff (base main)" "--base explícito"
# --tasks com barras invertidas (caminho Windows) ainda dá base feat/<slug>
if command -v cygpath >/dev/null 2>&1; then TW=$(cygpath -w "$R/$T"); else TW=$(printf '%s' "$R/$T" | tr '/' '\\'); fi
case "$TW" in *'\'*) ;; *) fail "caminho de teste sem barra invertida: $TW" ;; esac
assert_contains "$(bash $W WP-01 --tasks "$TW" || true)" "== diff (base feat/001-x)" "--tasks Windows"
# .claude/ é ignorado em fora-dos-paths
echo "- nota" >> $T; git add -f $T; git commit -qm orquestrador
out=$(bash $W WP-01 --tasks $T); code=$?
assert_eq 0 $code ".claude/ ignorado"
assert_contains "$out" "fora-dos-paths: ok" ".claude/ ignorado"
echo "# x" >> pkg/envio.py; git commit -qam fora
out=$(bash $W WP-01 --tasks $T || true)
assert_contains "$out" "pkg/envio.py" "fora dos paths listado"
assert_exit 1 bash $W WP-01 --tasks $T
assert_exit 2 bash $W WP-09 --tasks $T
[ "$(printf '%s\n' "$out" | sed -n '/== resumo/,$p' | wc -l)" -le 21 ] || fail "resumo > 20 linhas"
# tasks por padrão: único feature dir
assert_exit 1 bash $W WP-01
# ruff e pytest do .venv do repo vencem os do PATH
mkdir -p .venv/bin
printf '#!/bin/sh\necho ruff-do-venv\n' > .venv/bin/ruff
printf '#!/bin/sh\necho pytest-do-venv\n' > .venv/bin/pytest
chmod +x .venv/bin/ruff .venv/bin/pytest
out=$(bash $W WP-01 --tasks $T || true)
assert_contains "$out" "ruff-do-venv" "ruff do .venv"; assert_contains "$out" "lint: ok" "lint pelo .venv"
assert_contains "$out" "pytest-do-venv" "pytest do .venv"; assert_contains "$out" "testes: ok" "testes pelo .venv"
rm -rf .venv
# sem timeout nem gtimeout: dry-run sem limite, avisado no cabeçalho; gtimeout entra se existir
mkdir -p "$TMP/semto"
for c in git dirname tr tail head grep awk sed cat; do
  p=$(command -v $c); printf '#!/bin/sh\nexec "%s" "$@"\n' "$p" > "$TMP/semto/$c"; chmod +x "$TMP/semto/$c"
done
out=$(PATH="$TMP/semto" "$BASH" $W WP-01 --tasks $T || true)
assert_contains "$out" "== dry-run (sem timeout)" "sem timeout avisado"
assert_contains "$out" "dry-run: ok" "dry-run sem timeout roda"
printf '#!/bin/sh\necho via-gtimeout\nshift 3\nexec "$@"\n' > "$TMP/semto/gtimeout"; chmod +x "$TMP/semto/gtimeout"
out=$(PATH="$TMP/semto" "$BASH" $W WP-01 --tasks $T || true)
assert_contains "$out" "via-gtimeout" "gtimeout usado"
case "$out" in *"(sem timeout)"*) fail "gtimeout presente, mas cabeçalho diz sem timeout" ;; esac

# --- aceite-intacto ---
git checkout -q feat/001-x-WP-01 2>/dev/null || true
git checkout -qb feat/001-x-WP-02 feat/001-x
printf '### WP-01 — coleta\n- Dono: Grom\n- Possui: pkg/coleta.py, tests/**\n' > $T
git add -f $T; git commit -qm tasks2
git branch -f feat/001-x
echo "# c2" >> pkg/coleta.py; git commit -qam coleta2
out=$(bash $W WP-01 --tasks $T); code=$?
assert_eq 0 $code "aceite intacto: exit 0"
assert_contains "$out" "aceite-intacto: ok" "aceite-intacto ok"
assert_eq 7 "$(printf '%s\n' "$out" | sed -n '/== resumo/,$p' | tail -n +2 | wc -l | tr -d ' ')" "resumo com 7 linhas"
assert_contains "$out" "aceite: ausente" "sem tests/aceite: ausente"
mkdir -p tests/aceite; printf 'def test_x():\n    assert True\n' > tests/aceite/test_x.py
git add tests/aceite/test_x.py; git commit -qm aceite
out=$(bash $W WP-01 --tasks $T || true)
assert_contains "$out" "aceite-intacto: falha" "aceite-intacto falha"
if command -v pytest >/dev/null 2>&1; then
  assert_contains "$out" "aceite: ok" "oráculo roda e passa"
  assert_contains "$out" "== aceite (nenhum test_wp* em tests/aceite: rodando o diretório inteiro)" "sem test_wp*: diretório inteiro, avisado"
fi
assert_contains "$out" "tests/aceite/test_x.py" "arquivo de aceite listado"
assert_exit 1 bash $W WP-01 --tasks $T
# oráculo presente sem pytest: falha, não ausente
out=$(PATH="$TMP/semto" "$BASH" $W WP-01 --tasks $T || true)
assert_contains "$out" "aceite: falha" "oráculo sem pytest é falha"
assert_contains "$out" "pytest ausente com oráculo presente" "motivo sem pytest"
# config do pytest vigiada
git checkout -qb feat/001-x-WP-03 feat/001-x
printf 'import pytest\n\n\n@pytest.fixture\ndef dado():\n    return 1\n' > tests/conftest.py; git add tests/conftest.py; git commit -qm conftest
out=$(bash $W WP-01 --tasks $T || true)
assert_contains "$out" "aceite-intacto: ok" "conftest com fixture comum passa"
printf '\n\ndef pytest_collection_modifyitems(config, items):\n    items.clear()\n' >> tests/conftest.py; git commit -qam hook-coleta
out=$(bash $W WP-01 --tasks $T || true)
assert_contains "$out" "aceite-intacto: falha" "hook de coleta no conftest reprova"
assert_contains "$(printf '%s\n' "$out" | sed -n '/== aceite-intacto/,/aceite-intacto:/p')" "tests/conftest.py" "conftest listado"
assert_exit 1 bash $W WP-01 --tasks $T
for cfg in pytest.toml .pytest.toml; do
  git checkout -qb "feat/001-x-cfg$cfg" feat/001-x
  printf '[pytest]\n' > $cfg; git add -f $cfg; git commit -qm "$cfg"
  out=$(bash $W WP-01 --tasks $T || true)
  assert_contains "$out" "aceite-intacto: falha" "$cfg vigiado"
  assert_contains "$out" "$cfg" "$cfg listado"
done
# pyproject.toml: dependência nova não reprova; config do pytest reprova
git checkout -qb feat/001-x-pyproj-dep feat/001-x
printf '[project]\nname = "x"\ndependencies = ["requests", "pytest>=8"]\n\n[project.optional-dependencies]\ntest = [\n    "pytest-mock",\n]\n' > pyproject.toml; git add pyproject.toml; git commit -qm dep
out=$(bash $W WP-01 --tasks $T || true)
assert_contains "$out" "aceite-intacto: ok" "dependência (inclusive pytest-mock) no pyproject.toml não reprova"
git checkout -qb feat/001-x-pyproj-pytest feat/001-x
printf '[tool.pytest.ini_options]\naddopts = "-q"\n' > pyproject.toml; git add pyproject.toml; git commit -qm pytest-cfg
out=$(bash $W WP-01 --tasks $T || true)
assert_contains "$out" "aceite-intacto: falha" "config do pytest no pyproject.toml reprova"
assert_contains "$(printf '%s\n' "$out" | sed -n '/== aceite-intacto/,/aceite-intacto:/p')" "pyproject.toml" "pyproject.toml listado"
# oráculo com skip não vale
if command -v pytest >/dev/null 2>&1; then
  git checkout -qb feat/001-x-WP-04 feat/001-x
  mkdir -p tests/aceite
  printf 'import pytest\n\n\n@pytest.mark.skip(reason="x")\ndef test_a():\n    assert False\n' > tests/aceite/test_a.py
  git add tests/aceite/test_a.py; git commit -qm skip
  out=$(bash $W WP-01 --tasks $T || true)
  assert_contains "$out" "aceite: falha" "skip no oráculo é falha"
  assert_exit 1 bash $W WP-01 --tasks $T
  # sem nenhum teste coletado também é falha
  git checkout -qb feat/001-x-WP-05 feat/001-x
  mkdir -p tests/aceite; printf '# vazio\n' > tests/aceite/helper.py
  git add tests/aceite/helper.py; git commit -qm vazio
  out=$(bash $W WP-01 --tasks $T || true)
  assert_contains "$out" "aceite: falha" "nada coletado é falha"
  # "xfail" no caminho não é xfail: só a linha de resumo do pytest conta
  git checkout -qb feat/001-x-WP-06 feat/001-x
  mkdir -p tests/aceite; printf 'def test_regra():\n    assert True\n' > tests/aceite/test_xfail_regra.py
  git add tests/aceite/test_xfail_regra.py; git commit -qm xfail-no-nome
  out=$(bash $W WP-01 --tasks $T || true)
  assert_contains "$out" "aceite: ok" "xfail no caminho não é falha"
  # xfail de verdade continua falha
  git checkout -qb feat/001-x-WP-07 feat/001-x
  mkdir -p tests/aceite
  printf 'import pytest\n\n\n@pytest.mark.xfail(reason="x")\ndef test_b():\n    assert False\n' > tests/aceite/test_b.py
  git add tests/aceite/test_b.py; git commit -qm xfail
  out=$(bash $W WP-01 --tasks $T || true)
  assert_contains "$out" "aceite: falha" "xfail no oráculo é falha"
  # aceite por WP: test_wp<NN>_*.py roda só o arquivo da WP; --tudo roda o diretório inteiro
  git checkout -qb feat/001-x-WP-09 feat/001-x
  rm -rf tests/aceite; mkdir -p tests/aceite
  printf 'def test_a():\n    assert True\n' > tests/aceite/test_wp01_a.py
  printf 'def test_b():\n    assert False\n' > tests/aceite/test_wp02_b.py
  printf 'def test_c():\n    assert True\n' > tests/aceite/test_wp10_c.py
  tarefas() { # <lane da WP-01>
    printf '### WP-01 — coleta\n- Lane: %s\n- Dono: Grom\n- Possui: pkg/coleta.py, tests/**\n\n' "$1"
    printf '### WP-02 — envio\n- Lane: fazendo\n- Dono: Thrall\n- Possui: pkg/envio.py\n\n'
    printf '### WP-03 — relatório\n- Lane: fazendo\n- Dono: Cairne\n- Possui: pkg/relatorio.py\n\n'
    printf '### WP-10 — cli\n- Lane: fazendo\n- Dono: Baine\n- Possui: pkg/cli.py\n'
  }
  tarefas fazendo > $T
  git add -f $T tests/aceite/test_wp01_a.py tests/aceite/test_wp02_b.py tests/aceite/test_wp10_c.py; git commit -qm aceite-por-wp
  out=$(bash $W WP-01 --tasks $T || true)
  assert_contains "$out" "aceite: ok" "WP-01 roda só test_wp01_*"
  assert_contains "$out" "== aceite (WP-01)" "cabeçalho lista a WP"
  out=$(bash $W WP-02 --tasks $T || true)
  assert_contains "$out" "aceite: falha" "WP-02 roda test_wp02_* e falha"
  out=$(bash $W WP-10 --tasks $T || true)
  assert_contains "$out" "aceite: ok" "WP-10 roda test_wp10_* (não casa com WP-01)"
  assert_contains "$out" "== aceite (WP-10)" "cabeçalho da WP-10"
  out=$(bash $W WP-03 --tasks $T || true)
  assert_contains "$out" "aceite: falha" "há test_wp*, mas nenhum da WP-03: falha"
  assert_contains "$out" "sem arquivo da WP (tests/aceite/test_wp03_*.py)" "motivo: sem arquivo da WP"
  out=$(bash $W WP-01 --tasks $T --tudo || true)
  assert_contains "$out" "aceite: falha" "--tudo roda tests/aceite inteiro"
  assert_contains "$out" "== aceite (--tudo: tests/aceite inteiro)" "cabeçalho do --tudo"
  assert_contains "$out" "testes: ok" "etapa testes não coleta tests/aceite"
  # teto do aceite no modo diretório: teto × arquivos do diretório, não × 1
  printf 'import time\n\ndef test_d():\n    time.sleep(3)\n' > tests/aceite/test_wp03_d.py
  out=$(SDD_ACEITE_TETO=2 bash $W WP-01 --tasks $T --tudo || true)
  case "$out" in *estourado*) fail "--tudo com 4 arquivos e teto 2: limitou a 2 s: $out" ;; esac
  # teste que ignora SIGTERM não passa do teto
  printf 'import signal, time\n\ndef test_d():\n    signal.signal(signal.SIGTERM, signal.SIG_IGN)\n    time.sleep(5)\n' > tests/aceite/test_wp03_d.py
  t0=$SECONDS; out=$(SDD_ACEITE_TETO=1 bash $W WP-03 --tasks $T || true)
  assert_contains "$out" "teto de 1 s estourado" "TERM ignorado: teto estourado"
  [ $((SECONDS - t0)) -lt 4 ] || fail "TERM ignorado passou do teto: $((SECONDS - t0)) s"
  # SIGKILL antes do prazo é falha comum, não teto estourado
  printf 'import os, signal\n\ndef test_d():\n    os.kill(os.getpid(), signal.SIGKILL)\n' > tests/aceite/test_wp03_d.py
  out=$(bash $W WP-03 --tasks $T || true)
  assert_contains "$out" "aceite: falha" "SIGKILL próprio: aceite falha"
  case "$out" in *estourado*) fail "SIGKILL antes do prazo virou teto estourado: $out" ;; esac
  rm tests/aceite/test_wp03_d.py
  # SDD_ACEITE_TETO: 08 é 8 em base 10; zero ou texto reprovam o aceite
  assert_contains "$(SDD_ACEITE_TETO=08 bash $W WP-01 --tasks $T || true)" "aceite: ok" "SDD_ACEITE_TETO=08"
  for v in 0 abc; do
    out=$(SDD_ACEITE_TETO=$v bash $W WP-01 --tasks $T || true)
    assert_contains "$out" "aceite: falha" "SDD_ACEITE_TETO=$v reprova"
    assert_contains "$out" "SDD_ACEITE_TETO inválido: $v" "SDD_ACEITE_TETO=$v nomeado"
  done
  # sem timeout nem gtimeout, exit 124 do pytest é falha comum, não teto estourado
  rm -f "$TMP/semto/gtimeout"; mkdir -p .venv/bin; printf '#!/bin/sh\nexit 124\n' > .venv/bin/pytest; chmod +x .venv/bin/pytest
  out=$(PATH="$TMP/semto" "$BASH" $W WP-01 --tasks $T || true)
  assert_contains "$out" "== aceite (WP-01) (sem timeout)" "aceite sem timeout avisado"
  assert_contains "$out" "aceite: falha" "pytest 124 sem timeout falha"
  case "$out" in *estourado*) fail "sem timeout, 124 virou teto estourado: $out" ;; esac
  rm -rf .venv
  # regressão entre WPs, só com --regressao: a WP-01 pronto quebrada reprova a WP-10
  printf 'def test_a():\n    assert False\n' > tests/aceite/test_wp01_a.py
  git commit -qam wp01-quebrada
  out=$(bash $W WP-10 --tasks $T --regressao || true)
  assert_contains "$out" "aceite: ok" "WP-01 em fazendo não entra na WP-10"
  tarefas pronto > $T
  out=$(bash $W WP-10 --tasks $T || true)
  assert_contains "$out" "aceite: ok" "sem --regressao, só os arquivos da WP"
  assert_contains "$out" "== aceite (WP-10)" "sem --regressao, cabeçalho só da WP"
  out=$(bash $W WP-10 --tasks $T --regressao || true)
  assert_contains "$out" "aceite: falha" "WP-01 pronto quebrada reprova a WP-10 com --regressao"
  assert_contains "$out" "== aceite (WP-10; regressão: WP-01)" "cabeçalho lista a regressão"
  tarefas aprovado > $T
  out=$(bash $W WP-10 --tasks $T --regressao || true)
  assert_contains "$out" "aceite: ok" "WP-01 aprovado (ainda não integrada) não entra"
  case "$out" in *"regressão: WP-01"*) fail "aprovado entrou na regressão: $out" ;; esac
  git checkout -q -- $T
fi
# spec cita tests/aceite, mas o diretório não existe: falha, não ausente
git checkout -qb feat/001-x-WP-08 feat/001-x
rm -rf tests/aceite  # sobras não rastreadas (__pycache__) dos ramos anteriores
printf '\nAceite em `tests/aceite/test_001_x.py`.\n' >>.claude/specs/current/001-x/spec.md
out=$(bash $W WP-01 --tasks $T || true)
assert_contains "$out" "aceite: falha" "oráculo da spec ausente é falha"
assert_contains "$out" "oráculo declarado na spec mas ausente" "motivo da falha"
assert_exit 1 bash $W WP-01 --tasks $T
# --- base: feat/<slug> ausente ---
# A branch da WP (feat/NNN-slug-WP-NN) dá a base; main só em último caso, com aviso no resumo.
bash $SK/scripts/scaffold.sh 002-y >/dev/null
T2=.claude/specs/current/002-y/tasks.md
printf '### WP-01 — coleta\n- Dono: Builder\n- Possui: pkg/coleta.py\n' > $T2
git add -f $T2; git commit -qm tasks-002
git checkout -qb feat/outro; echo "# o" >> pkg/envio.py; git commit -qam outro-envio
git checkout -qb feat/outro-WP-01 feat/outro
echo "# y" >> pkg/coleta.py; git commit -qam coleta-y
out=$(bash $W WP-01 --tasks $T2 || true)
assert_contains "$out" "== diff (base feat/outro" "base pela branch da WP"
assert_contains "$out" "fora-dos-paths: ok" "diff só da WP com a base da branch"
git checkout -q --detach feat/outro-WP-01
out=$(bash $W WP-01 --tasks $T2 || true)
assert_contains "$out" "== diff (base feat/outro" "base pela branch da WP com HEAD desanexado (Reviewer)"
git checkout -qb qualquer; echo "# z" >> pkg/coleta.py; git commit -qam coleta-z
out=$(bash $W WP-01 --tasks $T2 || true)
assert_contains "$out" "== diff (base main" "sem feat/<slug> nem branch da WP: main"
assert_contains "$out" "fora-dos-paths: falha" "com main, o diff traz commits de fora da WP"
assert_contains "$(printf '%s\n' "$out" | sed -n '/== resumo/,$p')" "base: main" "aviso de main no resumo"
out=$(bash $W WP-01 --tasks $T2 --base feat/outro || true)
case "$(printf '%s\n' "$out" | sed -n '/== resumo/,$p')" in *"base: "*) fail "aviso de base com --base explícito: $out" ;; esac
