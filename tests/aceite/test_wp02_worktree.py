"""Oráculo de aceite da WP-02 (003-orca): worktrees do Orca (D4).

`scripts/worktree.sh <wp|rev> NNN-slug [WP-NN] [--paths <csv>]`, rodado no checkout principal.
No modo Orca, cria pelo `orca worktree create` (o falso cria um worktree git de verdade em
$FAKE_WS e responde `result.worktree.path`); nos outros modos, `git worktree add` em `.worktrees/`.
Nos dois, `guard-install.sh` e `setup.sh`, se existir. Falsos em orca_falso.py.
"""

import subprocess
from pathlib import Path

import pytest

from orca_falso import SK, Amb, rc, tem_par, valor_de

WORKTREE = SK / "scripts" / "worktree.sh"
SLUG = "003-x"
PATHS = "pkg/a.py,pkg/b/**"


@pytest.fixture
def amb(tmp_path):
    a = Amb(tmp_path)
    r = a.criar_repo()
    (r / "setup.sh").write_text("#!/bin/sh\ntouch .setup-rodou\n")
    subprocess.run(["git", "-C", str(r), "add", "-A"], check=True)
    subprocess.run(["git", "-C", str(r), "commit", "-q", "-m", "setup"], check=True)
    subprocess.run(["git", "-C", str(r), "branch", f"feat/{SLUG}"], check=True)
    return a


def wt(amb, *args, modo="orca"):
    return amb.rodar(["bash", str(WORKTREE), *args], SDD_MODO=modo)


def creates(amb):
    return [c for c in amb.orca() if c[:2] == ["worktree", "create"]]


def role(path):
    """Papel gravado: <git-dir>/sdd-role ou, se não existe, <worktree>/.sdd-role (E2 da 005)."""
    gd = subprocess.run(["git", "-C", str(path), "rev-parse", "--absolute-git-dir"], capture_output=True, text=True,
                        check=True).stdout.strip()
    f = Path(gd) / "sdd-role"
    if not f.is_file():
        f = Path(path) / ".sdd-role"
    return dict(l.split("=", 1) for l in f.read_text().splitlines() if "=" in l)


def anexado(path):
    return subprocess.run(["git", "-C", str(path), "symbolic-ref", "-q", "HEAD"], capture_output=True).returncode == 0


def test_wp_no_orca_cria_com_a_branch_da_convencao(amb):
    r = wt(amb, "wp", SLUG, "WP-01", "--paths", PATHS)
    rc(r, 0)
    cs = creates(amb)
    assert len(cs) == 1, amb.orca()
    c = cs[0]
    assert tem_par(c, "--branch", f"feat/{SLUG}-WP-01"), c
    assert tem_par(c, "--base-branch", f"feat/{SLUG}"), c
    assert tem_par(c, "--environment", "local"), c
    assert tem_par(c, "--name", f"{amb.repo.name}-{SLUG}-WP-01"), c
    assert tem_par(c, "--parent-worktree", "active"), c
    assert tem_par(c, "--setup", "skip"), c
    assert "--json" in c, c


def test_wp_no_orca_imprime_o_caminho_na_primeira_linha_com_guarda_e_setup(amb):
    r = wt(amb, "wp", SLUG, "WP-01", "--paths", PATHS)
    rc(r, 0)
    caminho = Path(r.stdout.splitlines()[0])
    assert caminho.resolve() == (amb.ws / f"{amb.repo.name}-{SLUG}-WP-01").resolve(), r.stdout
    assert anexado(caminho)
    sdd = role(caminho)
    assert (sdd["role"], sdd["wp"], sdd["paths"]) == ("bld", "WP-01", PATHS), sdd
    assert (caminho / ".setup-rodou").exists(), "setup.sh não rodou no worktree"


def test_rev_no_orca_termina_desanexado_com_guarda_de_reviewer(amb):
    r = wt(amb, "rev", SLUG)
    rc(r, 0)
    c = creates(amb)[0]
    assert tem_par(c, "--branch", f"feat/{SLUG}-rev"), c
    assert tem_par(c, "--base-branch", f"feat/{SLUG}"), c
    assert tem_par(c, "--name", f"{amb.repo.name}-{SLUG}-rev"), c
    caminho = Path(r.stdout.splitlines()[0])
    assert caminho.resolve() == (amb.ws / valor_de(c, "--name")).resolve(), r.stdout
    assert not anexado(caminho), "o worktree do Reviewer precisa terminar desanexado"
    assert role(caminho)["role"] == "rev"
    assert (caminho / ".setup-rodou").exists()


@pytest.mark.parametrize("modo", ["maestri", "subagente"])
def test_fora_do_orca_usa_worktrees_sem_chamar_o_orca(amb, modo):
    r = wt(amb, "wp", SLUG, "WP-01", "--paths", PATHS, modo=modo)
    rc(r, 0)
    esperado = amb.repo / ".worktrees" / "WP-01"
    assert Path(r.stdout.splitlines()[0]).resolve() == esperado.resolve(), r.stdout
    br = subprocess.run(["git", "-C", str(esperado), "branch", "--show-current"], capture_output=True, text=True)
    assert br.stdout.strip() == f"feat/{SLUG}-WP-01"
    assert role(esperado)["role"] == "bld"
    r2 = wt(amb, "rev", SLUG, modo=modo)
    rc(r2, 0)
    rev = amb.repo / ".worktrees" / "rev"
    assert Path(r2.stdout.splitlines()[0]).resolve() == rev.resolve()
    assert not anexado(rev)
    assert amb.orca() == [], "fora do modo Orca o worktree.sh não chama o orca"


def test_falha_do_orca_sai_3_com_a_saida_no_stderr(amb):
    amb.responde("worktree_create", saida="erro do orca: branch já existe\n", rc=1)
    r = wt(amb, "wp", SLUG, "WP-01", "--paths", PATHS)
    rc(r, 3)
    assert "erro do orca: branch já existe" in r.stderr


@pytest.mark.parametrize(
    "args",
    [
        [],
        ["xx", SLUG],
        ["wp", SLUG],
        ["wp", SLUG, "WP-01"],
        ["wp", "", "WP-01", "--paths", PATHS],
        ["wp", SLUG, "WP-01", "--paths", PATHS, "--extra"],
    ],
)
def test_argumento_invalido_sai_2_sem_chamar_nada(amb, args):
    r = wt(amb, *args)
    rc(r, 2)
    assert amb.orca() == []
    lista = subprocess.run(["git", "-C", str(amb.repo), "worktree", "list"], capture_output=True, text=True)
    assert len(lista.stdout.splitlines()) == 1, lista.stdout


def test_help_sai_0(amb):
    r = amb.rodar(["bash", str(WORKTREE), "--help"])
    rc(r, 0)
    assert r.stdout.startswith("uso:")
    assert amb.orca() == []
