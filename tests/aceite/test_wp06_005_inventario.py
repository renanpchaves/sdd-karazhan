"""Oráculo de aceite da WP-06 (005-endurecer): inventário (spec D15 e a parte de inventário da D9).

Ambiente isolado de `orca_falso.Amb`: PATH só com os falsos escolhidos, HOME e link da skill
temporários; o `codex` real nunca roda.
"""

import json
import subprocess

import pytest

from orca_falso import RAIZ, SK, Amb

INV = SK / "scripts" / "inventario.sh"


def projeto(amb, arquivos):
    r = amb.tmp / "proj"
    r.mkdir()
    for nome, corpo in arquivos.items():
        (r / nome).parent.mkdir(parents=True, exist_ok=True)
        (r / nome).write_text(corpo)
    g = ["git", "-C", str(r)]
    subprocess.run([*g, "init", "-q", "-b", "main"], check=True)
    for k, v in (("user.email", "teste@example.com"), ("user.name", "Teste"), ("commit.gpgsign", "false")):
        subprocess.run([*g, "config", k, v], check=True)
    if arquivos:
        subprocess.run([*g, "add", "-A"], check=True)
        subprocess.run([*g, "add", "-f", "."], check=True)
        subprocess.run([*g, "commit", "-q", "-m", "inicial"], check=True)
    amb.repo = r
    return r


def inv(amb, cwd=None, **env):
    p = amb.rodar(["bash", str(INV)], cwd=cwd, **env)
    assert p.returncode == 0, p.stderr
    return p.stdout


def linha(out, chave):
    return next((l for l in out.splitlines() if l.startswith(chave + ":")), None)


PY = {"pkg/__init__.py": "", "pkg/coleta.py": "a = 1\n"}


# --- item 16: repo sem .py não é novo ---


def test_item16_repo_typescript_nao_e_novo(tmp_path):
    amb = Amb(tmp_path, falsos=())
    r = projeto(amb, {"package.json": json.dumps({"scripts": {"test": "jest"}}), "src/index.ts": "export {}\n",
                      "src/index.test.ts": "test('x', () => {})\n"})
    out = inv(amb)
    assert out.splitlines()[0].startswith("repo: proj · raiz: "), out
    assert linha(out, "módulos") == "módulos: nenhum (só .py é contado)", out
    assert " testes: sim " in linha(out, "mapa") + " ", out


def test_sem_git_e_novo(tmp_path):
    amb = Amb(tmp_path, falsos=())
    d = tmp_path / "vazio"
    d.mkdir()
    (d / "notas.txt").write_text("x\n")
    assert inv(amb, cwd=d).splitlines()[0] == "repo: novo"


def test_git_sem_arquivo_rastreado_e_novo(tmp_path):
    amb = Amb(tmp_path, falsos=())
    projeto(amb, {})
    assert inv(amb).splitlines()[0] == "repo: novo"


# --- item 15: lanes com nota entre parênteses ---


@pytest.mark.parametrize(
    "lanes,estado",
    [
        (["pronto (merge ca9a5d3 em feat/x)", "aprovado (rodada 2)"], "aprovada"),
        (["pronto (merge ca9a5d3 em feat/x)", "revisão"], "em curso"),
    ],
)
def test_item15_lanes_com_nota(tmp_path, lanes, estado):
    amb = Amb(tmp_path, falsos=())
    blocos = "".join(f"### WP-0{i + 1} — x\n- Lane: {l}\n- Possui: pkg/a{i}.py\n\n" for i, l in enumerate(lanes))
    projeto(amb, {**PY, ".claude/specs/current/001-x/tasks.md": blocos})
    assert linha(inv(amb), "specs") == f"specs: 001-x ({estado})"


# --- item 8: dry-run pela mesma regra do wp-check ---


def test_item8_comentario_num_py_nao_e_dry_run(tmp_path):
    amb = Amb(tmp_path, falsos=())
    projeto(amb, {**PY, "run.sh": '#!/bin/sh\necho "$*" > rodou.txt\n',
                  "pkg/limpa.py": "# TODO: um dia aceitar --dry-run\n"})
    assert linha(inv(amb), "mapa").endswith("dry-run: não")


def test_run_sh_que_cita_dry_run_e_sim(tmp_path):
    amb = Amb(tmp_path, falsos=())
    projeto(amb, {**PY, "run.sh": '#!/bin/sh\n[ "$1" = --dry-run ] && exit 0\n'})
    assert linha(inv(amb), "mapa").endswith("dry-run: sim")


# --- item 18: codex pelo PATH fora do Maestri ---


def test_item18_codex_no_path_no_modo_orca(tmp_path):
    amb = Amb(tmp_path, falsos=("codex",))
    projeto(amb, PY)
    assert linha(inv(amb, SDD_MODO="orca"), "presets").endswith("codex: sim")


def test_item18_sem_codex_no_path(tmp_path):
    amb = Amb(tmp_path, falsos=())
    projeto(amb, PY)
    assert linha(inv(amb, SDD_MODO="orca"), "presets").endswith("codex: não")


# --- fixture dos testes de shell ---


def test_fixture_run_sh_repassa_argumentos():
    t = (RAIZ / "tests" / "lib.sh").read_text()
    linhas = [l for l in t.splitlines() if "pkg.cli" in l and "run.sh" in l]
    assert linhas, "tests/lib.sh sem o run.sh da fixture"
    assert all('"$@"' in l for l in linhas), linhas
