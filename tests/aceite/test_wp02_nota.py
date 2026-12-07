"""Oráculo de aceite da WP-02 (002-licoes-em-script): nota do agente por script.

Roda `scripts/nota.sh` contra um repo de fixture em tmp, com HOME temporário e
SDD_SK_LINK apontando para a skill deste repo. Só stdlib e pytest.
"""

import os
import subprocess
from pathlib import Path

import pytest

RAIZ = Path(__file__).resolve().parents[2]
SK = RAIZ / "skills" / "sdd-karazhan"
NOTA = SK / "scripts" / "nota.sh"
SLUG = "007-filtro"

TASKS = """# Tasks — 007-filtro

<!--
### WP-01 — <título>
- Possui: <exemplo comentado>
-->

### WP-01 — filtro por empresa
- Lane: planejado
- Dono: Builder
- Possui: pkg/relatorio.py, tests/test_relatorio.py
- Objetivo: filtrar por empresa
- Aceite: oráculo verde

### WP-02 — exportar
- Lane: planejado
- Possui: pkg/exportar.py

### WP-010 — armadilha de prefixo
- Possui: pkg/dez.py
"""

BLOCO_WP01 = """### WP-01 — filtro por empresa
- Lane: planejado
- Dono: Builder
- Possui: pkg/relatorio.py, tests/test_relatorio.py
- Objetivo: filtrar por empresa
- Aceite: oráculo verde"""

SPEC = """# Spec — 007-filtro

## Objetivo

Filtro.

## WP-010 — armadilha de prefixo

- não é a WP-01

## WP-01 — filtro por empresa

- Objetivo: filtrar.
- Aceite:
  - critério literal, com `crase` e acento

### Detalhe interno

- continua na seção

## WP-02 — exportar

- Objetivo: exportar.
"""

SECAO_WP01 = """## WP-01 — filtro por empresa

- Objetivo: filtrar.
- Aceite:
  - critério literal, com `crase` e acento

### Detalhe interno

- continua na seção"""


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
    env = dict(os.environ)
    env["HOME"] = str(home)
    env["SDD_SK_LINK"] = str(link)
    return {
        "repo": repo,
        "env": env,
        "link": str(link),
        "T": str(d / "tasks.md"),
        "S": str(d / "spec.md"),
        "B": str(repo / ".claude" / "specs" / "bloqueios.md"),
        "D": str(repo / ".claude" / "specs" / "decisoes.md"),
    }


def nota(fx, *args, cwd=None, env=None):
    return subprocess.run(
        ["bash", str(NOTA), *args],
        cwd=str(cwd or fx["repo"]),
        env=env or fx["env"],
        capture_output=True,
        text=True,
        timeout=30,
    )


def padrao(fx, papel, wp="WP-01", tasks=None):
    return nota(fx, papel, wp, "--tasks", tasks or fx["T"], "--orch", "Antonidas", "--git", "Gazlowe #2")


def ok(r):
    assert r.returncode == 0, f"rc={r.returncode} stderr={r.stderr!r}"
    return r.stdout


def falha2(r):
    assert r.returncode == 2, f"rc={r.returncode} stdout={r.stdout!r}"
    assert r.stdout == "", f"nota parcial no stdout: {r.stdout!r}"
    assert r.stderr.strip(), "sem mensagem em stderr"


def esperado_builder(fx):
    return "\n".join(
        [
            "Orchestrator: Antonidas · Git Manager: Gazlowe #2",
            BLOCO_WP01,
            f'Spec: {fx["S"]}, seção "## WP-01 — filtro por empresa"',
            SECAO_WP01,
            f'Bloqueios: {fx["B"]}',
            f'Decisões: {fx["D"]}',
            f'wp-check: {fx["link"]}/scripts/wp-check.sh WP-01 --tasks {fx["T"]}',
            f"Base: feat/{SLUG}",
        ]
    ) + "\n"


def test_nota_do_builder_exata(fx):
    assert ok(padrao(fx, "builder")) == esperado_builder(fx)


def test_nota_do_reviewer_exata(fx):
    esperado = "\n".join(
        [
            "Orchestrator: Antonidas · Git Manager: Gazlowe #2",
            BLOCO_WP01,
            f'Spec: {fx["S"]}, seção "## WP-01 — filtro por empresa"',
            SECAO_WP01,
            f'Bloqueios: {fx["B"]}',
            f'wp-check: {fx["link"]}/scripts/wp-check.sh WP-01 --tasks {fx["T"]} --regressao',
            f"Base: feat/{SLUG}",
        ]
    ) + "\n"
    assert ok(padrao(fx, "reviewer")) == esperado


