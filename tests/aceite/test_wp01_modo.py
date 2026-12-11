"""Oráculo de aceite da WP-01 (003-orca): detecção do modo (D1).

`sdd_modo` em lib/common.sh imprime orca, maestri ou subagente; o inventário ganha a nona linha
`modo:`; o pick-name no modo Orca lê os nomes em uso do `worker-list`; a suíte nunca chama o `orca`
real, mesmo rodando dentro de uma sessão do Orca. Falsos em orca_falso.py.
"""

import os
import subprocess

import pytest

from orca_falso import RAIZ, SK, Amb, rc, tem_par

COMMON = SK / "lib" / "common.sh"
INVENTARIO = SK / "scripts" / "inventario.sh"
PICK = SK / "scripts" / "pick-name.sh"
PREFIXOS_002 = ["repo:", "módulos:", "áreas:", "specs:", "mapa:", "presets:", "conectados:", "bld_max:"]


def modo(amb, **env):
    r = amb.rodar(["bash", "-c", '. "$1"; sdd_modo', "_", str(COMMON)], **env)
    rc(r, 0)
    return r.stdout.strip()


@pytest.fixture
def amb(tmp_path):
    a = Amb(tmp_path)
    a.criar_repo()
    a.responde("maestri_list", rc=0)
    return a


@pytest.mark.parametrize("valor", ["orca", "maestri", "subagente"])
def test_sdd_modo_valida_vence_sem_consultar_nada(amb, valor):
    assert modo(amb, SDD_MODO=valor, ORCA_TERMINAL_HANDLE="term_x") == valor
    assert amb.orca() == [] and amb.maestri() == []


def test_sdd_modo_invalida_e_ignorada(amb):
    assert modo(amb, SDD_MODO="canvas") == "maestri"


@pytest.mark.parametrize("var", ["ORCA_TERMINAL_HANDLE", "ORCA_WORKSPACE_ID"])
def test_orca_com_status_0_vence_o_maestri(amb, var):
    amb.responde("status", saida='{"ok":true}\n', rc=0)
    assert modo(amb, **{var: "x-123"}) == "orca"
    status = [c for c in amb.orca() if c[:1] == ["status"]]
    assert status, "sdd_modo não chamou orca status"
    assert all(tem_par(c, "--environment", "local") for c in status), status


def test_orca_sem_orca_no_path_cai_para_o_maestri(tmp_path):
    amb = Amb(tmp_path, falsos=("maestri",))
    amb.responde("maestri_list", rc=0)
    assert modo(amb, ORCA_TERMINAL_HANDLE="term_x", ORCA_WORKSPACE_ID="ws") == "maestri"


def test_orca_com_status_falhando_cai_para_o_maestri(amb):
    amb.responde("status", rc=1)
    assert modo(amb, ORCA_TERMINAL_HANDLE="term_x") == "maestri"


def test_variaveis_orca_vazias_nao_valem(amb):
    amb.responde("status", rc=0)
    assert modo(amb, ORCA_TERMINAL_HANDLE="", ORCA_WORKSPACE_ID="") == "maestri"


def test_maestri_list_0_sem_orca_da_maestri(amb):
    assert modo(amb) == "maestri"
    assert [c[:1] for c in amb.maestri()] == [["list"]]


def test_maestri_list_falhando_da_subagente(amb):
    amb.responde("maestri_list", rc=1)
    assert modo(amb) == "subagente"


def test_sem_nada_da_subagente(tmp_path):
    amb = Amb(tmp_path, falsos=())
    assert modo(amb, ORCA_TERMINAL_HANDLE="term_x") == "subagente"


@pytest.mark.parametrize("valor", ["orca", "maestri", "subagente"])
def test_inventario_tem_nove_linhas_com_modo_no_fim(amb, valor):
    r = amb.rodar(["bash", str(INVENTARIO)], SDD_MODO=valor)
    rc(r, 0)
    linhas = r.stdout.splitlines()
    assert len(linhas) == 9, linhas
    for linha, prefixo in zip(linhas[:8], PREFIXOS_002):
        assert linha.startswith(prefixo), (linha, prefixo)
    assert linhas[8] == f"modo: {valor}"


def test_pick_name_no_orca_le_worker_list_e_equipe(amb):
    amb.responde(
        "orchestration_worker-list",
        saida='{"ok":true,"result":{"workers":[{"displayName":"Grom · Builder","dispatchId":"ctx_1"}]}}\n',
    )
    equipe = amb.repo / "equipe.md"
    equipe.write_text("| Saurfang | Builder |\n")
    r = amb.rodar(["bash", str(PICK), "bld", "--em-uso", str(equipe)], SDD_MODO="orca")
    rc(r, 0)
    assert r.stdout == "Durotan\n", "grom (worker-list) e saurfang (equipe.md) estão em uso"
    wl = [c for c in amb.orca() if c[:2] == ["orchestration", "worker-list"]]
    assert wl and all(tem_par(c, "--environment", "local") for c in wl), amb.orca()
    assert amb.maestri() == [], "modo Orca não consulta o maestri"


def test_suite_isolada_do_orca_real():
    # E3 da 005-endurecer: a suíte inteira roda na etapa testes do wp-check.sh (tests/run.sh), não
    # dentro do oráculo. Aqui fica o que ela garantia além do exit 0, conferido no texto.
    from pathlib import Path

    raiz = Path(__file__).resolve().parents[2]
    lib = (raiz / "tests" / "lib.sh").read_text()
    assert 'SDD_SK_LINK="$TMP/' in lib, "tests/lib.sh sem o link da skill sob $TMP"
    assert 'PATH="$TMP/orca-falso:$TMP/maestri-falso:$PATH"' in lib, "tests/lib.sh sem orca e maestri falsos no PATH"
    for t in ("run.sh",):
        assert (raiz / "tests" / t).is_file(), t
