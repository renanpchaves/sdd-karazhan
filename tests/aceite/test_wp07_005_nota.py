"""Oráculo de aceite da WP-07 (005-endurecer): nota com SHA, rodada e defeitos (spec D13, itens 11 e 12).

Feature de fixture em diretório temporário; o link estável da skill (`SDD_SK_LINK`) aponta para a
skill deste repo. Só stdlib.
"""

import os
import subprocess

import pytest

from guarda_005 import SK

NOTA = SK / "scripts" / "nota.sh"
SHA = "a" * 40
DESDE = "b" * 40
CORRIJA = "Corrija só: os defeitos da rodada 1, abaixo. Não há rodada 3: reprovou de novo, a WP vai ao usuário."
CONFIRA = ("Confira só: os defeitos da rodada 1, abaixo, e a evidência automática. "
           "Nada novo reprova, salvo regressão no wp-check.sh.")

TASKS = """# Tasks

### WP-01 — a
- Lane: planejado
- Possui: pkg/a.py

### WP-02 — b
- Lane: planejado
- Possui: pkg/b.py
"""

SPEC = """# Spec

## WP-01 — a
- Objetivo: a.

## WP-02 — b
- Objetivo: b.

## UI
- tela.

## Perguntas em aberto
1. Algo?
"""


@pytest.fixture
def feat(tmp_path):
    specs = tmp_path / "repo" / ".claude" / "specs"
    d = specs / "current" / "001-x"
    d.mkdir(parents=True)
    (d / "tasks.md").write_text(TASKS)
    (d / "spec.md").write_text(SPEC)
    link = tmp_path / "sk-link"
    link.symlink_to(SK)
    defeitos = tmp_path / "defeitos.md"
    defeitos.write_text("- D1: falta o teste do caso vazio.\n- D2: mensagem errada.\n\n")
    env = dict(os.environ, SDD_SK_LINK=str(link))
    return {"T": d / "tasks.md", "S": d / "spec.md", "B": specs / "bloqueios.md", "D": specs / "decisoes.md",
            "L": link, "env": env, "defeitos": defeitos}


def nota(f, papel, wp="WP-01", *extra):
    return subprocess.run(["bash", str(NOTA), papel, wp, "--tasks", str(f["T"]), "--orch", "O", "--git", "G",
                           *extra], capture_output=True, text=True, env=f["env"], timeout=30)


def ok(p):
    assert p.returncode == 0, p.stderr
    return p.stdout.splitlines()


def erro(p):
    assert p.returncode == 2, p
    assert p.stdout == "", p.stdout
    assert "desconhecida" not in p.stderr, f"opção nova não reconhecida: {p.stderr!r}"
    return p.stderr


# --- item 12 ---


def test_item12_ultima_wp_nao_leva_a_secao_seguinte(feat):
    out = "\n".join(ok(nota(feat, "builder", "WP-02")))
    assert "- Objetivo: b." in out
    assert "Perguntas em aberto" not in out and "Algo?" not in out and "- tela." not in out, out


def test_sem_opcao_nova_a_saida_e_a_de_hoje(feat):
    f = feat
    esperado = [
        "Orchestrator: O · Git Manager: G",
        "### WP-01 — a",
        "- Lane: planejado",
        "- Possui: pkg/a.py",
        f'Spec: {f["S"]}, seção "## WP-01 — a"',
        "## WP-01 — a",
        "- Objetivo: a.",
        f'Bloqueios: {f["B"]}',
        f'Decisões: {f["D"]}',
        f'wp-check: {f["L"]}/scripts/wp-check.sh WP-01 --tasks {f["T"]}',
        "Base: feat/001-x",
    ]
    assert ok(nota(f, "builder")) == esperado


# --- --sha ---


@pytest.mark.parametrize("papel,linha", [("builder", f"Commit em revisão: {SHA}"), ("reviewer", f"Revisar: {SHA}"),
                                         ("ui", f"Revisar: {SHA}")])
def test_sha_antes_de_base(feat, papel, linha):
    out = ok(nota(feat, papel, "WP-01", "--sha", SHA))
    assert out[-1] == "Base: feat/001-x"
    assert out[-2] == linha, out


# --- rodada 2 ---


def test_rodada2_builder(feat):
    out = ok(nota(feat, "builder", "WP-01", "--rodada", "2", "--defeitos", str(feat["defeitos"])))
    assert out[-5:] == ["Rodada: 2 de 2", CORRIJA, "- D1: falta o teste do caso vazio.", "- D2: mensagem errada.",
                        "Base: feat/001-x"], out


@pytest.mark.parametrize("papel", ["reviewer", "ui"])
def test_rodada2_revisor(feat, papel):
    out = ok(nota(feat, papel, "WP-01", "--sha", SHA, "--rodada", "2", "--defeitos", str(feat["defeitos"]),
                  "--desde", DESDE))
    assert out[-7:] == [f"Revisar: {SHA}", f"Diff da correção: git diff {DESDE}..{SHA}", "Rodada: 2 de 2", CONFIRA,
                        "- D1: falta o teste do caso vazio.", "- D2: mensagem errada.", "Base: feat/001-x"], out
    # Emenda do coordenador: o --desde não muda a linha wp-check:, igual à da rodada 1.
    r1 = ok(nota(feat, papel, "WP-01", "--sha", SHA))
    wpc = [l for l in out if l.startswith("wp-check: ")]
    assert wpc == [l for l in r1 if l.startswith("wp-check: ")] and wpc[0].endswith(" --regressao"), wpc


def test_rodada2_revisor_sem_sha_usa_head(feat):
    out = ok(nota(feat, "reviewer", "WP-01", "--rodada", "2", "--defeitos", str(feat["defeitos"]), "--desde", DESDE))
    assert out[-6:-4] == [f"Diff da correção: git diff {DESDE}..HEAD", "Rodada: 2 de 2"], out


def test_rodada1_explicita_nao_muda_nada(feat):
    assert ok(nota(feat, "builder", "WP-01", "--rodada", "1")) == ok(nota(feat, "builder"))


# --- erros ---


def test_rodada3_vai_ao_usuario(feat):
    assert "usuário" in erro(nota(feat, "builder", "WP-01", "--rodada", "3", "--defeitos", str(feat["defeitos"])))


def test_rodada2_sem_defeitos_ou_com_defeitos_inexistente(feat):
    erro(nota(feat, "builder", "WP-01", "--rodada", "2"))
    erro(nota(feat, "builder", "WP-01", "--rodada", "2", "--defeitos", str(feat["defeitos"]) + ".nao"))


def test_rodada2_do_reviewer_sem_desde(feat):
    erro(nota(feat, "reviewer", "WP-01", "--rodada", "2", "--defeitos", str(feat["defeitos"])))


def test_pouso_com_opcao_nova(feat):
    erro(nota(feat, "pouso", "WP-01", "--sha", SHA))


def test_help_lista_as_opcoes_novas():
    p = subprocess.run(["bash", str(NOTA), "--help"], capture_output=True, text=True)
    for o in ("--sha", "--rodada", "--defeitos", "--desde"):
        assert o in p.stdout, p.stdout
