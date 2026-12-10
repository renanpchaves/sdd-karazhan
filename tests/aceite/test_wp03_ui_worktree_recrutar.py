"""Oráculo de aceite da WP-03 (004-revisor-ui): worktree `ui` e recrutamento do UIUX Reviewer (spec D2, D3).

- `worktree.sh ui NNN-slug`, com a forma do `rev`: no Orca, `orca worktree create --name <repo>-NNN-slug-ui
  --branch feat/NNN-slug-ui --base-branch feat/NNN-slug`, desanexado depois; nos outros modos,
  `.worktrees/ui` desanexado. Nos dois, `guard-install.sh ... ui` e `setup.sh`.
- `recrutar.sh uiux-reviewer <Nome>` (chave de `orca.papeis` fixada pelo usuário em 2026-12-08): worker
  Claude, tier capaz, nome "<Nome> · UIUX Reviewer" por `orca worktree set` antes do `worker-start`.
  No modo Maestri sai 2 dizendo que o papel é subagente.
Falsos em orca_falso.py: nenhum orca, maestri ou codex real.
"""

import json
import subprocess
from pathlib import Path

import pytest

from orca_falso import RAIZ, SK, Amb, rc, tem_par, valor_de

WORKTREE = SK / "scripts" / "worktree.sh"
RECRUTAR = SK / "scripts" / "recrutar.sh"
ROLE = SK / "agents" / "uiux-reviewer.md"
ORCA_MD = SK / "references" / "orca.md"
SLUG = "009-tela"
RESPOSTA = '{"id":"r1","ok":true,"result":{"task":{"id":"task_9"},"dispatch":{"dispatchId":"ctx_ui123"}}}\n'


# --- worktree ui ---


@pytest.fixture
def wamb(tmp_path):
    a = Amb(tmp_path)
    r = a.criar_repo()
    (r / "setup.sh").write_text("#!/bin/sh\ntouch .setup-rodou\n")
    subprocess.run(["git", "-C", str(r), "add", "-A"], check=True)
    subprocess.run(["git", "-C", str(r), "commit", "-q", "-m", "setup"], check=True)
    subprocess.run(["git", "-C", str(r), "branch", f"feat/{SLUG}"], check=True)
    return a


def wt(amb, *args, modo="orca"):
    return amb.rodar(["bash", str(WORKTREE), *args], SDD_MODO=modo)


def role(path):
    """Papel gravado: <git-dir>/sdd-role ou, se não existe, <worktree>/.sdd-role (E2 da 005)."""
    gd = subprocess.run(["git", "-C", str(path), "rev-parse", "--absolute-git-dir"], capture_output=True, text=True,
                        check=True).stdout.strip()
    f = Path(gd) / "sdd-role"
    if not f.is_file():
        f = Path(path) / ".sdd-role"
    return dict(l.split("=", 1) for l in f.read_text().splitlines() if "=" in l)


def anexado(path):
    return subprocess.run(["git", "-C", str(path), "symbolic-ref", "-q", "HEAD"], capture_output=True).returncode == 0


def worktrees(amb):
    out = subprocess.run(["git", "-C", str(amb.repo), "worktree", "list"], capture_output=True, text=True).stdout
    return out.splitlines()


def test_ui_no_orca_cria_com_a_convencao_e_termina_desanexado(wamb):
    r = wt(wamb, "ui", SLUG)
    rc(r, 0)
    cs = [c for c in wamb.orca() if c[:2] == ["worktree", "create"]]
    assert len(cs) == 1, wamb.orca()
    c = cs[0]
    assert tem_par(c, "--name", f"{wamb.repo.name}-{SLUG}-ui"), c
    assert tem_par(c, "--branch", f"feat/{SLUG}-ui"), c
    assert tem_par(c, "--base-branch", f"feat/{SLUG}"), c
    assert tem_par(c, "--environment", "local"), c
    caminho = Path(r.stdout.splitlines()[0])
    assert caminho.resolve() == (wamb.ws / valor_de(c, "--name")).resolve(), r.stdout
    assert not anexado(caminho), "o worktree do UIUX Reviewer precisa terminar desanexado"
    assert role(caminho)["role"] == "ui"
    assert (caminho / ".setup-rodou").exists(), "setup.sh não rodou no worktree ui"
    assert wamb.maestri() == []


@pytest.mark.parametrize("modo", ["subagente", "maestri"])
def test_ui_fora_do_orca_cria_worktrees_ui_sem_chamar_orca_nem_maestri(wamb, modo):
    r = wt(wamb, "ui", SLUG, modo=modo)
    rc(r, 0)
    esperado = wamb.repo / ".worktrees" / "ui"
    assert Path(r.stdout.splitlines()[0]).resolve() == esperado.resolve(), r.stdout
    assert not anexado(esperado)
    assert role(esperado)["role"] == "ui"
    assert (esperado / ".setup-rodou").exists()
    assert wamb.orca() == [], "fora do modo Orca o worktree.sh não chama o orca"
    assert wamb.maestri() == [], "o worktree.sh não mexe no Maestri"


@pytest.mark.parametrize("args", [["ui", SLUG, "--paths", "web/**"], ["ui", SLUG, "WP-01"], ["ui"]])
def test_ui_com_argumento_a_mais_ou_a_menos_sai_2_sem_criar(wamb, args):
    antes = worktrees(wamb)
    r = wt(wamb, *args)
    rc(r, 2)
    assert wamb.orca() == []
    assert worktrees(wamb) == antes


