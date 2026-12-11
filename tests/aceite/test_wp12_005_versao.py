"""Oráculo de aceite da WP-12 (005-endurecer): versão 0.4.0, CHANGELOG e README."""

import json
import re
import subprocess

from guarda_005 import RAIZ


def ler(p):
    return (RAIZ / p).read_text()


def versao(v):
    return tuple(int(x) for x in v.split("."))


# E2 da 006-gatilho-ui: a 0.4.1 veio por cima; versão >= 0.4.0, igual nos dois manifests.
def test_manifests_em_040():
    v = json.loads(ler(".claude-plugin/plugin.json"))["version"]
    assert versao(v) >= (0, 4, 0), v
    versoes = [p.get("version") for p in json.loads(ler(".claude-plugin/marketplace.json"))["plugins"]]
    assert versoes and all(x == v for x in versoes), versoes


def test_changelog_040_no_topo_com_a_migracao():
    t = ler("CHANGELOG.md")
    # E2 da 006-gatilho-ui: a seção da 0.4.0 continua, não mais no topo.
    assert re.search(r"^## 0\.4\.0\b", t, re.M), "CHANGELOG sem ## 0.4.0"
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
    # E2 da 006-gatilho-ui: o test_manifests.sh fixa a versão dos manifests, qualquer que seja.
    assert json.loads(ler(".claude-plugin/plugin.json"))["version"] in ler("tests/test_manifests.sh")
