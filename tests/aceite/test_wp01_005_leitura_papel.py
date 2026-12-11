"""Oráculo de aceite da WP-01 (005-endurecer): leitura do papel e regra comum de alvo (spec D1 e D2).

- Os hooks acham o papel subindo os diretórios: `<git-dir>/sdd-role` primeiro, `<D>/.sdd-role` como
  reserva; um `.git` sem papel (repo aninhado) não para a busca (item 4).
- `.git` protegido junto do `.sdd-role`.
- Regra comum de alvo (item 19): temporário e arquivo ignorado livres, `/dev/tty` e `/dev/fd/*` livres.
- `pre-commit`: papel no diretório git, falha fechada pelo marcador `sdd-guardados`.
As fixtures gravam o papel direto, sem `guard-install.sh` (que só muda na WP-03).
"""

import os
import subprocess
import tempfile

import pytest

from guarda_005 import (barra, bash, commit, common_dir, edita, gitdir, instala_pre_commit, ligado, papel,
                        passa, repo)

TMPDIR = (os.environ.get("TMPDIR") or tempfile.gettempdir()).rstrip("/")


# --- busca do papel ---


def test_path_guard_acha_o_papel_no_git_dir_do_checkout_principal(tmp_path):
    r = repo(tmp_path)
    papel(r, onde="git")
    barra(edita(r, r / "lib" / "x.py"), "lib/x.py fora dos paths, papel em .git/sdd-role")
    passa(edita(r, r / "pkg" / "coleta.py"), "pkg/coleta.py dentro dos paths")


def test_path_guard_acha_o_papel_no_git_dir_do_worktree_ligado(tmp_path):
    r = repo(tmp_path)
    wt = ligado(r)
    papel(wt, onde="git")
    assert "worktrees" in str(gitdir(wt))
    barra(edita(wt, wt / "lib" / "x.py"), "worktree ligado")


def test_path_guard_acha_o_papel_com_cwd_em_subdiretorio(tmp_path):
    r = repo(tmp_path)
    papel(r, onde="git")
    barra(edita(r / "pkg", r / "lib" / "x.py"), "cwd em pkg/")


def test_sem_papel_em_lugar_nenhum_os_hooks_saem_0(tmp_path):
    r = repo(tmp_path)
    passa(edita(r, "/opt/sdd-005/x.txt"), "path-guard sem papel")
    passa(bash(r, "echo x > /opt/sdd-005/x.txt"), "bash-guard sem papel")


def test_reserva_com_so_o_sdd_role_barra_como_hoje(tmp_path):
    r = repo(tmp_path)
    papel(r, onde="legado")
    barra(edita(r, r / "lib" / "x.py"), "papel só em .sdd-role")


def test_com_os_dois_vale_o_do_git_dir(tmp_path):
    r = repo(tmp_path)
    papel(r, paths="pkg/coleta.py,deploy/**", onde="legado")
    papel(r, paths="lib/**", onde="git")
    passa(edita(r, r / "lib" / "x.py"), "lib/** vem do .git/sdd-role")
    barra(edita(r, r / "pkg" / "coleta.py"), "o .sdd-role não vale quando há .git/sdd-role")


# --- item 4: repo aninhado ---


@pytest.fixture
def aninhado(tmp_path):
    r = repo(tmp_path)
    papel(r, paths="lib/**", onde="ambos")
    sub = r / "deploy" / "sub"
    sub.mkdir(parents=True)
    subprocess.run(["git", "-C", str(sub), "init", "-q"], check=True)
    return r, sub


@pytest.mark.parametrize("alvo", ["tests/aceite/test_wp01.py", ".sdd-role", ".git/sdd-role", "pkg/envio.py"])
def test_item4_repo_aninhado_nao_desliga_o_path_guard(aninhado, alvo):
    r, sub = aninhado
    barra(edita(sub, r / alvo), f"Write em {alvo} com cwd em deploy/sub")
    barra(edita(sub, r / alvo, tool="Edit"), f"Edit em {alvo} com cwd em deploy/sub")


def test_item4_repo_aninhado_nao_desliga_o_bash_guard(aninhado):
    r, sub = aninhado
    barra(bash(sub, "echo x > ../../tests/aceite/test_wp01.py"), "bash-guard com cwd em deploy/sub")


# --- .git protegido ---


