"""Oráculo de aceite da WP-02 (004-revisor-ui): pool `ui`, prefixo, guarda, nota e inventário (spec D3).

- `roster.json` ganha a chave `ui` (os dez Ancestrais); `pick-name.sh ui` sorteia deles.
- Papel `ui` com a regra do `rev` no `guard-install.sh`, no `pre-commit`, no `path-guard.sh` e no
  `bash-guard.sh`: hoje qualquer papel que não seja `rev` cai na regra do Builder, e um `.sdd-role` com
  `role=ui` e `paths` preenchido deixaria o revisor editar e commitar dentro dos paths.
- `nota.sh ui WP-NN`: a nota `reviewer` com `UI:`, a seção `## UI` literal, `DESIGN.md:` e `Capturas:`
  antes de `Base:`.
- `inventario.sh`: um Ancestral em `equipe.md` sai como `(UIUX Reviewer, equipe.md)`.
Ambiente isolado de orca_falso.py; nenhum orca, maestri ou codex real.
"""

import json
import os
import re
import subprocess
from pathlib import Path

import pytest

from orca_falso import RAIZ, SK, Amb, rc

ANCESTRAIS = ["cenarius", "aviana", "goldrinn", "ashamane", "ursoc", "aessina", "malorne", "tortolla", "agamaggan",
              "ohnahra"]
PICK = SK / "scripts" / "pick-name.sh"
INSTALL = SK / "scripts" / "guard-install.sh"
PATH_GUARD = SK / "hooks" / "path-guard.sh"
BASH_GUARD = SK / "hooks" / "bash-guard.sh"
NOTA = SK / "scripts" / "nota.sh"
INVENTARIO = SK / "scripts" / "inventario.sh"


def roster():
    return json.loads((SK / "roster.json").read_text())


# --- pool e prefixo ---


def test_roster_tem_os_dez_ancestrais_sem_colisao():
    r = roster()
    assert r.get("ui") == ANCESTRAIS, r.get("ui")
    outros = {n.lower() for k, v in r.items() if k != "ui" for n in v}
    assert not outros & set(ANCESTRAIS), outros & set(ANCESTRAIS)


def test_pick_name_ui_sorteia_dos_ancestrais(tmp_path):
    a = Amb(tmp_path, falsos=())
    a.criar_repo()
    vistos = set()
    for _ in range(12):
        r = a.rodar(["bash", str(PICK), "ui", "--em-uso", "/dev/null"], SDD_MODO="subagente", SDD_SEED="")
        rc(r, 0)
        vistos.add(r.stdout.strip())
    assert vistos and all(n.lower() in ANCESTRAIS for n in vistos), vistos
    assert all(n[:1].isupper() for n in vistos), vistos
    r = a.rodar(["bash", str(PICK), "xx"], SDD_MODO="subagente")
    rc(r, 2)


# --- guarda ---


def worktree(tmp_path, role="ui", paths="src/**"):
    """Repo git com o papel no formato do guard-install.sh, nos dois lugares (E2 da 005)."""
    wt = tmp_path / "wt"
    (wt / "src").mkdir(parents=True)
    (wt / "src" / "a.py").write_text("a = 1\n")
    g = ["git", "-C", str(wt)]
    subprocess.run([*g, "init", "-q", "-b", "main"], check=True)
    for k, v in (("user.email", "teste@example.com"), ("user.name", "Teste"), ("commit.gpgsign", "false")):
        subprocess.run([*g, "config", k, v], check=True)
    subprocess.run([*g, "add", "-A"], check=True)
    subprocess.run([*g, "commit", "-q", "-m", "inicial"], check=True)
    papel = f"role={role}\nwp=WP-01\npaths={paths}\nroot={SK}\naceite=tests/aceite/**\n"
    (wt / ".git" / "sdd-role").write_text(papel)
    (wt / ".sdd-role").write_text(papel)
    return wt


def papel_gravado(path):
    """Papel que o guard-install.sh gravou: <git-dir>/sdd-role ou, se não existe, <worktree>/.sdd-role (E2 da 005)."""
    gd = subprocess.run(["git", "-C", str(path), "rev-parse", "--absolute-git-dir"], capture_output=True, text=True,
                        check=True).stdout.strip()
    f = Path(gd) / "sdd-role"
    if not f.is_file():
        f = Path(path) / ".sdd-role"
    return dict(l.split("=", 1) for l in f.read_text().splitlines() if "=" in l)


