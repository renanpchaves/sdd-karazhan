"""Oráculo de aceite da WP-04 (005-endurecer): conferência depois do fato, onFailure e guardrails (D4, D6, D8).

O `stop-guard.sh` olha o estado do worktree no fim do turno, não o comando: por isso as fixtures
produzem o efeito de cada comando que a guarda pequena não vê (truncate, ln -s, dd, perl -pi,
install -m, rsync, patch, curl -o, find -delete) direto no disco.
"""

import json
import os
import subprocess

import pytest

from guarda_005 import HOOKS_JSON, SK, git, ligado, papel, para, repo

GUARDRAILS = SK / "references" / "guardrails.md"
STOP_CMD = 'bash "${CLAUDE_PLUGIN_ROOT}/skills/sdd-karazhan/hooks/stop-guard.sh"'


def bloqueio(r):
    assert r.returncode == 0, f"rc={r.returncode} stderr={r.stderr!r}"
    assert r.stdout.strip(), "sem saída: esperava decision block"
    d = json.loads(r.stdout)
    assert d.get("decision") == "block", d
    assert d["reason"].startswith("sdd-karazhan: "), d["reason"]
    return d["reason"]


def silencio(r):
    assert r.returncode == 0, f"rc={r.returncode} stderr={r.stderr!r}"
    assert r.stdout.strip() == "", f"esperava sem saída; stdout={r.stdout!r}"


@pytest.fixture
def bld(tmp_path):
    r = repo(tmp_path, gitignore="build/\n")
    wt = ligado(r)
    papel(wt, paths="pkg/coleta.py,deploy/**", onde="git")
    return wt


# --- hooks.json ---


def test_hooks_json_onfailure_block_nas_guardas():
    h = json.loads(HOOKS_JSON.read_text())["hooks"]
    pre = h["PreToolUse"]
    assert len(pre) == 2
    for e in pre:
        for k in e["hooks"]:
            assert k.get("onFailure") == "block", e
            assert k.get("timeout") == 10, e


@pytest.mark.parametrize("evento", ["Stop", "SubagentStop"])
def test_hooks_json_stop_e_subagentstop(evento):
    h = json.loads(HOOKS_JSON.read_text())["hooks"]
    assert evento in h, f"sem {evento} no hooks.json"
    cmds = [k for e in h[evento] for k in e["hooks"]]
    assert any(k.get("command") == STOP_CMD for k in cmds), cmds
    assert all("onFailure" not in k for k in cmds), cmds
    assert all("matcher" not in e for e in h[evento]), h[evento]


# --- bld ---


def test_bld_arquivo_novo_fora_dos_paths(bld):
    (bld / "lib" / "novo.py").write_text("n = 1\n")
    reason = bloqueio(para(bld))
    assert "lib/novo.py" in reason and "WP-01" in reason, reason


@pytest.mark.parametrize(
    "efeito",
    ["truncate", "ln -s", "dd of=", "perl -pi", "install -m", "rsync", "patch", "curl -o", "find -delete"],
)
def test_bld_efeito_que_a_guarda_pequena_nao_ve(bld, efeito):
    alvo = {
        "truncate": "pkg/envio.py",
        "ln -s": "lib/link.py",
        "dd of=": "lib/x.py",
        "perl -pi": "pkg/a.py",
        "install -m": "lib/instalado.py",
        "rsync": "lib/copiado.py",
        "patch": "pkg/envio.py",
        "curl -o": "tests/aceite/test_wp01_baixado.py",
        "find -delete": "tests/aceite/test_wp01_x.py",
    }[efeito]
    p = bld / alvo
    if efeito == "truncate":
        p.write_text("")
    elif efeito == "ln -s":
        os.symlink("../pkg/coleta.py", p)
    elif efeito == "find -delete":
        p.unlink()
    else:
        p.write_text("mudou = 1\n")
    reason = bloqueio(para(bld))
    assert alvo in reason, f"{efeito}: {reason}"


