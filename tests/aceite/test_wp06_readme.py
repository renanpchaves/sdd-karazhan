"""Oráculo de aceite da WP-06 (003-orca): README com o Orca primeiro (D2, D5)."""

import re

from orca_falso import RAIZ, REGRA

README = RAIZ / "README.md"


def texto():
    return README.read_text()


def test_primeira_mencao_de_modo_e_o_orca():
    t = texto()
    assert "Orca" in t and "Maestri" in t
    assert t.index("Orca") < t.index("Maestri"), "o Maestri aparece antes do Orca"


def test_maestri_legado_e_suportado():
    linhas = [l.lower() for l in texto().splitlines() if "maestri" in l.lower()]
    assert any("legado" in l and "suportado" in l for l in linhas), "nenhuma linha diz Maestri legado e suportado"


def test_subagente_como_reserva():
    linhas = [l.lower() for l in texto().splitlines() if "subagente" in l.lower()]
    assert any("reserva" in l for l in linhas)


def test_requisitos_citam_orca_maestri_e_codex():
    t = texto()
    m = re.search(r"^##+ Requisitos.*$", t, re.M)
    assert m, "seção de requisitos ausente"
    secao = t[m.end():].split("\n## ", 1)[0]
    for cmd in ("`orca`", "`maestri`", "`codex`"):
        assert cmd in secao, cmd


def test_requisitos_codex_approve_for_me_nunca_full_access():
    t = texto()
    assert "Approve for me" in t and "full-access" in t


def test_requisitos_regra_de_execpolicy():
    t = texto()
    assert REGRA in t
    assert "~/.codex/rules/default.rules" in t


def test_cita_references_orca_md():
    assert "references/orca.md" in texto()
