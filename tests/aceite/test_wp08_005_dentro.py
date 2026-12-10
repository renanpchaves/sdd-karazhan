"""Oráculo de aceite da WP-08 (005-endurecer): um parser do `## Dentro` e um tradutor de glob (spec D14).

Repos de fixture em diretório temporário; a spec arquivada da 004 é copiada para `current/` de um
repo com os mesmos caminhos rastreados (arquivos vazios). Só stdlib.
"""

import re
import subprocess

import pytest

from guarda_005 import RAIZ, SK, git

TASKS_SH = SK / "lib" / "tasks.sh"
DONOS = SK / "scripts" / "donos.sh"
TOCA = SK / "scripts" / "toca-ui.sh"
ARQ_004 = RAIZ / ".claude" / "specs" / "archive" / "revisao" / "004-revisor-ui"


def fixture(base, slug, spec, tasks, arquivos):
    r = base / "proj"
    d = r / ".claude" / "specs" / "current" / slug
    d.mkdir(parents=True)
    (d / "spec.md").write_text(spec)
    (d / "tasks.md").write_text(tasks)
    for f in arquivos:
        (r / f).parent.mkdir(parents=True, exist_ok=True)
        (r / f).write_text("")
    git(base, "init", "-q", "-b", "main", str(r))
    for k, v in (("user.email", "teste@example.com"), ("user.name", "Teste"), ("commit.gpgsign", "false")):
        git(r, "config", k, v)
    git(r, "add", "-A")
    git(r, "commit", "-q", "-m", "inicial")
    return r


def donos(r, slug):
    return subprocess.run(["bash", str(DONOS), slug], cwd=str(r), capture_output=True, text=True, timeout=60)


SPEC = """# Spec

## Dentro

Paths:

- `pkg/a.py` — a coleta
- pkg/b.py: o envio
- `deploy/**`, o deploy
- pkg/c.py (só a função x)
- tests/aceite/test_wp01_x.py, test_wp02_x.py (dono: o Architect)

## Fora

- pkg/z.py
"""

TASKS = """### WP-01 — a
- Possui: pkg/a.py, pkg/c.py

### WP-02 — b
- Possui: pkg/b.py, deploy/**
"""


def test_item17_dentro_no_formato_da_004(tmp_path):
    r = fixture(tmp_path, "001-x", SPEC, TASKS, ["pkg/a.py", "pkg/b.py", "pkg/c.py", "deploy/x.plist",
                                                    "tests/aceite/test_wp01_x.py"])
    p = donos(r, "001-x")
    assert p.returncode == 0, p.stdout + p.stderr
    assert p.stdout.splitlines()[0] == "orfaos: 0", p.stdout


def test_item17_spec_arquivada_da_004(tmp_path):
    rastreados = git(RAIZ, "ls-files", "skills", "tests", "hooks", "README.md", "CHANGELOG.md").stdout.split()
    r = fixture(tmp_path, "004-revisor-ui", (ARQ_004 / "spec.md").read_text(), (ARQ_004 / "tasks.md").read_text(),
                rastreados)
    p = donos(r, "004-revisor-ui")
    assert p.stdout.splitlines()[0] == "orfaos: 0", p.stdout


def test_dentro_itens_le_o_primeiro_token(tmp_path):
    s = tmp_path / "spec.md"
    s.write_text(SPEC + "<!--\n## Dentro\n- comentado/x.py\n-->\n")
    p = subprocess.run(["bash", "-c", f'. "{TASKS_SH}"; dentro_itens "$1"', "_", str(s)],
                       capture_output=True, text=True)
    assert p.returncode == 0, p.stderr
    assert p.stdout.split() == ["pkg/a.py", "pkg/b.py", "deploy/**", "pkg/c.py", "tests/aceite/test_wp01_x.py"], p.stdout


@pytest.mark.parametrize("script", [DONOS, TOCA])
def test_donos_e_toca_ui_usam_dentro_itens(script):
    t = script.read_text()
    assert "dentro_itens" in t, f"{script.name} não usa dentro_itens"
    codigo = "\n".join(l for l in t.splitlines() if not l.lstrip().startswith("#"))
    assert not re.search(r"Dentro\[", codigo), f"{script.name} ainda lê o ## Dentro com awk próprio"


def test_glob_re_so_em_lib_tasks():
    assert re.search(r"^glob_re\(\)", TASKS_SH.read_text(), re.M), "lib/tasks.sh sem glob_re"
    assert not re.search(r"^glob_re\(\)", TOCA.read_text(), re.M), "toca-ui.sh ainda tem glob_re próprio"


CASOS = [
    ("pkg/**", "pkg/a.py", 0), ("pkg/**", "pkg/s/b.py", 0), ("pkg/**", "pkgx/a.py", 1),
    ("**/x", "x", 0), ("**/x", "a/b/x", 0), ("pkg/*.py", "pkg/s/a.py", 1), ("pkg/?.py", "pkg/a.py", 0),
    ("pkg/", "pkg/a/b.py", 0), ("./pkg/a.py", "/pkg/a.py", 0), ("a.b", "axb", 1), ("pkg/[ab].py", "pkg/a.py", 1),
]


@pytest.mark.parametrize("g,p,rc", CASOS)
def test_glob_match_igual_ao_de_hoje(g, p, rc):
    r = subprocess.run(["bash", "-c", f'. "{TASKS_SH}"; glob_match "$1" "$2"', "_", g, p])
    assert r.returncode == rc, (g, p)


def test_toca_ui_le_o_mesmo_primeiro_token(tmp_path):
    spec = "# Spec\n\n## Dentro\n\n- `templates/email.html` — o e-mail\n"
    r = fixture(tmp_path, "001-x", spec, "### WP-01 — a\n- Possui: templates/email.html\n", ["README.md"])
    p = subprocess.run(["bash", str(TOCA), "--spec", ".claude/specs/current/001-x/spec.md"], cwd=str(r),
                       capture_output=True, text=True, timeout=60)
    assert p.stdout.splitlines()[0] == "ui: sim", p.stdout
