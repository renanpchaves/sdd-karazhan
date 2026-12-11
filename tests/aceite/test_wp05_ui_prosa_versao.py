"""Oráculo de aceite da WP-05 (004-revisor-ui): prosa da skill, limpeza de worktree e versão.

- SKILL.md, convocacao.md, recrutamento.md, orca.md e ciclo.md com o UIUX Reviewer.
- Regra do usuário de 2026-12-09: depois do pouso de uma WP, o Git Manager remove o worktree e a branch
  dela, sem pedir novo ok (`orca worktree rm`, `git merge-base --is-ancestor`, `git branch -D`).
- `agents/git-manager.md` com o worktree `ui`, o caminho completo `<SK>/scripts/worktree.sh` e os três
  modos (o oráculo da 003 exige Orca, Maestri e subagente em todo role).
- Versão maior que 0.2.0 nos manifests e no topo do CHANGELOG; README cita o UIUX Reviewer.
"""

import json
import re
import subprocess

from orca_falso import RAIZ, SK

REF = SK / "references"
GM = SK / "agents" / "git-manager.md"


def ler(arq):
    assert arq.is_file(), f"falta {arq}"
    return arq.read_text()


def versao(v):
    return tuple(int(x) for x in v.split("."))


# --- docs e limites ---


def test_test_docs_passa_e_confere_o_role_novo():
    t = ler(RAIZ / "tests" / "test_docs.sh")
    assert "uiux-reviewer" in t, "test_docs.sh não confere o role novo"
    r = subprocess.run(["bash", "tests/test_docs.sh"], cwd=RAIZ, capture_output=True, text=True, timeout=120)
    assert r.returncode == 0, r.stdout[-1500:] + r.stderr[-1500:]


def test_skill_md_tem_o_papel_com_prefixo_ui():
    t = ler(SK / "SKILL.md")
    linhas = [l for l in t.splitlines() if l.startswith("|") and "UIUX Reviewer" in l]
    assert linhas, "SKILL.md sem a linha do UIUX Reviewer na tabela de papéis"
    assert "`ui`" in linhas[0], linhas[0]


def test_convocacao_aponta_para_revisao_ui():
    t = ler(REF / "convocacao.md")
    assert "revisao-ui.md" in t
    assert "só ponto de integração" not in t


def test_recrutamento_orca_com_o_uiux_reviewer():
    t = ler(REF / "recrutamento.md")
    assert re.search(r"recrutar\.sh\"? uiux-reviewer", t), "recrutamento.md sem o exemplo recrutar.sh uiux-reviewer"
    assert "ponto de integração da spec 004" not in t
    assert "UIUX Reviewer" in t


def test_orca_md_cita_o_uiux_reviewer():
    assert "UIUX Reviewer" in ler(REF / "orca.md")


# --- ciclo.md ---


def test_ciclo_cita_o_gatilho_e_o_worktree_ui():
    t = ler(REF / "ciclo.md")
    assert "toca-ui.sh" in t
    assert "worktree.sh ui" in t


def test_ciclo_ordem_reviewer_depois_uiux_reviewer():
    linhas = [l for l in ler(REF / "ciclo.md").splitlines()
              if re.search(r"(?<!UIUX )Reviewer.*UIUX Reviewer", l)]
    assert linhas, "ciclo.md sem uma linha com o Reviewer de código antes do UIUX Reviewer"


def test_ciclo_pouso_de_ui_so_com_ui_sim():
    linhas = [l for l in ler(REF / "ciclo.md").splitlines()
              if "pouso" in l.lower() and "ui: sim" in l and "UIUX Reviewer" in l]
    assert linhas, "ciclo.md sem o pouso de UI só com ui: sim"


# --- limpeza depois do pouso da WP (decisão de 2026-12-09) ---


def test_ciclo_limpa_worktree_e_branch_da_wp_sem_pedir_ok():
    t = ler(REF / "ciclo.md")
    linhas = [l for l in t.splitlines() if "merge-base --is-ancestor" in l]
    assert linhas, "ciclo.md sem a conferência git merge-base --is-ancestor"
    l = " ".join(linhas)
    assert "orca worktree rm" in l and "branch -D" in l, l


def test_git_manager_limpa_worktree_e_branch_da_wp():
    t = ler(GM)
    assert "merge-base --is-ancestor" in t
    assert "branch -D" in t
    assert "orca worktree rm" in t
    sem_aut = [l for l in t.splitlines() if "Sem autorização" in l]
    assert sem_aut, "git-manager.md perdeu a linha Sem autorização"
    for l in sem_aut:
        assert "branch -D" not in l and "worktree remove" not in l, l


# --- git-manager.md ---


def test_git_manager_worktree_ui_e_caminho_completo():
    t = ler(GM)
    assert "<SK>/scripts/worktree.sh rev" in t
    assert "worktree.sh ui" in t
    assert "worktree.sh wp" in t


def test_git_manager_cita_os_tres_modos():
    # E5 da 005-endurecer: saiu o teto de 250 palavras.
    t = ler(GM)
    for modo in ("Orca", "Maestri", "subagente"):
        assert modo in t, f"git-manager.md não cita {modo}"
    assert "references/orca.md" in t


# --- versão, CHANGELOG e README ---


def test_versao_nova_nos_manifests():
    plugin = json.loads(ler(RAIZ / ".claude-plugin" / "plugin.json"))
    v = plugin["version"]
    assert versao(v) > (0, 2, 0), v
    mk = json.loads(ler(RAIZ / ".claude-plugin" / "marketplace.json"))
    versoes = [p.get("version") for p in mk["plugins"]]
    assert versoes and all(x == v for x in versoes), versoes


def test_changelog_tem_a_versao_nova_no_topo_com_o_papel():
    v = json.loads(ler(RAIZ / ".claude-plugin" / "plugin.json"))["version"]
    t = ler(RAIZ / "CHANGELOG.md")
    # E7 da 005-endurecer: a 0.4.0 veio por cima; a seção da 0.3.0 continua com o papel.
    assert versao(v) >= (0, 3, 0), v
    assert re.search(r"^## 0\.3\.0\b", t, re.M), "CHANGELOG sem ## 0.3.0"
    secao = t.split("## 0.3.0", 1)[1].split("\n## ", 1)[0]
    assert "UIUX Reviewer" in secao


def test_readme_cita_o_uiux_reviewer():
    assert "UIUX Reviewer" in ler(RAIZ / "README.md")


def test_suite_isolada():
    # E3 da 005-endurecer: a suíte inteira roda na etapa testes do wp-check.sh (tests/run.sh), não
    # dentro do oráculo. Aqui fica o que ela garantia além do exit 0, conferido no texto.
    from pathlib import Path

    raiz = Path(__file__).resolve().parents[2]
    lib = (raiz / "tests" / "lib.sh").read_text()
    assert 'SDD_SK_LINK="$TMP/' in lib, "tests/lib.sh sem o link da skill sob $TMP"
    assert 'PATH="$TMP/orca-falso:$TMP/maestri-falso:$PATH"' in lib, "tests/lib.sh sem orca e maestri falsos no PATH"
    for t in ("run.sh",):
        assert (raiz / "tests" / t).is_file(), t
