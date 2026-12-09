"""Oráculo de aceite da WP-04 (003-orca): roles, references/orca.md e painel (D3, D5).

Os roles citam os três modos e apontam para references/orca.md; o orca.md traz o bloco
"Retorno no Orca", os pré-requisitos de permissão e a regra de execpolicy do Codex; o painel no modo
Orca grava painel.md e põe o comentário no worktree, sem maestri. Falsos em orca_falso.py.
"""

import re
import subprocess

import pytest

from orca_falso import RAIZ, REGRA, SK, Amb, rc, tem_par, valor_de

ORCA_MD = SK / "references" / "orca.md"
PAINEL = SK / "scripts" / "painel.sh"
ROLES = sorted((SK / "agents").glob("*.md"))
PERMISSOES = [
    "Bash(<SK>/scripts/wp-check.sh:*)",
    "Bash(orca orchestration send:*)",
    "Bash(orca orchestration ask:*)",
    "Bash(orca orchestration task-update:*)",
    "Bash(python3 -m pytest:*)",
    "Bash(bash tests/run.sh)",
]


def orca_md():
    assert ORCA_MD.is_file(), "references/orca.md ausente"
    return ORCA_MD.read_text()


@pytest.mark.parametrize("role", ROLES, ids=lambda p: p.name)
def test_role_cita_os_tres_modos_e_aponta_para_orca_md(role):
    t = role.read_text()
    assert "references/orca.md" in t, role.name
    for modo in ("Orca", "Maestri", "subagente"):
        assert modo in t, f"{role.name} não cita {modo}"


def test_orca_md_tem_o_bloco_retorno_no_orca():
    t = orca_md()
    assert re.search(r"^## Retorno no Orca\s*$", t, re.M), "título ## Retorno no Orca ausente"
    resto = t.split("## Retorno no Orca", 1)[1]
    partes = resto.split("```")
    assert len(partes) >= 3, "o bloco Retorno no Orca precisa ser um bloco cercado (```)"
    bloco = partes[1]
    for trecho in ("--type worker_done", "--outcome", "--type escalation", "orca orchestration ask", "--body-file"):
        assert trecho in bloco, f"{trecho} ausente do bloco"


def test_orca_md_hooks_no_padrao_e_trust_nunca_por_tecla():
    t = orca_md().lower()
    assert "hooks" in t and "padrão" in t
    assert "trust" in t and "tecla" in t


def test_orca_md_traz_as_regras_de_permissions():
    t = orca_md()
    assert "/permissions" in t
    for regra in PERMISSOES:
        assert regra in t, regra


def test_orca_md_pre_requisito_approve_for_me():
    t = orca_md()
    for trecho in ("Approve for me", "full-access", "Settings > Agents"):
        assert trecho in t, trecho


def test_orca_md_regra_de_execpolicy_literal():
    t = orca_md()
    assert REGRA in t, "regra de execpolicy ausente ou diferente da literal"
    for trecho in ("~/.codex/rules/default.rules", "runtime_access_denied", "EPERM", "deadlock", "codex execpolicy check"):
        assert trecho in t, trecho


def test_orca_md_escalacao_falsa_na_abertura_do_codex():
    t = orca_md()
    assert "Worker stopped without reporting" in t
    assert "approv" in t


def test_limites_de_palavras_continuam():
    r = subprocess.run(["bash", "tests/test_docs.sh"], cwd=RAIZ, capture_output=True, text=True, timeout=120)
    assert r.returncode == 0, r.stdout[-1500:] + r.stderr[-1500:]


@pytest.fixture
def amb(tmp_path):
    a = Amb(tmp_path)
    r = a.criar_repo()
    d = r / ".claude" / "specs" / "current" / "003-x"
    d.mkdir(parents=True)
    (d / "tasks.md").write_text(
        "# Tasks — 003-x\n\n### WP-01 — a\n- Lane: pronto\n- Dono: Builder\n- Possui: a.py\n\n"
        "### WP-02 — b\n- Lane: em andamento\n- Dono: Builder\n- Possui: b.py\n"
    )
    return a


def test_painel_no_orca_grava_painel_md_e_comenta_o_worktree(amb):
    r = amb.rodar(["bash", str(PAINEL), "003-x", "--publicar"], SDD_MODO="orca")
    rc(r, 0)
    painel = amb.repo / ".claude" / "specs" / "painel.md"
    assert painel.is_file() and "WP-01" in painel.read_text()
    sets = [c for c in amb.orca() if c[:2] == ["worktree", "set"]]
    assert len(sets) == 1, amb.orca()
    c = sets[0]
    assert tem_par(c, "--worktree", "current"), c
    assert tem_par(c, "--environment", "local"), c
    comentario = valor_de(c, "--comment")
    assert comentario and comentario.startswith("003-x: "), comentario
    assert "1/2 pronto" in comentario, comentario
    assert amb.maestri() == [], "painel no modo Orca não chama o maestri"
