"""Oráculo de aceite da WP-09 (005-endurecer): Maestri fora do caminho do Orca e textos de git e
Orchestrator (spec D16, itens 9, 11, 14 e 18). Leitura de texto, mais o `test_docs.sh` (sem suíte).
"""

import re
import subprocess

from guarda_005 import RAIZ, SK

REC = SK / "references" / "recrutamento.md"
MAESTRI = SK / "references" / "maestri.md"
GM = SK / "agents" / "git-manager.md"
ORCH = SK / "agents" / "orchestrator.md"
TEST_DOCS = RAIZ / "tests" / "test_docs.sh"


def palavras(p):
    return len(p.read_text().split())


# --- maestri.md e recrutamento.md ---


def test_maestri_md_recebe_a_prosa_do_maestri():
    assert MAESTRI.is_file(), "sem references/maestri.md"
    t = MAESTRI.read_text()
    for termo in ("maestri recruit", "maestri note create", "maestri arrange", "role delete", "Dispensar agente",
                  "Orca"):
        assert termo in t, f"maestri.md sem {termo}"
    assert re.search(r"^\|.*Maestri.*\|.*Orca.*\|", t, re.M | re.I), "maestri.md sem a tabela Maestri↔Orca"


def test_recrutamento_sem_maestri_no_caminho():
    t = REC.read_text()
    assert not re.search(r"^maestri ", t, re.M), "recrutamento.md com linha de comando maestri"
    assert not re.search(r"^#+ .*\(modo Maestri\)", t, re.M), "recrutamento.md com título (modo Maestri)"
    assert "references/maestri.md" in t, "recrutamento.md sem a linha para maestri.md"
    assert palavras(REC) <= 2600, f"recrutamento.md com {palavras(REC)} palavras"


def test_skill_md_cita_maestri_md():
    assert "maestri.md" in (SK / "SKILL.md").read_text()


# --- itens 9 e 11 no recrutamento.md ---


def test_item9_reviewer_novo_por_wp():
    t = REC.read_text()
    assert not re.search(r"Reviewer[^\n]*um por andar", t), "Reviewer ainda um por andar"
    assert re.search(r"Reviewer[^\n]*(novo|um worker)[^\n]*(a cada|por) WP", t), "Reviewer novo por WP ausente"


def test_item11_devolucao_pela_nota_da_rodada_2():
    t = REC.read_text()
    assert "--rodada 2" in t and "--defeitos" in t


# --- item 14: test_docs.sh ---


def test_item14_test_docs_sem_os_tetos_e_greps_que_sairam():
    t = TEST_DOCS.read_text()
    assert "-le 250" not in t and "-le 400" not in t, "tetos de role e SKILL continuam"
    assert re.search(r"convocacao[^\n]*\n?[^\n]*-le 1200|-le 1200[^\n]*convocacao", t), "convocacao ≤ 1200 ausente"
    assert re.search(r"recrutamento[^\n]*-le 2600|-le 2600[^\n]*recrutamento", t), "recrutamento ≤ 2600 ausente"
    assert "Builder novo" not in t
    assert "maestri arrange" not in t and "^maestri recruit" not in t
    assert "info/exclude" not in t and ".worktrees/rev" not in t


def test_item14_test_docs_passa():
    p = subprocess.run(["bash", "tests/test_docs.sh"], cwd=str(RAIZ), capture_output=True, text=True, timeout=60)
    assert p.returncode == 0, p.stdout + p.stderr


# --- git-manager.md ---


def test_git_manager_caminhos_completos():
    t = GM.read_text()
    assert "<SK>/scripts/worktree.sh ui" in t
    assert t.count("<SK>/references/ciclo.md") >= 2
    assert not re.search(r"(?<!<SK>/)references/ciclo\.md", t), "citação de ciclo.md sem <SK>/"


def test_git_manager_sha_e_merge_do_sha_aprovado():
    t = GM.read_text()
    assert "rev-parse HEAD" in t, "git-manager.md não devolve o SHA"
    assert re.search(r"merge[^\n]*<SHA", t), "merge não é do SHA aprovado"
    assert "git worktree add" not in t
    assert ".sdd-role" not in t and "editar o papel" in t


# --- orchestrator.md ---


def test_orchestrator_aponta_para_as_rodadas():
    t = ORCH.read_text()
    assert "Builder novo" not in t and "Dois erros" not in t
    assert re.search(r"<SK>/references/ciclo\.md[^\n]*§6", t), "sem apontador para ciclo.md §6"


def test_orchestrator_dispensa_com_excecao_do_pouso():
    t = ORCH.read_text()
    assert re.search(r"[Dd]ispens[^\n]*pouso da WP", t), "exceção do pouso da WP ausente"
