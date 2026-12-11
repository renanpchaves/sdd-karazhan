"""Oráculo de aceite da WP-04 (004-revisor-ui): role do UIUX Reviewer e referências (spec D1, D2, D3).

- `agents/uiux-reviewer.md`: o texto de `proposta-agent.md`, ≤ 250 palavras, com a regra neutra de modo
  da 003 (cita Orca, Maestri e subagente) e a linha para `references/orca.md`.
- `references/principios-ui.md`: o `principios-ui.md` da spec, sem o parágrafo de rascunho do topo.
- `references/revisao-ui.md`: gatilho, lugar no ciclo, worktree, recrutamento por modo e rodadas.
Só leitura de arquivos.
"""

import re

import pytest

from orca_falso import SK

ROLE = SK / "agents" / "uiux-reviewer.md"
PRINCIPIOS = SK / "references" / "principios-ui.md"
REVISAO = SK / "references" / "revisao-ui.md"


def ler(arq):
    assert arq.is_file(), f"falta {arq.relative_to(SK)}"
    return arq.read_text()


def sem_acento(t):
    tabela = str.maketrans("áàâãéêíóôõúüçÁÀÂÃÉÊÍÓÔÕÚÜÇ", "aaaaeeiooouucAAAAEEIOOOUUC")
    return t.translate(tabela).lower()


# --- role ---


# E5 da 005-endurecer: sem teto de palavras no role (o test_docs.sh também deixou de exigir).


def test_role_tem_retorno_com_observacoes():
    t = ler(ROLE)
    assert re.search(r"^## Retorno\s*$", t, re.M), "role sem ## Retorno"
    retorno = t.split("## Retorno", 1)[1]
    for campo in ("status:", "evidência:", "defeitos:", "bloqueio:", "próximo:", "observações:"):
        assert campo in retorno, campo


def test_role_reprova_so_pelos_casos_b1_a_b5_dos_principios():
    t = ler(ROLE)
    assert "B1" in t and "B5" in t
    assert "<SK>/references/principios-ui.md" in t


def test_role_roda_em_claude_e_so_de_leitura():
    t = ler(ROLE)
    assert "Claude" in t
    assert "worktree `ui`" in t
    assert "## Não pode" in t and "Editar" in t


@pytest.mark.parametrize("modo", ["Orca", "Maestri", "subagente"])
def test_role_regra_neutra_de_modo(modo):
    assert modo in ler(ROLE), f"role não cita {modo}"


def test_role_aponta_para_orca_md():
    assert "<SK>/references/orca.md" in ler(ROLE)


def test_role_sem_placeholder_de_agente():
    assert not re.search(r"<(WP|PATHS|NOTA|ORCH|GIT)>", ler(ROLE))


# --- principios-ui.md ---


def test_principios_sem_o_paragrafo_de_rascunho():
    t = ler(PRINCIPIOS)
    assert t.startswith("# Princípios do UIUX Reviewer"), t[:80]
    assert "Fechado com as respostas do usuário" not in t
    assert "WP-04 da spec" not in t


def test_principios_tem_os_cinco_casos_de_bloqueio():
    t = ler(PRINCIPIOS)
    for b in ("B1", "B2", "B3", "B4", "B5"):
        assert b in t, b
    assert "### 4.1 Bloqueia" in t and "### 4.2 Sugere" in t


def test_principios_tem_o_bloco_o_de_email_e_relatorio():
    t = ler(PRINCIPIOS)
    assert re.search(r"^### O\. E-mail e relatório HTML", t, re.M)
    for i in range(1, 12):
        assert f"| O{i} |" in t, f"O{i}"


def test_principios_tem_o_modelo_da_secao_ui_e_o_parecer():
    t = ler(PRINCIPIOS)
    assert re.search(r"^## 7\. O contrato de UI na spec", t, re.M)
    sec7 = t.split("## 7. O contrato de UI na spec", 1)[1].split("\n## 8.", 1)[0]
    assert "## UI" in sec7 and "Viewports" in sec7 and "Anti-template" in sec7
    assert re.search(r"^## 9\. Parecer", t, re.M)
    assert "issue (blocking)" in t and "suggestion (non-blocking)" in t


# --- revisao-ui.md ---


def test_revisao_tem_o_gatilho():
    t = ler(REVISAO)
    assert "toca-ui.sh" in t
    assert "ui: sim" in t and "ui: não" in t
    assert "decisoes.md" in t, "dispensa só pelo usuário, em decisoes.md"


def test_revisao_tem_os_tres_momentos():
    t = sem_acento(ler(REVISAO))
    assert "conselho" in t, "parecer da spec é só conselho"
    assert "spec-ui: lacunas" in t
    assert "pouso" in t
    assert "reviewer de codigo" in t, "a revisão de UI vem depois do Reviewer de código"


def test_revisao_tem_o_worktree_e_o_recrutamento_por_modo():
    t = ler(REVISAO)
    assert "worktree.sh ui" in t
    assert "recrutar.sh uiux-reviewer" in t
    assert "Maestri" in t and "subagente" in t
    assert ".worktrees/ui" in t


def test_revisao_tem_a_regra_das_rodadas():
    t = sem_acento(ler(REVISAO))
    assert "so o que reprovou" in t
    assert "duas rodadas" in t
    assert "bloqueios.md" in t


def test_revisao_pouso_so_com_ui_sim():
    linhas = [l for l in ler(REVISAO).splitlines() if "pouso" in l.lower() and "ui: sim" in l]
    assert linhas, "revisao-ui.md precisa dizer que o pouso de UI só acontece com ui: sim"