def test_nota_do_pouso_exata(fx):
    esperado = "\n".join(
        [
            "Orchestrator: Antonidas · Git Manager: Gazlowe #2",
            "WP: andar (pouso)",
            f'Spec: {fx["S"]}',
            f'Bloqueios: {fx["B"]}',
            f'wp-check: {fx["link"]}/scripts/wp-check.sh WP-02 --tasks {fx["T"]} --tudo',
            "Critério: aprovar = aceite: ok com --tudo e testes: ok; diff vazio esperado",
            f"Base: feat/{SLUG}",
        ]
    ) + "\n"
    assert ok(padrao(fx, "pouso", wp="WP-02")) == esperado


def test_wp_de_exemplo_em_comentario_e_ignorada(fx):
    out = ok(padrao(fx, "builder"))
    assert "<título>" not in out
    assert "exemplo comentado" not in out
    assert out.count("### WP-01") == 1


def test_secao_termina_no_proximo_wp_e_mantem_subtitulos(fx):
    out = ok(padrao(fx, "builder"))
    assert "### Detalhe interno" in out and "- continua na seção" in out
    assert "## WP-02" not in out and "exportar" not in out


def test_wp01_nao_pega_wp010(fx):
    out = ok(padrao(fx, "builder"))
    assert "WP-010" not in out and "armadilha" not in out and "pkg/dez.py" not in out
    out10 = ok(padrao(fx, "builder", wp="WP-010"))
    assert "- não é a WP-01" in out10 and "filtrar" not in out10


def test_tasks_relativo_vira_absoluto(fx):
    rel = f".claude/specs/current/{SLUG}/tasks.md"
    assert ok(padrao(fx, "builder", tasks=rel)) == esperado_builder(fx)


def test_wp_inexistente_sai_2_sem_stdout(fx):
    falha2(padrao(fx, "builder", wp="WP-09"))
    falha2(padrao(fx, "pouso", wp="WP-09"))


def test_secao_inexistente_sai_2_sem_stdout(fx):
    Path(fx["S"]).write_text(SPEC.replace("## WP-02 — exportar", "## Outra coisa"))
    falha2(padrao(fx, "builder", wp="WP-02"))
    falha2(padrao(fx, "reviewer", wp="WP-02"))


def test_link_sem_wp_check_sai_2_sem_stdout(fx, tmp_path):
    vazio = tmp_path / "vazio"
    vazio.mkdir()
    env = dict(fx["env"])
    env["SDD_SK_LINK"] = str(vazio)
    falha2(nota(fx, "builder", "WP-01", "--tasks", fx["T"], "--orch", "A", "--git", "G", env=env))
    env["SDD_SK_LINK"] = str(tmp_path / "nao-existe")
    falha2(nota(fx, "builder", "WP-01", "--tasks", fx["T"], "--orch", "A", "--git", "G", env=env))


@pytest.mark.parametrize(
    "args",
    [
        ["architect", "WP-01", "--tasks", "{T}", "--orch", "A", "--git", "G"],
        ["builder", "--tasks", "{T}", "--orch", "A", "--git", "G"],
        ["builder", "WP-01", "--orch", "A", "--git", "G"],
        ["builder", "WP-01", "--tasks", "{T}", "--git", "G"],
        ["builder", "WP-01", "--tasks", "{T}", "--orch", "A"],
        ["builder", "WP-01", "--tasks", "/nao/existe/tasks.md", "--orch", "A", "--git", "G"],
        [],
    ],
)
def test_papel_invalido_e_argumento_faltando_saem_2(fx, args):
    falha2(nota(fx, *[a.replace("{T}", fx["T"]) for a in args]))


def test_spec_ausente_sai_2(fx):
    os.remove(fx["S"])
    falha2(padrao(fx, "builder"))


def test_help_sai_0(fx):
    r = nota(fx, "--help")
    assert r.returncode == 0
    assert r.stdout.startswith("uso:")


def test_suite_tem_test_nota_e_passa(tmp_path):
    assert (RAIZ / "tests" / "test_nota.sh").is_file()
    home = tmp_path / "h"
    home.mkdir()
    fbin = tmp_path / "bin"
    fbin.mkdir()
    (fbin / "maestri").write_text("#!/bin/sh\nexit 0\n")
    (fbin / "maestri").chmod(0o755)
    env = dict(os.environ)
    env["HOME"] = str(home)
    env["PATH"] = f"{fbin}{os.pathsep}{env.get('PATH', '')}"
    env.pop("SDD_SK_LINK", None)
    r = subprocess.run(["bash", "tests/run.sh"], cwd=RAIZ, env=env, capture_output=True, text=True, timeout=900)
    assert r.returncode == 0, r.stdout[-2000:] + r.stderr[-2000:]
    assert "PASS test_nota" in r.stdout
