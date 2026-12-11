"""Oráculo de aceite da WP-11 (005-endurecer): roles e referências de revisão (itens 9, 10 e 13; D1).
Leitura de texto. Os oráculos da 003 e da 004 sobre esses arquivos continuam no `wp-check.sh`.
"""

import re

from guarda_005 import SK

AG = SK / "agents"
REF = SK / "references"


def ler(p):
    return p.read_text()


def test_item10_reviewer_le_o_oraculo_da_wp():
    t = ler(AG / "reviewer.md")
    assert "tests/aceite/test_wp<NN>_" in t, "reviewer.md não cita o oráculo da WP"
    assert "- Aceite:" in t, "reviewer.md não confere contra o - Aceite:"
    proibe = next((l for l in t.splitlines() if "fora do diff" in l), "")
    assert "oráculo" in proibe or "tests/aceite" in proibe, f"proibição sem a exceção do oráculo: {proibe!r}"


def test_item10_architect_com_teto_de_60_s():
    t = ler(AG / "architect.md")
    assert re.search(r"60 ?s", t), "architect.md sem o teto de 60 s"
    assert "tasks.md" in t and re.search(r"tempo", t), "architect.md sem o tempo medido no tasks.md"
    assert re.search(r"suíte", t), "architect.md sem a proibição de rodar a suíte num teste"


def test_item13_textos_de_rodada_apontam_para_o_ciclo():
    for p in (AG / "uiux-reviewer.md", REF / "revisao-ui.md", REF / "principios-ui.md"):
        t = ler(p)
        assert re.search(r"ciclo\.md[^\n]*§ ?6", t), f"{p.name} sem apontador para ciclo.md §6"
        assert "duas rodadas sem resolver" not in t.lower(), f"{p.name} repete a regra"
        assert "rodadas por WP: 2" not in t, f"{p.name} repete a regra"


def test_item9_orca_um_worker_de_reviewer_por_wp():
    t = ler(REF / "orca.md")
    assert re.search(r"Reviewer[^\n]*(um worker|worker novo)[^\n]*(por|a cada) WP", t), "orca.md sem Reviewer por WP"


def test_d1_builder_sem_sdd_role():
    assert ".sdd-role" not in ler(AG / "builder.md")
