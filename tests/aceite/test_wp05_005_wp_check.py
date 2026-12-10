"""Oráculo de aceite da WP-05 (005-endurecer): wp-check com dry-run honesto, teto do aceite,
`tests/run.sh` como suíte e `--desde` na rodada 2 (spec D9, D10, D12).

Repo de fixture em diretório temporário, com `feat/001-x` e `feat/001-x-WP-01`; o `pytest` do
`wp-check.sh` é um `.venv/bin/pytest` que chama o pytest deste processo. Só stdlib.
"""

import subprocess
import sys
import time
from pathlib import Path

import pytest

from guarda_005 import SK, git

WP_CHECK = SK / "scripts" / "wp-check.sh"
T = ".claude/specs/current/001-x/tasks.md"


def montar(base: Path, run_sh=None, arquivos=None, aceite="def test_ok():\n    assert True\n"):
    r = base / "proj"
    (r / ".claude/specs/current/001-x").mkdir(parents=True)
    (r / T).write_text("### WP-01 — x\n- Lane: planejado\n- Possui: pkg/**, tests/**\n")
    (r / "pkg").mkdir()
    (r / "pkg" / "__init__.py").write_text("")
    (r / "tests" / "aceite").mkdir(parents=True)
    (r / "tests" / "aceite" / "test_wp01_x.py").write_text(aceite)
    if run_sh is not None:
        (r / "run.sh").write_text(run_sh)
        (r / "run.sh").chmod(0o755)
    for nome, corpo in (arquivos or {}).items():
        (r / nome).parent.mkdir(parents=True, exist_ok=True)
        (r / nome).write_text(corpo)
        if nome.endswith(".sh"):
            (r / nome).chmod(0o755)
    git(base, "init", "-q", "-b", "main", str(r))
    for k, v in (("user.email", "teste@example.com"), ("user.name", "Teste"), ("commit.gpgsign", "false")):
        git(r, "config", k, v)
    git(r, "add", "-A")
    git(r, "add", "-f", T)
    git(r, "commit", "-q", "-m", "inicial")
    git(r, "branch", "feat/001-x")
    git(r, "checkout", "-q", "-b", "feat/001-x-WP-01")
    venv = r / ".venv" / "bin"
    venv.mkdir(parents=True)
    (venv / "pytest").write_text(f'#!/bin/sh\nexec "{sys.executable}" -m pytest "$@"\n')
    (venv / "pytest").chmod(0o755)
    (r / ".git" / "info" / "exclude").write_text(".venv/\n")
    return r


def commita(r, nome, corpo, msg="wp"):
    (r / nome).parent.mkdir(parents=True, exist_ok=True)
    (r / nome).write_text(corpo)
    git(r, "add", "-A")
    git(r, "commit", "-q", "-m", msg)
    return git(r, "rev-parse", "HEAD").stdout.strip()


def check(r, *args, timeout=60, **env):
    import os

    e = dict(os.environ)
    e.update(env)
    return subprocess.run(["bash", str(WP_CHECK), "WP-01", "--tasks", T, *args], cwd=str(r), env=e,
                          capture_output=True, text=True, timeout=timeout)


def linha(out, etapa):
    for l in out.splitlines()[::-1]:
        if l.startswith(f"{etapa}: "):
            return l
    return None


# --- item 8: dry-run só quando o run.sh repassa a flag ---

GRAVA = '#!/bin/sh\necho "$*" > "$(dirname "$0")/rodou.txt"\n'


def test_item8_comentario_num_py_nao_roda_o_run_sh(tmp_path):
    r = montar(tmp_path, run_sh=GRAVA, arquivos={"pkg/limpa.py": "# TODO: um dia aceitar --dry-run\n"})
    out = check(r).stdout
    assert linha(out, "dry-run") == "dry-run: ausente", out
    assert not (r / "rodou.txt").exists(), "o run.sh rodou de verdade, sem --dry-run"


