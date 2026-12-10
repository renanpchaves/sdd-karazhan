"""Oráculo de aceite da WP-04 (002-licoes-em-script): documentação, migração e versão 0.1.4.

Lê os arquivos do repo; a suíte roda com HOME temporário e `maestri` falso no PATH.
Só stdlib e pytest.
"""

import json
import os
import re
import subprocess
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
SK = RAIZ / "skills" / "sdd-karazhan"
REC = SK / "references" / "recrutamento.md"
MAESTRI = SK / "references" / "maestri.md"


def rec_texto():
    """recrutamento.md e maestri.md juntos (E6 da 005-endurecer: a prosa do Maestri mudou de arquivo)."""
    return REC.read_text() + ("\n" + MAESTRI.read_text() if MAESTRI.is_file() else "")
LINK = ".claude/sdd-karazhan/sk"


def secao_0_1_4(texto):
    m = re.search(r"^## 0\.1\.4\b.*?(?=^## 0\.1\.3\b|\Z)", texto, re.S | re.M)
    assert m, "CHANGELOG sem ## 0.1.4 antes de ## 0.1.3"
    return m.group(0)


def test_versao_014_nos_manifests_e_no_teste():
    # 003-orca: a versão dos manifests passou a ser contrato de tests/aceite/test_wp05_prosa_versao.py
    # (0.2.0). Aqui fica só que a 0.1.4 não voltou atrás.
    plugin = json.loads((RAIZ / ".claude-plugin" / "plugin.json").read_text())
    market = json.loads((RAIZ / ".claude-plugin" / "marketplace.json").read_text())
    for v in (plugin["version"], market["plugins"][0]["version"]):
        assert tuple(int(x) for x in v.split(".")) >= (0, 1, 4), v
    tm = (RAIZ / "tests" / "test_manifests.sh").read_text()
    assert "0.1.3" not in tm


def test_changelog_014_com_migracao_role_write_e_link():
    s = secao_0_1_4((RAIZ / "CHANGELOG.md").read_text())
    assert "Migração" in s
    assert "role write" in s
    assert LINK in s
    for script in ("recrutar.sh", "espera.sh", "nota.sh"):
        assert script in s, script


def test_recrutamento_define_sk_pelo_link_sem_cache():
    linhas = [l.strip() for l in rec_texto().splitlines() if l.strip().startswith("SK=")]
    assert linhas, "recrutamento.md sem linha SK="
    assert all(LINK in l for l in linhas), linhas
    assert not any("plugins/cache" in l or "<raiz da skill>" in l for l in linhas), linhas


def test_recrutamento_cita_scripts_variavel_hooks_e_tela_desconhecida():
    t = rec_texto()
    for trecho in ("scripts/recrutar.sh", "scripts/espera.sh", "scripts/nota.sh", "SDD_SK_LINK", "hooks", "tela desconhecida"):
        assert trecho in t, trecho


def test_ciclo_cita_o_link():
    t = (SK / "references" / "ciclo.md").read_text()
    assert LINK in t or "SDD_SK_LINK" in t
    assert "inventario.sh" in t


def test_readme_cita_os_tres_scripts():
    t = (RAIZ / "README.md").read_text()
    for script in ("recrutar.sh", "espera.sh", "nota.sh"):
        assert script in t, script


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
