"""Oráculo de aceite da WP-10 (005-endurecer): `ciclo.md` com a regra de rodadas, o SHA, o oráculo
aprovado junto da spec e o Reviewer novo por WP (spec D11, itens 7, 9, 10, 11 e 13; D1 e D16).
Leitura de texto. Os oráculos da 004 sobre o `ciclo.md` são reimportados e continuam valendo.
"""

import re

from guarda_005 import SK
from test_wp05_ui_prosa_versao import (  # noqa: F401  (coletados aqui também)
    test_ciclo_cita_o_gatilho_e_o_worktree_ui,
    test_ciclo_ordem_reviewer_depois_uiux_reviewer,
    test_ciclo_pouso_de_ui_so_com_ui_sim,
)

CICLO = SK / "references" / "ciclo.md"


def secao(n):
    t = CICLO.read_text()
    m = re.search(rf"^## {n}\..*?(?=^## |\Z)", t, re.M | re.S)
    assert m, f"ciclo.md sem a seção {n}"
    return m.group(0)


def test_rodadas_de_revisao_no_par6():
    s6 = secao(6)
    m = re.search(r"^### Rodadas de revisão.*?(?=^#{2,3} |\Z)", s6, re.M | re.S)
    assert m, "§6 sem ### Rodadas de revisão"
    r = m.group(0)
    assert re.search(r"^\| *1 *\|", r, re.M) and re.search(r"^\| *2 *\|", r, re.M), "tabela sem as linhas 1 e 2"
    for termo in ("--rodada 2", "--regressao", "bloqueios.md"):
        assert termo in r, f"Rodadas de revisão sem {termo}"
    # Emenda do coordenador de 2026-12-10: a rodada 2 roda o wp-check.sh inteiro, sem --desde.
    for l in r.splitlines():
        assert not re.search(r"wp-check\.sh[^|]*--desde", l), l


def test_sem_builder_novo():
    t = CICLO.read_text()
    assert "Builder novo" not in t and "Dois erros" not in t and "dois erros" not in t


def test_item7_sha_na_nota_e_merge_do_sha_aprovado():
    s6, s7 = secao(6), secao(7)
    assert "rev-parse HEAD" in s6 and "--sha" in s6, "§6 sem o SHA em revisão na nota"
    assert re.search(r"merge --no-edit <SHA", s7), "§7 sem merge do SHA aprovado"
    for l in s7.splitlines():
        assert not re.search(r"merge[^\n]*(branch da WP|<branch-da-WP>)[^\n]*em `?feat/NNN-slug", l), l


def test_item9_reviewer_novo_por_wp_e_rev_unico():
    t = CICLO.read_text()
    assert "Reviewer novo" in t, "ciclo.md sem Reviewer novo por WP"
    assert re.search(r"(único|um só) worktree do Reviewer|`\.worktrees/rev`[^\n]*únic", t), "worktree rev deixou de ser único"


def test_item10_checkpoint_aprova_spec_e_oraculo():
    assert re.search(r"Checkpoint[^\n]*spec e (o )?oráculo", secao(3)), "§3 sem spec e oráculo aprovados juntos"


def test_d1_papel_no_diretorio_git():
    t = CICLO.read_text()
    assert ".sdd-role" not in t and "sdd-role" in t


def test_d16_maestri_fora_do_ciclo():
    t = CICLO.read_text()
    assert "maestri arrange" not in t and "references/maestri.md" in t


def test_limpeza_confere_merge_base():
    assert "merge-base --is-ancestor" in secao(7)
