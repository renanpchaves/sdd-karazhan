"""Oráculo de aceite da WP-02 (005-endurecer): a guarda de Bash pequena (spec D3).

Guarda contra acidente, com no máximo 150 linhas: redirecionamento e os comandos óbvios, os bloqueios
dos itens 2 (`--no-verify`, `commit -n`, `hookspath`, `clean -x/-X`) e 3 (`guard-install.sh`,
`worktree.sh`), dúvida barrando (aspas sem par, shell lendo do stdin, `-c` fundo demais) e o teto de
64 alvos (item 6). Os casos de comportamento gravam o papel nos dois lugares, para falharem hoje pelo
defeito e não por não achar o papel; um teste confere que o hook acha o papel só no diretório git.
"""

import shlex
import time

import pytest

from guarda_005 import BASH_GUARD, SK, barra, bash, papel, passa, repo

PATHS = "pkg/coleta.py,deploy/**"


@pytest.fixture
def bld(tmp_path):
    r = repo(tmp_path, gitignore="node_modules/\n.pytest_cache/\npytest.log\n")
    papel(r, paths=PATHS, onde="ambos")
    return r


def com_papel(tmp_path, role, paths=PATHS):
    r = repo(tmp_path, gitignore="node_modules/\n.pytest_cache/\npytest.log\n")
    papel(r, role=role, paths=paths, onde="ambos")
    return r


def test_tem_no_maximo_150_linhas():
    n = len(BASH_GUARD.read_text().splitlines())
    assert n <= 150, f"bash-guard.sh com {n} linhas"


def test_acha_o_papel_so_no_git_dir(tmp_path):
    r = repo(tmp_path)
    papel(r, paths=PATHS, onde="git")
    barra(bash(r, "echo x > lib/x.py"), "papel só em .git/sdd-role")


# --- item 5: casos que a guarda pequena pega ---

ANINHADO = "rm pkg/envio.py"
for _ in range(5):
    ANINHADO = "bash -c " + shlex.quote(ANINHADO)


@pytest.mark.parametrize(
    "cmd",
    [
        "if true; then rm pkg/envio.py; fi",
        "for f in a; do sed -i '' s/a/b/ pkg/envio.py; done",
        "! rm tests/aceite/test_wp01.py",
        "timeout -s KILL 5 rm pkg/envio.py",
        "env -u FOO rm pkg/envio.py",
        "echo $(echo ')') > pkg/envio.py",
        "bash -ce 'rm pkg/envio.py'",
        "bash -o pipefail -c 'rm pkg/envio.py'",
        "echo 'rm pkg/envio.py' | sh",
        "sh <<< 'rm pkg/envio.py'",
        ANINHADO,
        "unlink pkg/envio.py",
        "echo 'sem par > pkg/envio.py",
        'echo "sem par > pkg/envio.py',
    ],
)
def test_item5_barra(bld, cmd):
    barra(bash(bld, cmd), cmd)


# --- item 2: bloqueios do git para todo papel ---

GIT_BARRA = [
    "git commit --no-verify -qm x",
    "git commit -n -m x",
    "git commit -nm x",
    "git -c core.hooksPath=/dev/null commit -qm x",
    "git config core.hooksPath /dev/null",
    "git clean -fdxq",
    "git clean -X -f",
]


@pytest.mark.parametrize("role", ["bld", "rev", "ui"])
@pytest.mark.parametrize("cmd", GIT_BARRA)
def test_item2_git_que_pula_a_guarda_barra(tmp_path, role, cmd):
    r = com_papel(tmp_path, role, PATHS if role == "bld" else "")
    barra(bash(r, cmd), f"{cmd} com role={role}")


@pytest.mark.parametrize("cmd", ["git commit -qm x", "git clean -fdq", "git status"])
def test_item2_git_comum_passa(bld, cmd):
    passa(bash(bld, cmd), cmd)


# --- item 3: o agente não reinstala a guarda ---


@pytest.mark.parametrize(
    "cmd",
    [
        f"bash {SK}/scripts/guard-install.sh . bld WP-01 '**'",
        f"{SK}/scripts/guard-install.sh . bld WP-01 pkg/envio.py",
        f"bash {SK}/scripts/worktree.sh wp 005-x WP-01 --paths '**'",
    ],
)
@pytest.mark.parametrize("role", ["bld", "rev"])
def test_item3_guard_install_e_worktree_barram(tmp_path, role, cmd):
    r = com_papel(tmp_path, role, PATHS if role == "bld" else "")
    barra(bash(r, cmd), f"{cmd} com role={role}")


# --- item 6: teto de alvos ---


def test_item6_mais_de_64_alvos_barra(bld):
    alvos = " ".join(f"deploy/a{i}" for i in range(65))
    barra(bash(bld, f"touch {alvos}"), "65 alvos dentro dos paths")


def test_item6_poucos_alvos_dentro_dos_paths_passa(bld):
    passa(bash(bld, "touch deploy/a deploy/b deploy/c"), "3 alvos")


def test_item6_caso_da_auditoria_responde_rapido(bld):
    cmd = "touch deploy/1" + "{a,b}" * 8 + " tests/aceite/test_wp01.py"
    t0 = time.monotonic()
    r = bash(bld, cmd, timeout=20)
    dt = time.monotonic() - t0
    barra(r, "256 alvos")
    assert dt < 5, f"bash-guard levou {dt:.1f} s"


# --- item 19: falsos positivos ---


@pytest.mark.parametrize(
    "cmd",
    [
        "rm -rf node_modules .pytest_cache",
        "pytest -q > pytest.log 2>&1",
        "echo oi > /dev/tty",
        "echo oi > /dev/fd/2",
        "[[ a > b ]] && echo maior",
    ],
)
def test_item19_falso_positivo_passa(bld, cmd):
    passa(bash(bld, cmd), cmd)


def test_item19_here_doc_com_maior_no_corpo_passa(tmp_path):
    r = com_papel(tmp_path, "bld", "pkg/**")
    cmd = "cat > pkg/x.py <<'FIM'\nif a > b:\n    pass\nFIM"
    passa(bash(r, cmd), "here-doc")


# --- globs ---


def test_glob_dentro_dos_paths_passa(tmp_path):
    r = com_papel(tmp_path, "bld", "pkg/**")
    passa(bash(r, "rm -rf pkg/*"), "rm -rf pkg/* com pkg/**")


def test_glob_fora_dos_paths_barra(tmp_path):
    r = com_papel(tmp_path, "bld", "pkg/**")
    barra(bash(r, "rm lib/*"), "rm lib/* com pkg/**")
