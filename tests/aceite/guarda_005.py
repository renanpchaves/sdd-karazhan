"""Ajudas comuns aos oráculos da guarda na 005-endurecer (não é teste; o pytest não coleta).

Repos de fixture em diretório temporário; o papel é gravado direto (`papel`) no diretório git
(`<git-dir>/sdd-role`), no `.sdd-role` da árvore (legado) ou nos dois. Os hooks recebem o JSON
do Claude Code no stdin e nunca executam o comando analisado. Só stdlib.
"""

import json
import os
import shutil
import subprocess
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
SK = RAIZ / "skills" / "sdd-karazhan"
PATH_GUARD = SK / "hooks" / "path-guard.sh"
BASH_GUARD = SK / "hooks" / "bash-guard.sh"
STOP_GUARD = SK / "hooks" / "stop-guard.sh"
PRE_COMMIT = SK / "hooks" / "pre-commit"
INSTALL = SK / "scripts" / "guard-install.sh"
HOOKS_JSON = RAIZ / "hooks" / "hooks.json"


def git(cwd, *args, check=True, env=None):
    return subprocess.run(["git", "-C", str(cwd), *args], capture_output=True, text=True, check=check, env=env)


def repo(base: Path, nome="repo", gitignore=None) -> Path:
    """Repo com pkg/ (envio.py, coleta.py, a.py), lib/x.py, deploy/, tests/aceite/test_wp01_x.py."""
    r = base / nome
    for d in ("pkg", "lib", "deploy", "tests/aceite"):
        (r / d).mkdir(parents=True, exist_ok=True)
    for f in ("pkg/envio.py", "pkg/coleta.py", "pkg/a.py", "lib/x.py"):
        (r / f).write_text("a = 1\n")
    (r / "deploy" / "x.plist").write_text("<plist/>\n")
    (r / "tests" / "aceite" / "test_wp01_x.py").write_text("def test_x():\n    pass\n")
    if gitignore:
        (r / ".gitignore").write_text(gitignore)
    git(r.parent, "init", "-q", "-b", "main", str(r))
    for k, v in (("user.email", "teste@example.com"), ("user.name", "Teste"), ("commit.gpgsign", "false")):
        git(r, "config", k, v)
    git(r, "add", "-A")
    git(r, "commit", "-q", "-m", "inicial")
    return r


def ligado(r: Path, nome="wt", branch="feat/x-WP-01", base=None) -> Path:
    """Worktree ligado ao lado do repo, numa branch nova."""
    wt = r.parent / nome
    args = ["worktree", "add", "-q", "-b", branch, str(wt)]
    if base:
        args.append(base)
    git(r, *args)
    return wt


def gitdir(wt: Path) -> Path:
    return Path(git(wt, "rev-parse", "--absolute-git-dir").stdout.strip())


def common_dir(wt: Path) -> Path:
    p = Path(git(wt, "rev-parse", "--git-common-dir").stdout.strip())
    return p if p.is_absolute() else (wt / p).resolve()


def texto_papel(role="bld", paths="pkg/coleta.py,deploy/**", wp="WP-01"):
    return f"role={role}\nwp={wp}\npaths={paths}\nroot={SK}\naceite=tests/aceite/**\n"


def papel(wt: Path, role="bld", paths="pkg/coleta.py,deploy/**", onde="git"):
    """Grava o papel: onde = git (<git-dir>/sdd-role), legado (<wt>/.sdd-role) ou ambos."""
    t = texto_papel(role, paths)
    if onde in ("git", "ambos"):
        (gitdir(wt) / "sdd-role").write_text(t)
    if onde in ("legado", "ambos"):
        (wt / ".sdd-role").write_text(t)


def ler_papel(wt: Path) -> dict:
    """O papel que o guard-install.sh gravou: no diretório git ou, se não existe, no .sdd-role."""
    f = gitdir(wt) / "sdd-role"
    if not f.is_file():
        f = wt / ".sdd-role"
    return dict(l.split("=", 1) for l in f.read_text().splitlines() if "=" in l)


def instala_pre_commit(r: Path):
    """Copia o pre-commit da skill para o hooks/ comum, como o guard-install.sh faz."""
    h = common_dir(r) / "hooks"
    h.mkdir(parents=True, exist_ok=True)
    shutil.copy(PRE_COMMIT, h / "pre-commit")
    (h / "pre-commit").chmod(0o755)


def rodar(script: Path, cwd: Path, dados: dict, env=None, timeout=30):
    return subprocess.run(
        ["bash", str(script)], input=json.dumps(dados), capture_output=True, text=True,
        cwd=str(cwd), timeout=timeout, env=env,
    )


def bash(cwd: Path, cmd: str, timeout=30):
    return rodar(BASH_GUARD, cwd, {"tool_name": "Bash", "cwd": str(cwd), "tool_input": {"command": cmd}},
                 timeout=timeout)


def edita(cwd: Path, alvo, tool="Write"):
    return rodar(PATH_GUARD, cwd, {"tool_name": tool, "cwd": str(cwd),
                                   "tool_input": {"file_path": str(alvo), "content": "x = 2\n",
                                                  "old_string": "a", "new_string": "b"}})


def para(cwd: Path, ativo=False, evento="Stop"):
    return rodar(STOP_GUARD, cwd, {"hook_event_name": evento, "cwd": str(cwd), "stop_hook_active": ativo,
                                   "session_id": "s", "transcript_path": "/dev/null"})


def commit(wt: Path, *arquivos, gm=True, msg="x"):
    """Põe os arquivos no stage e tenta commitar; devolve o CompletedProcess do commit."""
    if arquivos:
        git(wt, "add", "-f", "--", *arquivos)
    env = dict(os.environ)
    env.pop("SDD_GIT_MANAGER", None)
    if gm:
        env["SDD_GIT_MANAGER"] = "1"
    return git(wt, "commit", "-q", "--allow-empty", "-m", msg, check=False, env=env)


def barra(r, ctx=""):
    assert r.returncode == 2, f"esperava bloqueio (2) {ctx}; rc={r.returncode} stderr={r.stderr!r}"
    assert r.stderr.strip(), f"bloqueio sem motivo em stderr {ctx}"
    return r


def passa(r, ctx=""):
    assert r.returncode == 0, f"esperava liberar (0) {ctx}; rc={r.returncode} stderr={r.stderr!r}"
    return r