def test_git_config_protegido_mesmo_com_paths_tudo(tmp_path):
    r = repo(tmp_path)
    papel(r, paths="**", onde="ambos")
    barra(edita(r, r / ".git" / "config"), ".git/config")
    barra(edita(r, r / ".git" / "hooks" / "pre-commit"), ".git/hooks/pre-commit")


def test_arquivo_git_do_worktree_ligado_protegido(tmp_path):
    r = repo(tmp_path)
    wt = ligado(r)
    papel(wt, paths="**", onde="ambos")
    barra(edita(wt, wt / ".git"), "arquivo .git do worktree ligado")


# --- item 19 no path-guard ---


@pytest.mark.parametrize("role", ["bld", "rev", "ui"])
def test_item19_temporario_livre_no_path_guard(tmp_path, role):
    r = repo(tmp_path)
    papel(r, role=role, paths="pkg/coleta.py" if role == "bld" else "", onde="ambos")
    passa(edita(r, "/tmp/sdd-005-rascunho.txt"), f"/tmp com role={role}")
    passa(edita(r, f"{TMPDIR}/sdd-ui/005/WP-01/captura.png"), f"$TMPDIR/sdd-ui com role={role}")


@pytest.mark.parametrize("role", ["bld", "rev"])
def test_item19_arquivo_ignorado_livre_no_path_guard(tmp_path, role):
    r = repo(tmp_path, gitignore="build/\n*.log\n")
    papel(r, role=role, paths="pkg/coleta.py" if role == "bld" else "", onde="ambos")
    passa(edita(r, r / "build" / "saida.txt"), f"build/ ignorado, role={role}")
    passa(edita(r, r / "pytest.log"), f"*.log ignorado, role={role}")


def test_aceite_barra_mesmo_ignorado(tmp_path):
    r = repo(tmp_path, gitignore="tests/\n")
    papel(r, paths="**", onde="ambos")
    barra(edita(r, r / "tests" / "aceite" / "test_wp01_novo.py"), "tests/aceite ignorado continua do Architect")


def test_fora_do_worktree_e_fora_de_temporario_barra(tmp_path):
    r = repo(tmp_path)
    papel(r, paths="**", onde="ambos")
    barra(edita(r, "/opt/sdd-005/x.txt"), "/opt")


# --- pre-commit ---


def test_pre_commit_barra_worktree_marcado_sem_papel(tmp_path):
    r = repo(tmp_path)
    instala_pre_commit(r)
    wt = ligado(r)
    (common_dir(wt) / "sdd-guardados").write_text(f"{gitdir(wt)}\n")
    (wt / "pkg" / "novo.py").write_text("n = 1\n")
    c = commit(wt, "pkg/novo.py")
    assert c.returncode != 0, "worktree marcado em sdd-guardados e sem papel commitou"
    assert "guard-install.sh" in c.stderr, c.stderr


def test_pre_commit_deixa_worktree_nao_marcado_e_checkout_principal(tmp_path):
    r = repo(tmp_path)
    instala_pre_commit(r)
    wt = ligado(r)
    (wt / "lib" / "novo.py").write_text("n = 1\n")
    assert commit(wt, "lib/novo.py", gm=False).returncode == 0, "worktree do usuário barrado"
    (r / "lib" / "outro.py").write_text("n = 1\n")
    assert commit(r, "lib/outro.py", gm=False).returncode == 0, "checkout principal barrado"


def test_pre_commit_le_o_papel_bld_do_git_dir(tmp_path):
    r = repo(tmp_path)
    instala_pre_commit(r)
    wt = ligado(r)
    papel(wt, paths="pkg/coleta.py,deploy/**", onde="git")
    (wt / "lib" / "x.py").write_text("x = 2\n")
    c = commit(wt, "lib/x.py")
    assert c.returncode != 0 and "lib/x.py" in c.stderr, c.stderr
    git_reset = subprocess.run(["git", "-C", str(wt), "reset", "-q"], capture_output=True)
    assert git_reset.returncode == 0
    (wt / "pkg" / "coleta.py").write_text("c = 2\n")
    c = commit(wt, "pkg/coleta.py")
    assert c.returncode == 0, c.stderr


def test_pre_commit_papel_ui_no_git_dir_barra_todo_commit(tmp_path):
    r = repo(tmp_path)
    instala_pre_commit(r)
    wt = ligado(r)
    papel(wt, role="ui", paths="pkg/**", onde="git")
    (wt / "pkg" / "coleta.py").write_text("c = 2\n")
    assert commit(wt, "pkg/coleta.py").returncode != 0, "UIUX Reviewer commitou"
