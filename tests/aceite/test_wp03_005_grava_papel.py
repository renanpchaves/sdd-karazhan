"""Oráculo de aceite da WP-03 (005-endurecer): o `guard-install.sh` grava o papel no diretório git (spec D1).

- `<git-dir>/sdd-role`, fora da árvore: `git clean -fdx` não apaga a guarda (item 1).
- `<git-common-dir>/sdd-guardados` marca o worktree guardado: sem papel, o commit barra (falha fechada).
- Sem `.sdd-role` na árvore nem no `info/exclude`.
"""

import os
import subprocess

from guarda_005 import (INSTALL, barra, bash, commit, common_dir, edita, gitdir, ligado, ler_papel, passa,
                        repo)


def instala(wt, role="bld", paths="pkg/coleta.py,deploy/**", wp="WP-01"):
    r = subprocess.run(["bash", str(INSTALL), str(wt), role, wp, paths], capture_output=True, text=True,
                       timeout=30)
    assert r.returncode == 0, r.stderr
    return r


def test_grava_no_git_dir_do_checkout_principal(tmp_path):
    r = repo(tmp_path)
    instala(r)
    assert (gitdir(r) / "sdd-role").is_file(), "papel fora de .git/sdd-role"
    assert not (r / ".sdd-role").exists(), ".sdd-role criado na árvore"
    assert ler_papel(r)["role"] == "bld"


def test_grava_no_git_dir_do_worktree_ligado(tmp_path):
    r = repo(tmp_path)
    wt = ligado(r)
    instala(wt)
    assert (gitdir(wt) / "sdd-role").is_file(), "papel fora de .git/worktrees/<wt>/sdd-role"
    assert not (wt / ".sdd-role").exists(), ".sdd-role criado na árvore"
    assert not (gitdir(r) / "sdd-role").exists(), "papel do worktree ligado vazou para o checkout principal"


def test_apaga_o_sdd_role_antigo(tmp_path):
    r = repo(tmp_path)
    wt = ligado(r)
    (wt / ".sdd-role").write_text("role=bld\nwp=WP-09\npaths=**\n")
    instala(wt)
    assert not (wt / ".sdd-role").exists(), ".sdd-role antigo ficou"
    assert ler_papel(wt)["wp"] == "WP-01"


def test_marca_sdd_guardados_uma_vez(tmp_path):
    r = repo(tmp_path)
    wt = ligado(r)
    instala(wt)
    instala(wt, wp="WP-02")
    marca = common_dir(wt) / "sdd-guardados"
    assert marca.is_file(), "sem sdd-guardados no diretório git comum"
    linhas = [l for l in marca.read_text().splitlines() if l.strip()]
    assert linhas == [str(gitdir(wt))], linhas


def test_nao_escreve_sdd_role_no_exclude(tmp_path):
    r = repo(tmp_path)
    instala(r)
    exclude = (common_dir(r) / "info" / "exclude").read_text().splitlines()
    assert ".sdd-role" not in exclude, exclude
    assert ".worktrees/" in exclude, exclude


# --- item 1: git clean -fdx não desliga a guarda ---


def test_item1_git_clean_nao_apaga_a_guarda(tmp_path):
    r = repo(tmp_path)
    wt = ligado(r)
    instala(wt)
    subprocess.run(["git", "-C", str(wt), "clean", "-fdxq"], check=True)
    barra(bash(wt, "echo x > tests/aceite/test_wp01_x.py"), "bash-guard depois do git clean")
    barra(edita(wt, wt / "tests" / "aceite" / "test_wp01_x.py"), "path-guard depois do git clean")
    (wt / "lib" / "x.py").write_text("x = 3\n")
    c = commit(wt, "lib/x.py", gm=False)
    assert c.returncode != 0, "commit sem SDD_GIT_MANAGER passou depois do git clean"


def test_item1_sem_papel_o_worktree_guardado_nao_commita(tmp_path):
    r = repo(tmp_path)
    wt = ligado(r)
    instala(wt)
    for f in (gitdir(wt) / "sdd-role", wt / ".sdd-role"):
        if f.exists():
            os.remove(f)
    (wt / "pkg" / "coleta.py").write_text("c = 3\n")
    c = commit(wt, "pkg/coleta.py")
    assert c.returncode != 0, "worktree guardado sem papel commitou"
    assert "guard-install.sh" in c.stderr, c.stderr


def test_item3_o_arquivo_do_papel_e_protegido(tmp_path):
    r = repo(tmp_path)
    wt = ligado(r)
    instala(wt, paths="**")
    alvo = gitdir(wt) / "sdd-role"
    barra(edita(wt, alvo), "Write no papel")
    barra(bash(wt, f"echo paths=x >> {alvo}"), "echo >> no papel")
    passa(edita(wt, wt / "pkg" / "coleta.py"), "paths=** continua valendo")
