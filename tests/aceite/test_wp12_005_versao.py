"""Oráculo de aceite da WP-12 (005-endurecer): versão 0.4.0, CHANGELOG e README."""

import json
import re
import subprocess

from guarda_005 import RAIZ


def ler(p):
    return (RAIZ / p).read_text()


def test_manifests_em_040():
    assert json.loads(ler(".claude-plugin/plugin.json"))["version"] == "0.4.0"
    versoes = [p.get("version") for p in json.loads(ler(".claude-plugin/marketplace.json"))["plugins"]]
    assert versoes and all(v == "0.4.0" for v in versoes), versoes


def test_changelog_040_no_topo_com_a_migracao():
    t = ler("CHANGELOG.md")
    primeira = re.search(r"^## (\S+)", t, re.M)
    assert primeira and primeira.group(1) == "0.4.0", primeira and primeira.group(0)
    secao = t.split("## 0.4.0", 1)[1].split("\n## ", 1)[0]
    for termo in ("guard-install.sh", "sdd-role", "stop-guard.sh", "2.1.295"):
        assert termo in secao, f"## 0.4.0 sem {termo}"


def test_readme_com_rodadas_papel_e_stop_guard():
    t = ler("README.md")
    assert "Builder novo" not in t and ".sdd-role" not in t
    for termo in ("sdd-role", "stop-guard.sh", "ciclo.md"):
        assert termo in t, f"README.md sem {termo}"


def test_test_manifests_passa():
    p = subprocess.run(["bash", "tests/test_manifests.sh"], cwd=str(RAIZ), capture_output=True, text=True,
                       timeout=60)
    assert p.returncode == 0, p.stdout + p.stderr
    assert "0.4.0" in ler("tests/test_manifests.sh")
