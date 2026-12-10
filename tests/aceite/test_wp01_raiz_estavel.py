"""Oráculo de aceite da WP-01 (002-licoes-em-script): raiz estável da skill no inventário.

Roda `scripts/inventario.sh` num repo git temporário, com HOME temporário e um `maestri`
falso no começo do PATH (o real nunca roda). Só stdlib e pytest.
"""

import os
import stat
import subprocess
from pathlib import Path

import pytest

RAIZ = Path(__file__).resolve().parents[2]
SK = RAIZ / "skills" / "sdd-karazhan"
SK_FISICO = os.path.realpath(SK)
INV = SK / "scripts" / "inventario.sh"
CHAVES = ["repo", "módulos", "áreas", "specs", "mapa", "presets", "conectados", "bld_max"]


@pytest.fixture
def amb(tmp_path):
    home = tmp_path / "home"
    home.mkdir()
    fbin = tmp_path / "bin"
    fbin.mkdir()
    falso = fbin / "maestri"
    falso.write_text("#!/bin/sh\nexit 0\n")
    falso.chmod(0o755)
    repo = tmp_path / "repo"
    repo.mkdir()
    subprocess.run(["git", "init", "-q"], cwd=repo, check=True)
    env = dict(os.environ)
    env["HOME"] = str(home)
    env["PATH"] = f"{fbin}{os.pathsep}{env.get('PATH', '')}"
    env.pop("SDD_SK_LINK", None)
    return {"tmp": tmp_path, "home": home, "repo": repo, "env": env}


def inventario(amb, link=None, script=INV):
    env = dict(amb["env"])
    if link is not None:
        env["SDD_SK_LINK"] = str(link)
    return subprocess.run(
        ["bash", str(script)], cwd=amb["repo"], env=env, capture_output=True, text=True, timeout=60
    )


def oito_linhas(r):
    assert r.returncode == 0, f"rc={r.returncode} stderr={r.stderr!r}"
    linhas = r.stdout.splitlines()
    # 003-orca (D1): a nona linha `modo:` entra no fim; as oito da 002 não mudam.
    assert len(linhas) == 9, r.stdout
    assert [l.split(":", 1)[0] for l in linhas[:8]] == CHAVES, r.stdout
    assert linhas[8].split(":", 1)[0] == "modo", r.stdout


def aponta_para_raiz(link):
    assert os.path.islink(link), f"{link} não é link"
    assert os.path.realpath(link) == SK_FISICO


def test_cria_link_ausente_com_os_pais(amb):
    link = amb["tmp"] / "a" / "b" / "sk"
    r = inventario(amb, link)
    assert r.returncode == 0, r.stderr
    aponta_para_raiz(link)


def test_stdout_com_as_mesmas_oito_linhas(amb):
    link = amb["tmp"] / "sk"
    oito_linhas(inventario(amb, link))  # criando
    oito_linhas(inventario(amb, link))  # já existente


def test_nao_toca_no_link_que_ja_aponta_para_a_raiz(amb):
    link = amb["tmp"] / "sk"
    os.symlink(SK_FISICO, link)
    antes = os.lstat(link)
    r = inventario(amb, link)
    assert r.returncode == 0, r.stderr
    depois = os.lstat(link)
    assert (antes.st_ino, antes.st_mtime_ns) == (depois.st_ino, depois.st_mtime_ns), "link recriado"
    assert os.readlink(link) == SK_FISICO


def test_troca_link_que_aponta_para_outro_diretorio(amb):
    outro = amb["tmp"] / "outra-versao"
    outro.mkdir()
    link = amb["tmp"] / "sk"
    os.symlink(outro, link)
    r = inventario(amb, link)
    assert r.returncode == 0, r.stderr
    aponta_para_raiz(link)
    assert outro.is_dir(), "o diretório antigo não pode ser apagado"


def test_troca_link_quebrado(amb):
    link = amb["tmp"] / "sk"
    os.symlink(amb["tmp"] / "cache" / "0.1.2" / "sumiu", link)
    r = inventario(amb, link)
    assert r.returncode == 0, r.stderr
    aponta_para_raiz(link)


def test_invocado_pelo_link_nao_aponta_para_si_mesmo(amb):
    link = amb["tmp"] / "sk"
    os.symlink(SK_FISICO, link)
    r = inventario(amb, link, script=link / "scripts" / "inventario.sh")
    oito_linhas(r)
    aponta_para_raiz(link)
    assert os.readlink(link) == SK_FISICO


@pytest.mark.parametrize("tipo", ["dir", "arquivo"])
def test_nao_toca_em_caminho_que_nao_e_link_e_avisa(amb, tipo):
    alvo = amb["tmp"] / "sk"
    if tipo == "dir":
        alvo.mkdir()
        (alvo / "meu.txt").write_text("do usuário\n")
    else:
        alvo.write_text("do usuário\n")
    r = inventario(amb, alvo)
    oito_linhas(r)
    assert not os.path.islink(alvo)
    if tipo == "dir":
        assert (alvo / "meu.txt").read_text() == "do usuário\n"
    else:
        assert alvo.read_text() == "do usuário\n"
    assert r.stderr.strip(), "esperava aviso em stderr"


def test_sem_permissao_sai_0_com_as_oito_linhas(amb):
    trancado = amb["tmp"] / "trancado"
    trancado.mkdir()
    trancado.chmod(stat.S_IRUSR | stat.S_IXUSR)
    try:
        r = inventario(amb, trancado / "sub" / "sk")
        oito_linhas(r)
        assert not (trancado / "sub").exists()
        assert r.stderr.strip(), "esperava aviso em stderr"
    finally:
        trancado.chmod(0o755)


def test_sem_variavel_usa_o_padrao_no_home(amb):
    r = inventario(amb)
    assert r.returncode == 0, r.stderr
    aponta_para_raiz(amb["home"] / ".claude" / "sdd-karazhan" / "sk")


def test_sk_link_com_e_sem_variavel(amb):
    cmd = f'. "{SK}/lib/common.sh"; sk_link'
    env = dict(amb["env"])
    r = subprocess.run(["bash", "-c", cmd], env=env, capture_output=True, text=True, timeout=30)
    assert r.returncode == 0, r.stderr
    assert r.stdout.strip() == f"{amb['home']}/.claude/sdd-karazhan/sk"
    env["SDD_SK_LINK"] = "/x/y/sk"
    r = subprocess.run(["bash", "-c", cmd], env=env, capture_output=True, text=True, timeout=30)
    assert r.stdout.strip() == "/x/y/sk"
    env["SDD_SK_LINK"] = ""
    r = subprocess.run(["bash", "-c", cmd], env=env, capture_output=True, text=True, timeout=30)
    assert r.stdout.strip() == f"{amb['home']}/.claude/sdd-karazhan/sk", "variável vazia vale o padrão"


def test_suite_isolada_do_home():
    # E3 da 005-endurecer: a suíte inteira roda na etapa testes do wp-check.sh (tests/run.sh), não
    # dentro do oráculo. Aqui fica o que ela garantia além do exit 0, conferido no texto.
    from pathlib import Path

    raiz = Path(__file__).resolve().parents[2]
    lib = (raiz / "tests" / "lib.sh").read_text()
    assert 'SDD_SK_LINK="$TMP/' in lib, "tests/lib.sh sem o link da skill sob $TMP"
    assert 'PATH="$TMP/orca-falso:$TMP/maestri-falso:$PATH"' in lib, "tests/lib.sh sem orca e maestri falsos no PATH"
    for t in ("run.sh",):
        assert (raiz / "tests" / t).is_file(), t
