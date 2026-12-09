"""Oráculo de aceite da WP-07 (003-orca): ajustes apontados na revisão da WP-05.

1. No Orca, o Architect trabalha no checkout do Orchestrator (D3, `--worktree current`). O nome de
   exibição é do worktree, então o `recrutar.sh` não chama `orca worktree set` para o Architect:
   renomearia o card do próprio Orchestrator. Os outros papéis seguem nomeando o próprio worktree.
2. `agents/git-manager.md`: no modo Orca, os worktrees saem do `worktree.sh` (`wp` e `rev`), e o
   `git worktree add` em `.worktrees/` fica restrito aos outros modos.
"""

import pytest

from orca_falso import SK, Amb, rc

RECRUTAR = SK / "scripts" / "recrutar.sh"
GIT_MANAGER = SK / "agents" / "git-manager.md"
RESPOSTA = '{"id":"r1","ok":true,"result":{"task":{"id":"task_9"},"dispatch":{"dispatchId":"ctx_abc123"}}}\n'


@pytest.fixture
def amb(tmp_path):
    a = Amb(tmp_path)
    a.criar_repo()
    (a.repo / ".claude" / "specs").mkdir(parents=True)
    a.nota = tmp_path / "nota.md"
    a.nota.write_text("Orchestrator: Antonidas\nWP-01 — coleta\n")
    a.responde("orchestration_worker-start", saida=RESPOSTA)
    return a


def recrutar(amb, papel, nome):
    args = ["bash", str(RECRUTAR), papel, nome, "--dir", str(amb.repo), "--nota", str(amb.nota), "--titulo", "003 WP-01"]
    return amb.rodar(args, SDD_MODO="orca")


def chamadas(amb, sub):
    return [c for c in amb.orca() if c[:2] == sub]


def test_architect_nao_renomeia_o_worktree_do_orchestrator(amb):
    r = recrutar(amb, "Architect", "Khadgar")
    rc(r, 0)
    assert chamadas(amb, ["worktree", "set"]) == [], amb.orca()
    assert len(chamadas(amb, ["orchestration", "worker-start"])) == 1, amb.orca()
    assert "ctx_abc123" in r.stdout


def test_builder_segue_nomeando_o_proprio_worktree(amb):
    rc(recrutar(amb, "Builder", "Grom"), 0)
    assert len(chamadas(amb, ["worktree", "set"])) == 1, amb.orca()


def test_git_manager_usa_worktree_sh_no_orca():
    texto = GIT_MANAGER.read_text()
    assert "worktree.sh wp" in texto, "git-manager.md sem worktree.sh wp"
    assert "worktree.sh rev" in texto, "git-manager.md sem worktree.sh rev"
    for linha in texto.splitlines():
        if "git worktree add" in linha:
            assert "Orca" in linha, f"git worktree add sem dizer que não vale no Orca: {linha}"
