"""Oráculo de aceite da WP-01 (006-gatilho-ui): palavra na spec vira indício, não decide.

  toca-ui.sh [--spec <spec.md>] [--tasks <tasks.md>] [--base <branch>]
Linha 1: `ui: sim|não`, só pelos sinais de fato (grupos 1 a 6) e pela seção `## UI`. Linha 2:
`motivos: ...` (sem `palavra ... na spec`). Linha 3, sempre: `indícios: <p1> · <p2>` (palavras da
lista achadas na spec, na ordem da lista, com a grafia de exibição) ou `indícios: nenhum`.
Repos de fixture em tmp; ambiente isolado de orca_falso.py. Nenhum teste roda um tests/*.sh inteiro.
"""

import json
import re
import subprocess

import pytest

from orca_falso import RAIZ, SK, Amb, rc

TOCA = SK / "scripts" / "toca-ui.sh"

SPEC = """# Spec — 009-sync

## Objetivo

{objetivo}

## Dentro

{dentro}

## Fora

- docs/
"""

# Ordem da lista do toca-ui.sh: campo, relatório, e-mail, fonte (texto em outra ordem, sem acento).
PALAVRAS = "Cada FONTE vira um campo do relatorio, enviado por e-mail."
INDICIOS_PALAVRAS = "indícios: campo · relatório · e-mail · fonte"


@pytest.fixture
def amb(tmp_path):
    a = Amb(tmp_path)
    r = a.criar_repo()
    (r / "pkg").mkdir()
    (r / "pkg" / "sync.py").write_text("import json\n\n\ndef sincronizar(dados):\n    return json.dumps(dados)\n")
    subprocess.run(["git", "-C", str(r), "add", "-A"], check=True, capture_output=True)
    subprocess.run(["git", "-C", str(r), "commit", "-q", "-m", "sync"], check=True, capture_output=True)
    return a


def spec(amb, objetivo="Sincronizar registros do banco com a API do fornecedor.", dentro=("pkg/sync.py",), extra=""):
    f = amb.tmp / "spec.md"
    f.write_text(SPEC.format(objetivo=objetivo, dentro="\n".join(f"- {d}" for d in dentro)) + extra)
    return f


def toca(amb, *args):
    r = amb.rodar(["bash", str(TOCA), *args], SDD_MODO="subagente", timeout=50)
    rc(r, 0)
    return r.stdout.splitlines()


def test_spec_so_com_palavras_da_nao_com_indicios(amb):
    assert toca(amb, "--spec", str(spec(amb, objetivo=PALAVRAS))) == [
        "ui: não", "motivos: nenhum", INDICIOS_PALAVRAS]


def test_caso_real_relatorio_em_markdown_da_nao(amb):
    s = spec(amb, objetivo="Gerar o relatório mensal em markdown, com uma tabela por fonte.",
             dentro=("pkg/sync.py", "docs/relatorio-mensal.md"))
    assert toca(amb, "--spec", str(s)) == ["ui: não", "motivos: nenhum", "indícios: relatório · fonte"]


def test_secao_ui_da_sim_com_indicios_a_parte(amb):
    s = spec(amb, objetivo="Mudar a tela de busca.", extra="\n## UI\n\n- Superfície e modo: nenhuma · Read\n")
    assert toca(amb, "--spec", str(s)) == ["ui: sim", "motivos: seção ## UI na spec", "indícios: tela · UI"]


def test_tsx_no_dentro_da_sim_com_indicios_a_parte(amb):
    s = spec(amb, objetivo="Novo botão de filtro.", dentro=("web/filtro.tsx",))
    assert toca(amb, "--spec", str(s)) == ["ui: sim", "motivos: ext .tsx", "indícios: botão"]


def test_spec_sem_palavra_da_indicios_nenhum(amb):
    assert toca(amb, "--spec", str(spec(amb))) == ["ui: não", "motivos: nenhum", "indícios: nenhum"]


def test_sem_spec_a_terceira_linha_e_indicios_nenhum(amb):
    t = amb.tmp / "tasks.md"
    t.write_text("### WP-01 — a\n- Lane: planejado\n- Possui: pkg/sync.py, web/filtro.tsx\n")
    assert toca(amb, "--tasks", str(t)) == ["ui: sim", "motivos: ext .tsx", "indícios: nenhum"]
    assert toca(amb) == ["ui: não", "motivos: nenhum", "indícios: nenhum"]


def test_textos_dizem_que_palavra_e_indicio():
    rev = (SK / "references" / "revisao-ui.md").read_text()
    assert "indícios:" in rev, "revisao-ui.md sem a linha indícios:"
    assert not re.search(r"Basta um sinal.*palavra", rev), "revisao-ui.md ainda diz que uma palavra basta"
    assert 'palavra "' not in rev, "revisao-ui.md ainda mostra palavra nos motivos"
    assert "indícios" in (RAIZ / "README.md").read_text(), "README.md sem indícios"


def test_versao_041():
    assert json.loads((RAIZ / ".claude-plugin" / "plugin.json").read_text())["version"] == "0.4.1"
    mk = json.loads((RAIZ / ".claude-plugin" / "marketplace.json").read_text())
    versoes = [p.get("version") for p in mk["plugins"]]
    assert versoes and all(v == "0.4.1" for v in versoes), versoes
    t = (RAIZ / "CHANGELOG.md").read_text()
    primeira = re.search(r"^## (\S+)", t, re.M)
    assert primeira and primeira.group(1) == "0.4.1", primeira and primeira.group(0)
    secao = t.split("## 0.4.1", 1)[1].split("\n## ", 1)[0]
    for termo in ("toca-ui.sh", "indícios"):
        assert termo in secao, f"## 0.4.1 sem {termo}"
    assert '"0.4.1"' in (RAIZ / "tests" / "test_manifests.sh").read_text(), "test_manifests.sh sem 0.4.1"
