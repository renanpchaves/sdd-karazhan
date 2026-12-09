"""Oráculo de aceite da WP-05 (003-orca): prosa da skill, migração e versão 0.2.0.

Manifests em 0.2.0 com entrada no CHANGELOG; SKILL.md com os três modos, o Orca primeiro na
descrição e o `sdd_modo`; recrutamento.md com a seção Modo Orca antes do Maestri; convocacao.md
com o Git Manager subagente nos três tamanhos; scaffold com a chave `orca`; suíte verde.
"""

import json
import re
import subprocess

from orca_falso import RAIZ, SK, Amb, rc

REF = SK / "references"


def _v(s):
    return tuple(int(x) for x in s.split("."))


def test_versao_020_nos_manifests():
    # Emenda de 2026-12-09 (004-revisor-ui): a versão exata passa a ser do oráculo da feature mais
    # nova; aqui fica só que ela não voltou para antes da 0.2.0.
    plugin = json.loads((RAIZ / ".claude-plugin" / "plugin.json").read_text())
    assert _v(plugin["version"]) >= (0, 2, 0)
    mk = json.loads((RAIZ / ".claude-plugin" / "marketplace.json").read_text())
    versoes = [p.get("version") for p in mk["plugins"]]
    assert versoes and all(_v(v) >= (0, 2, 0) for v in versoes), versoes


def test_changelog_tem_a_020():
    t = (RAIZ / "CHANGELOG.md").read_text()
    primeira = re.search(r"^## (\S+)", t, re.M)
    assert primeira and _v(primeira.group(1)) >= (0, 2, 0), primeira and primeira.group(0)
    secao = t.split("## 0.2.0", 1)[1].split("\n## ", 1)[0]
    assert "Orca" in secao and "Maestri" in secao


def test_recrutamento_tem_modo_orca_primeiro_com_worker_start():
    t = (REF / "recrutamento.md").read_text()
    m = re.search(r"^## Modo Orca\s*$", t, re.M)
    assert m, "seção ## Modo Orca ausente"
    secao = t[m.end():].split("\n## ", 1)[0]
    assert "worker-start" in secao
    titulos = re.findall(r"^## (.+)$", t, re.M)
    maestri = [i for i, x in enumerate(titulos) if "Maestri" in x or "maestri" in x]
    orca = titulos.index("Modo Orca")
    assert not maestri or orca < min(maestri), titulos


def test_skill_md_tres_modos_e_orca_primeiro_na_descricao():
    t = (SK / "SKILL.md").read_text()
    desc = re.search(r"^description:(.*)$", t, re.M).group(1)
    assert "Orca" in desc and "Maestri" in desc
    assert desc.index("Orca") < desc.index("Maestri"), desc
    corpo = t.split("---", 2)[2]
    for modo in ("Orca", "Maestri", "subagente"):
        assert modo in corpo, modo
    assert "sdd_modo" in corpo


def test_convocacao_git_manager_subagente_nos_tres_tamanhos():
    t = (REF / "convocacao.md").read_text()
    linhas = [l for l in t.splitlines() if l.startswith("|")]
    cab = [c.strip() for c in linhas[0].strip("|").split("|")]
    assert "Git Manager" in cab, cab
    col = cab.index("Git Manager")
    tamanhos = {}
    for l in linhas:
        cel = [c.strip() for c in l.strip("|").split("|")]
        if cel and cel[0] in ("Pequena", "Média", "Grande"):
            tamanhos[cel[0]] = cel[col]
    assert tamanhos == {"Pequena": "subagente", "Média": "subagente", "Grande": "subagente"}, tamanhos


def test_scaffold_cria_karazhan_json_com_orca(tmp_path):
    amb = Amb(tmp_path)
    amb.criar_repo()
    r = amb.rodar(["bash", str(SK / "scripts" / "scaffold.sh"), "009-y"], SDD_MODO="subagente")
    rc(r, 0)
    kj = json.loads((amb.repo / ".claude" / "specs" / "karazhan.json").read_text())
    assert kj["orca"] == {"tiers": {}}, kj
    assert "presets" in kj, "chaves antigas continuam"


def test_docs_e_suite_passam(tmp_path):
    r = subprocess.run(["bash", "tests/test_docs.sh"], cwd=RAIZ, capture_output=True, text=True, timeout=120)
    assert r.returncode == 0, r.stdout[-1500:] + r.stderr[-1500:]
    r = subprocess.run(["bash", "tests/run.sh"], cwd=RAIZ, capture_output=True, text=True, timeout=1200)
    assert r.returncode == 0, r.stdout[-2000:] + r.stderr[-2000:]