def test_bld_so_dentro_dos_paths_ou_artefatos_fica_quieto(bld):
    (bld / "pkg" / "coleta.py").write_text("c = 2\n")
    (bld / "deploy" / "novo.plist").write_text("<plist/>\n")
    for d in ("pkg/__pycache__", ".pytest_cache", ".claude"):
        (bld / d).mkdir(parents=True, exist_ok=True)
    (bld / "pkg" / "__pycache__" / "a.cpython-312.pyc").write_text("x")
    (bld / ".pytest_cache" / "v").write_text("x")
    (bld / ".claude" / "settings.local.json").write_text("{}")
    (bld / "lib" / "solto.pyc").write_text("x")
    (bld / "build").mkdir()
    (bld / "build" / "saida.txt").write_text("x")
    silencio(para(bld))


def test_bld_ve_o_que_ja_foi_commitado_desde_a_feature(tmp_path):
    r = repo(tmp_path)
    git(r, "branch", "feat/x")
    wt = ligado(r, branch="feat/x-WP-01", base="feat/x")
    papel(wt, paths="pkg/coleta.py", onde="git")
    (wt / "lib" / "x.py").write_text("x = 9\n")
    git(wt, "commit", "-qam", "fora")
    reason = bloqueio(para(wt))
    assert "lib/x.py" in reason, reason


def test_mais_de_20_arquivos_lista_20_e_conta_o_resto(bld):
    for i in range(25):
        (bld / "lib" / f"f{i:02d}.py").write_text("x\n")
    reason = bloqueio(para(bld))
    assert reason.count("lib/f") == 20, reason
    assert " e mais 5" in reason, reason


# --- rev e ui ---


@pytest.mark.parametrize("role,quem", [("rev", "Reviewer"), ("ui", "UIUX Reviewer")])
def test_revisor_com_arquivo_alterado_bloqueia(tmp_path, role, quem):
    r = repo(tmp_path)
    wt = ligado(r)
    papel(wt, role=role, paths="", onde="git")
    (wt / "pkg" / "coleta.py").write_text("c = 2\n")
    reason = bloqueio(para(wt, evento="SubagentStop"))
    assert quem in reason and "pkg/coleta.py" in reason, reason


@pytest.mark.parametrize("role", ["rev", "ui"])
def test_revisor_com_arvore_limpa_fica_quieto(tmp_path, role):
    r = repo(tmp_path)
    wt = ligado(r)
    papel(wt, role=role, paths="", onde="git")
    silencio(para(wt))


# --- saídas sem conferência ---


def test_stop_hook_active_deixa_parar(bld):
    (bld / "lib" / "novo.py").write_text("n = 1\n")
    silencio(para(bld, ativo=True))


def test_sem_papel_fica_quieto(tmp_path):
    r = repo(tmp_path)
    (r / "lib" / "novo.py").write_text("n = 1\n")
    silencio(para(r))


# --- guardrails.md ---


def test_guardrails_diz_que_a_barreira_e_a_conferencia():
    t = GUARDRAILS.read_text()
    for termo in ("wp-check.sh", "pre-commit", "stop-guard.sh", "sdd-role", "onFailure", "Codex"):
        assert termo in t, f"guardrails.md sem {termo}"
    assert "última barreira" not in t.lower(), "pre-commit ainda chamado de última barreira"


def test_guardrails_lista_o_que_a_guarda_pequena_nao_pega():
    t = GUARDRAILS.read_text()
    for termo in ("python", "rsync", "curl", "find"):
        assert termo in t, f"guardrails.md não diz que a guarda não pega {termo}"


def test_guardrails_mantem_o_que_os_oraculos_antigos_conferem():
    t = GUARDRAILS.read_text()
    for termo in ("bash-guard.sh", "role=ui", "branch da WP"):
        assert termo in t, termo
    assert "workspace-write" in t or "hooks de ferramenta" in t
    assert "Não cobre Bash" not in t