def hook(script, cwd, tool, tool_input):
    entrada = json.dumps({"tool_name": tool, "cwd": str(cwd), "tool_input": tool_input})
    return subprocess.run(["bash", str(script)], input=entrada, capture_output=True, text=True, cwd=str(cwd),
                          timeout=30)


def test_guard_install_aceita_ui(tmp_path):
    a = Amb(tmp_path, falsos=())
    r = a.criar_repo()
    res = a.rodar(["bash", str(INSTALL), str(r), "ui", "-", ""])
    rc(res, 0)
    sdd = papel_gravado(r)
    assert sdd["role"] == "ui", sdd


def test_pre_commit_com_role_ui_barra_todo_commit(tmp_path):
    wt = worktree(tmp_path)
    env = dict(os.environ, SDD_GIT_MANAGER="1")
    install = subprocess.run(["bash", str(INSTALL), str(wt), "ui", "-", "src/**"], capture_output=True, text=True)
    rc(install, 0)
    (wt / "src" / "a.py").write_text("a = 2\n")
    subprocess.run(["git", "-C", str(wt), "add", "src/a.py"], check=True)
    r = subprocess.run(["git", "-C", str(wt), "commit", "-q", "-m", "x"], capture_output=True, text=True, env=env)
    assert r.returncode != 0, "o pre-commit deixou o UIUX Reviewer commitar dentro dos paths"


@pytest.mark.parametrize("tool", ["Edit", "Write"])
def test_path_guard_com_role_ui_barra_edicao_dentro_dos_paths(tmp_path, tool):
    wt = worktree(tmp_path)
    r = hook(PATH_GUARD, wt, tool, {"file_path": str(wt / "src" / "a.py"), "content": "a = 3\n"})
    assert r.returncode == 2, f"rc={r.returncode} stderr={r.stderr!r}"
    assert r.stderr.strip()


@pytest.mark.parametrize("cmd", ["echo 1 > src/a.py", "sed -i '' 's/1/2/' src/a.py", "touch src/novo.py"])
def test_bash_guard_com_role_ui_barra_escrita_no_worktree(tmp_path, cmd):
    wt = worktree(tmp_path)
    r = hook(BASH_GUARD, wt, "Bash", {"command": cmd})
    assert r.returncode == 2, f"{cmd!r}: rc={r.returncode} stderr={r.stderr!r}"
    assert r.stderr.strip()


def test_bash_guard_com_role_ui_deixa_temporario_livre(tmp_path):
    wt = worktree(tmp_path)
    for cmd in ("mkdir -p /tmp/sdd-ui/x && echo ok > /tmp/sdd-ui/x/captura.txt", "cat src/a.py", "echo 1 > /dev/null"):
        r = hook(BASH_GUARD, wt, "Bash", {"command": cmd})
        assert r.returncode == 0, f"{cmd!r}: rc={r.returncode} stderr={r.stderr!r}"


def test_guardrails_cita_o_papel_ui():
    t = (SK / "references" / "guardrails.md").read_text()
    assert "role=ui" in t, "guardrails.md sem role=ui"


# --- nota ---

SLUG = "009-tela"
TASKS = """# Tasks — 009-tela

### WP-01 — tela de filtro
- Lane: planejado
- Dono: Builder
- Possui: web/filtro.tsx
- Aceite: oráculo verde
"""
BLOCO = """### WP-01 — tela de filtro
- Lane: planejado
- Dono: Builder
- Possui: web/filtro.tsx
- Aceite: oráculo verde"""
SECAO_UI = """## UI
- Superfície e modo: filtro · Operate
- Estados exigidos: padrão, vazio, erro
- Rodar: npm run dev, porta 5173"""
SPEC = f"""# Spec — 009-tela

## Objetivo

Filtro.

{SECAO_UI}


## WP-01 — tela de filtro

- Objetivo: filtrar.

## WP-02 — outra

- Objetivo: outra.
"""
SECAO_WP01 = """## WP-01 — tela de filtro

- Objetivo: filtrar."""