def test_run_sh_que_cita_dry_run_roda(tmp_path):
    r = montar(tmp_path, run_sh='#!/bin/sh\n[ "$1" = --dry-run ] && exit 0\nexit 1\n')
    assert linha(check(r).stdout, "dry-run") == "dry-run: ok"


def test_run_sh_que_repassa_e_py_que_aceita_roda(tmp_path):
    r = montar(tmp_path, run_sh='#!/bin/sh\nexec python3 -m pkg.cli "$@"\n',
               arquivos={"pkg/cli.py": 'import sys\nassert sys.argv[1:] == ["--dry-run"]\n'})
    assert linha(check(r).stdout, "dry-run") == "dry-run: ok"


def test_run_sh_que_repassa_e_py_so_com_comentario_nao_roda(tmp_path):
    r = montar(tmp_path, run_sh='#!/bin/sh\necho "$@" > "$(dirname "$0")/rodou.txt"\n',
               arquivos={"pkg/cli.py": "# um dia: --dry-run\n"})
    out = check(r).stdout
    assert linha(out, "dry-run") == "dry-run: ausente", out
    assert not (r / "rodou.txt").exists()


# --- item 10: teto do aceite ---


def test_item10_teto_estourado_reprova_rapido(tmp_path):
    r = montar(tmp_path, aceite="import time\n\ndef test_lento():\n    time.sleep(8)\n")
    t0 = time.monotonic()
    out = check(r, SDD_ACEITE_TETO="1").stdout
    dt = time.monotonic() - t0
    assert linha(out, "aceite") == "aceite: falha", out
    assert "teto de 1 s estourado" in out, out
    assert dt < 6, f"wp-check levou {dt:.1f} s com teto de 1 s"


def test_sem_teto_o_aceite_rapido_passa(tmp_path):
    r = montar(tmp_path)
    assert linha(check(r).stdout, "aceite") == "aceite: ok"


# --- D10: tests/run.sh é a suíte ---


@pytest.mark.parametrize("rc,st", [(0, "ok"), (1, "falha")])
def test_tests_run_sh_e_a_suite(tmp_path, rc, st):
    r = montar(tmp_path, arquivos={"tests/run.sh": f"#!/bin/sh\necho suite-propria\nexit {rc}\n"})
    out = check(r).stdout
    assert linha(out, "testes") == f"testes: {st}", out
    assert "suite-propria" in out, out


# --- item 13: --desde pula a suíte quando a correção não a toca ---

SUITE = {"tests/run.sh": '#!/bin/sh\ntouch "$(dirname "$0")/../suite-rodou"\nexit 0\n'}


def test_item13_desde_com_correcao_fora_da_suite_pula(tmp_path):
    r = montar(tmp_path, arquivos=SUITE)
    sha = commita(r, "pkg/a.py", "a = 1\n", "rodada 1")
    commita(r, "pkg/a.py", "a = 2\n", "correção")
    out = check(r, "--desde", sha).stdout
    assert linha(out, "testes") == "testes: pulado", out
    assert f"pulado: a correção desde {sha[:7]} não toca a suíte" in out, out
    assert not (r / "suite-rodou").exists(), "tests/run.sh rodou"


def test_item13_desde_com_correcao_na_suite_roda(tmp_path):
    r = montar(tmp_path, arquivos=SUITE)
    sha = commita(r, "pkg/a.py", "a = 1\n", "rodada 1")
    commita(r, "tests/test_a.sh", "true\n", "correção no teste")
    out = check(r, "--desde", sha).stdout
    assert linha(out, "testes") == "testes: ok", out
    assert (r / "suite-rodou").exists(), "tests/run.sh não rodou"


def test_desde_com_sha_inexistente_sai_2(tmp_path):
    r = montar(tmp_path)
    p = check(r, "--desde", "0" * 40)
    assert p.returncode == 2, p
    assert "desconhecida" not in p.stderr, p.stderr


def test_help_lista_desde():
    p = subprocess.run(["bash", str(WP_CHECK), "--help"], capture_output=True, text=True)
    assert "--desde" in p.stdout + p.stderr