def test_ui_esta_na_ajuda(wamb):
    r = wt(wamb, "--help")
    rc(r, 0)
    assert "worktree.sh ui" in r.stdout, r.stdout


# --- recrutar ---


@pytest.fixture
def ramb(tmp_path):
    a = Amb(tmp_path)
    a.criar_repo()
    (a.repo / ".claude" / "specs").mkdir(parents=True)
    (a.repo / ".claude" / "specs" / "karazhan.json").write_text(
        json.dumps({"orca": {"tiers": {"claude/capaz": {"model": "opus-teste", "effort": "high"},
                                       "codex/capaz": {"model": "gpt-teste"}}}}))
    a.nota = tmp_path / "nota.md"
    a.nota.write_text("Orchestrator: Antonidas\nWP-01 — tela de filtro\n## UI\n- Rodar: npm run dev\n")
    a.responde("orchestration_worker-start", saida=RESPOSTA)
    return a


def recrutar(amb, nome="Cenarius", extra=(), modo="orca"):
    args = ["bash", str(RECRUTAR), "uiux-reviewer", nome, "--dir", str(amb.repo), "--nota", str(amb.nota),
            "--titulo", "009 WP-01", *extra]
    return amb.rodar(args, SDD_MODO=modo)


def chamadas(amb, sub):
    return [(i, c) for i, c in enumerate(amb.orca()) if c[:2] == sub]


def bloco_retorno():
    resto = ORCA_MD.read_text().split("## Retorno no Orca", 1)[1]
    bloco = resto.split("```")[1]
    return bloco.split("\n", 1)[1] if "\n" in bloco else bloco


def troca_sk(texto, link):
    return texto.replace("<SK>", str(link))


def test_uiux_reviewer_no_orca_sobe_worker_claude_com_o_rotulo(ramb):
    r = recrutar(ramb)
    rc(r, 0)
    assert r.stdout.splitlines()[:2] == ["Cenarius", "ctx_ui123"], r.stdout
    sets = chamadas(ramb, ["worktree", "set"])
    starts = chamadas(ramb, ["orchestration", "worker-start"])
    assert len(sets) == 1 and len(starts) == 1, ramb.orca()
    (i_set, s), (i_start, c) = sets[0], starts[0]
    assert i_set < i_start, "o nome vai no worktree antes do worker-start"
    assert tem_par(s, "--worktree", f"path:{ramb.repo.resolve()}") or tem_par(s, "--worktree", f"path:{ramb.repo}"), s
    assert tem_par(s, "--display-name", "Cenarius · UIUX Reviewer"), s
    assert tem_par(s, "--environment", "local"), s
    assert valor_de(c, "--agent") == "claude", c
    assert "--display-name" not in c, c
    assert tem_par(c, "--model", "opus-teste") and tem_par(c, "--effort", "high"), c
    assert "UIUX Reviewer" in (valor_de(c, "--task-title") or ""), c
    assert ramb.codex() == [], "worker Claude não consulta a regra do Codex"


def test_uiux_reviewer_nunca_sai_em_codex(ramb):
    rc(recrutar(ramb), 0)
    for _, c in chamadas(ramb, ["orchestration", "worker-start"]):
        assert valor_de(c, "--agent") != "codex", c


def test_falha_do_worktree_set_so_avisa(ramb):
    ramb.responde("worktree_set", saida="erro do orca\n", rc=1)
    r = recrutar(ramb)
    rc(r, 0)
    assert len(chamadas(ramb, ["orchestration", "worker-start"])) == 1, ramb.orca()
    assert "aviso" in r.stderr, r.stderr


def test_contingencia_claude_sai_2_sem_subir_worker(ramb):
    assert ROLE.is_file(), "falta agents/uiux-reviewer.md"
    r = recrutar(ramb, extra=["--contingencia-claude"])
    rc(r, 2)
    assert chamadas(ramb, ["orchestration", "worker-start"]) == []


def test_spec_file_comeca_pelo_role_e_traz_o_retorno(ramb):
    rc(recrutar(ramb), 0)
    (i, _), = chamadas(ramb, ["orchestration", "worker-start"])
    spec = ramb.arquivo_da_chamada(i)
    assert spec is not None, "spec-file não copiada"
    role = troca_sk(ROLE.read_text(), ramb.link)
    assert spec.startswith(role.rstrip("\n")), spec[:300]
    assert "<SK>" not in spec
    assert "## UI" in spec and "npm run dev" in spec, "a nota vem na spec-file"
    assert bloco_retorno().strip() in spec


def test_maestri_nao_ganha_o_papel(ramb):
    args = ["bash", str(RECRUTAR), "uiux-reviewer", "Cenarius", "--preset", "claude-capaz", "--dir", str(ramb.repo),
            "--nota", str(ramb.nota)]
    r = ramb.rodar(args, SDD_MODO="maestri")
    rc(r, 2)
    assert "subagente" in r.stderr, r.stderr
    assert ramb.maestri() == [], "o recrutar.sh não chama o maestri para o UIUX Reviewer"
    assert ramb.orca() == []


# --- testes de shell da WP ---


@pytest.mark.parametrize("nome", ["test_worktree_orca", "test_worktrees", "test_recrutar"])
def test_testes_de_shell_da_wp_existem(nome):
    # E4 da 005: os scripts rodam na etapa testes do wp-check.sh (tests/run.sh), não aqui.
    t = RAIZ / "tests" / f"{nome}.sh"
    assert t.is_file(), t