@pytest.fixture
def fx(tmp_path):
    repo = tmp_path / "repo"
    d = repo / ".claude" / "specs" / "current" / SLUG
    d.mkdir(parents=True)
    (d / "tasks.md").write_text(TASKS)
    (d / "spec.md").write_text(SPEC)
    home = tmp_path / "home"
    home.mkdir()
    link = tmp_path / "sk"
    os.symlink(os.path.realpath(SK), link)
    env = dict(os.environ, HOME=str(home), SDD_SK_LINK=str(link))
    return {"repo": repo, "env": env, "link": str(link), "T": str(d / "tasks.md"), "S": str(d / "spec.md"),
            "B": str(repo / ".claude" / "specs" / "bloqueios.md")}


def nota(fx, *args):
    return subprocess.run(["bash", str(NOTA), *args], cwd=str(fx["repo"]), env=fx["env"], capture_output=True,
                          text=True, timeout=30)


def nota_ui(fx, wp="WP-01"):
    return nota(fx, "ui", wp, "--tasks", fx["T"], "--orch", "Antonidas", "--git", "Gazlowe")


def esperado(fx, design):
    return "\n".join(
        [
            "Orchestrator: Antonidas · Git Manager: Gazlowe",
            BLOCO,
            f'Spec: {fx["S"]}, seção "## WP-01 — tela de filtro"',
            SECAO_WP01,
            f'Bloqueios: {fx["B"]}',
            f'wp-check: {fx["link"]}/scripts/wp-check.sh WP-01 --tasks {fx["T"]} --regressao',
            f'UI: {fx["S"]}, seção "## UI"',
            SECAO_UI,
            f"DESIGN.md: {design}",
            f"Capturas: $TMPDIR/sdd-ui/{SLUG}/WP-01",
            f"Base: feat/{SLUG}",
        ]
    ) + "\n"


def test_nota_ui_exata_sem_design_md(fx):
    r = nota_ui(fx)
    rc(r, 0)
    assert r.stdout == esperado(fx, "ausente")


def test_nota_ui_exata_com_design_md(fx):
    (fx["repo"] / "DESIGN.md").write_text("# Design\n")
    r = nota_ui(fx)
    rc(r, 0)
    assert r.stdout == esperado(fx, str(fx["repo"] / "DESIGN.md"))


def test_nota_ui_sem_secao_ui_sai_2_sem_stdout(fx):
    Path(fx["S"]).write_text(SPEC.replace(SECAO_UI, "## Notas\n- nada"))
    r = nota_ui(fx)
    rc(r, 2)
    assert r.stdout == ""


def test_notas_antigas_continuam(fx):
    r = nota(fx, "reviewer", "WP-01", "--tasks", fx["T"], "--orch", "Antonidas", "--git", "Gazlowe")
    rc(r, 0)
    assert "UI:" not in r.stdout and "Capturas:" not in r.stdout
    r = nota(fx, "--help")
    rc(r, 0)
    assert re.search(r"[<|]ui[|>]", r.stdout.split("\n", 1)[0]), r.stdout


# --- inventário ---


def test_inventario_mostra_o_ancestral_como_uiux_reviewer(tmp_path):
    a = Amb(tmp_path, falsos=())
    r = a.criar_repo()
    (r / ".claude" / "specs").mkdir(parents=True)
    (r / ".claude" / "specs" / "equipe.md").write_text("- Builder Grom\n- UIUX Reviewer Cenarius\n")
    res = a.rodar(["bash", str(INVENTARIO)], SDD_MODO="subagente")
    rc(res, 0)
    con = [l for l in res.stdout.splitlines() if l.startswith("conectados:")]
    assert con, res.stdout
    assert "Cenarius (UIUX Reviewer, equipe.md)" in con[0], con[0]
    assert "Grom (Builder, equipe.md)" in con[0], con[0]


# --- testes de shell da WP ---


@pytest.mark.parametrize("nome", ["test_pick_name", "test_guard", "test_bash_guard", "test_nota", "test_inventario"])
def test_testes_de_shell_da_wp_existem(nome):
    # E4 da 005: os scripts rodam na etapa testes do wp-check.sh (tests/run.sh), não aqui.
    t = RAIZ / "tests" / f"{nome}.sh"
    assert t.is_file(), t
