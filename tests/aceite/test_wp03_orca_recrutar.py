"""Oráculo de aceite da WP-03 (003-orca): recrutar e delegar no Orca (D3, D5).

Modo Orca (SDD_MODO=orca), rodado no checkout principal (lê `.claude/specs/karazhan.json` do cwd):
  recrutar.sh <Papel> <Nome> --dir <worktree> --nota <arquivo> --titulo "<NNN WP-NN>"
              [--tier <tier>] [--contingencia-claude]
  delegar.sh <dispatchId> --wp <WP-NN> --nota <arquivo>
O papel vem de `orca.papeis` no config.json: {"forma": "worker|subagente", "familia": "claude|codex",
"tier": "...", "role": "<arquivo em agents/>"}. Falsos em orca_falso.py.
"""

import json
import os
import shutil
import subprocess
from pathlib import Path

import pytest

from orca_falso import CODEX_COM_REGRA, CODEX_SEM_REGRA, REGRA, SK, Amb, config, rc, tem_par, valor_de

RECRUTAR = SK / "scripts" / "recrutar.sh"
DELEGAR = SK / "scripts" / "delegar.sh"
ORCA_MD = SK / "references" / "orca.md"
BYPASS = ("--dangerously-bypass-approvals-and-sandbox", "--dangerously-bypass-hook-trust")
RESPOSTA = '{"id":"r1","ok":true,"result":{"task":{"id":"task_9"},"dispatch":{"dispatchId":"ctx_abc123"}}}\n'


def papeis():
    return config()["orca"]["papeis"]


def bloco_retorno():
    """Primeiro bloco cercado (```) depois do título `## Retorno no Orca` de references/orca.md."""
    texto = ORCA_MD.read_text()
    assert "## Retorno no Orca" in texto
    resto = texto.split("## Retorno no Orca", 1)[1]
    partes = resto.split("```")
    assert len(partes) >= 3, "sem bloco cercado em Retorno no Orca"
    bloco = partes[1].split("\n", 1)[1] if "\n" in partes[1] else partes[1]
    assert bloco.strip()
    return bloco


@pytest.fixture
def amb(tmp_path):
    a = Amb(tmp_path)
    a.criar_repo()
    (a.repo / ".claude" / "specs").mkdir(parents=True)
    a.nota = tmp_path / "nota.md"
    a.nota.write_text("Orchestrator: Antonidas\nWP-01 — coleta\nlinha com acento é\n")
    a.responde("orchestration_worker-start", saida=RESPOSTA)
    (a.fake / "out.codex").write_text(CODEX_COM_REGRA)
    return a


def karazhan(amb, tiers):
    (amb.repo / ".claude" / "specs" / "karazhan.json").write_text(json.dumps({"orca": {"tiers": tiers}}))


def recrutar(amb, papel="Builder", nome="Grom", extra=(), script=RECRUTAR):
    args = ["bash", str(script), papel, nome, "--dir", str(amb.repo), "--nota", str(amb.nota), "--titulo", "003 WP-01", *extra]
    return amb.rodar(args, SDD_MODO="orca")


def starts(amb):
    return [(i, c) for i, c in enumerate(amb.orca()) if c[:2] == ["orchestration", "worker-start"]]


def sets(amb):
    """Chamadas `orca worktree set` (o nome de exibição vai no worktree, não no worker-start)."""
    return [c for c in amb.orca() if c[:2] == ["worktree", "set"]]


def nome_no_worktree(amb, worktree, nome):
    s = [c for c in sets(amb) if tem_par(c, "--worktree", f"path:{worktree}")]
    assert len(s) == 1, amb.orca()
    assert tem_par(s[0], "--display-name", nome), s[0]
    assert tem_par(s[0], "--environment", "local"), s[0]


def unico_start(amb):
    s = starts(amb)
    assert len(s) == 1, amb.orca()
    return s[0]


def test_builder_sai_claude_e_reviewer_codex(amb):
    rc(recrutar(amb, "Builder", "Grom"), 0)
    rc(recrutar(amb, "Reviewer", "Uther"), 0)
    agentes = [valor_de(c, "--agent") for _, c in starts(amb)]
    assert agentes == ["claude", "codex"], agentes


def test_git_manager_subagente_nao_sobe_worker(amb):
    assert papeis()["Git Manager"]["forma"] == "subagente"
    r = recrutar(amb, "Git Manager", "Gazlowe")
    rc(r, 2)
    assert "subagente" in r.stderr
    assert starts(amb) == []


def test_tabela_orca_papeis(amb):
    p = papeis()
    assert (p["Builder"]["forma"], p["Builder"]["familia"]) == ("worker", "claude")
    assert (p["Reviewer"]["forma"], p["Reviewer"]["familia"]) == ("worker", "codex")
    assert (p["Git Manager"]["forma"], p["Git Manager"]["familia"], p["Git Manager"]["tier"]) == (
        "subagente", "claude", "barato")
    assert (p["uiux-reviewer"]["forma"], p["uiux-reviewer"]["familia"], p["uiux-reviewer"]["tier"]) == (
        "worker", "claude", "capaz")
    for nome in ("Architect", "Builder", "Reviewer"):
        assert (SK / "agents" / p[nome]["role"]).is_file(), nome


def test_papel_novo_na_tabela_e_recrutado_sem_mudar_codigo(amb):
    copia = amb.tmp / "skill"
    shutil.copytree(SK, copia, symlinks=True)
    cfg = json.loads((copia / "config.json").read_text())
    cfg["orca"]["papeis"]["Tester"] = {"forma": "worker", "familia": "claude", "tier": "capaz", "role": "tester.md"}
    (copia / "config.json").write_text(json.dumps(cfg))
    (copia / "agents" / "tester.md").write_text("# Tester\nPapel de teste em <SK>.\n")
    r = recrutar(amb, "Tester", "Nobundo", script=copia / "scripts" / "recrutar.sh")
    rc(r, 0)
    i, c = unico_start(amb)
    assert valor_de(c, "--agent") == "claude"
    assert "--display-name" not in c, c
    nome_no_worktree(amb, amb.repo, "Nobundo · Tester")
    assert amb.arquivo_da_chamada(i).startswith(f"# Tester\nPapel de teste em {amb.link}.")


def test_tier_do_karazhan_passa_model_e_effort(amb):
    tier = papeis()["Reviewer"]["tier"]
    karazhan(amb, {f"codex/{tier}": {"model": "gpt-teste", "effort": "high"}})
    rc(recrutar(amb, "Reviewer", "Uther"), 0)
    _, c = unico_start(amb)
    assert tem_par(c, "--model", "gpt-teste") and tem_par(c, "--effort", "high"), c


def test_tier_explicito_vence_o_da_tabela(amb):
    karazhan(amb, {"claude/barato": {"model": "haiku-teste"}})
    rc(recrutar(amb, "Builder", "Grom", extra=["--tier", "barato"]), 0)
    _, c = unico_start(amb)
    assert tem_par(c, "--model", "haiku-teste") and "--effort" not in c, c


def test_tier_sem_entrada_nao_passa_model(amb):
    karazhan(amb, {})
    rc(recrutar(amb, "Builder", "Grom"), 0)
    _, c = unico_start(amb)
    assert "--model" not in c and "--effort" not in c, c


@pytest.mark.parametrize("papel", ["Builder", "Reviewer"])
def test_nunca_passa_flag_de_bypass(amb, papel):
    karazhan(amb, {"claude/capaz": {"model": "m1", "effort": "high"}, "codex/capaz": {"model": "m2", "effort": "high"}})
    rc(recrutar(amb, papel, "Grom"), 0)
    for c in amb.orca():
        assert not any(b in a for a in c for b in BYPASS), c


def test_reviewer_confere_a_regra_de_execpolicy(amb):
    rc(recrutar(amb, "Reviewer", "Uther"), 0)
    assert amb.codex() == [
        ["execpolicy", "check", "--rules", f"{amb.home}/.codex/rules/default.rules", "orca", "orchestration", "check"]
    ]


def test_regra_ausente_avisa_com_a_linha_e_nao_grava_no_codex(amb):
    (amb.fake / "out.codex").write_text(CODEX_SEM_REGRA)
    r = recrutar(amb, "Reviewer", "Uther")
    rc(r, 0)
    assert "default.rules" in r.stderr and REGRA in r.stderr, r.stderr
    assert len(starts(amb)) == 1, "o aviso não impede o recrutamento"
    assert not (amb.home / ".codex").exists(), "o recrutar.sh nunca grava em ~/.codex"


def test_regra_presente_nao_avisa_e_arquivo_fica_igual(amb):
    regras = amb.home / ".codex" / "rules" / "default.rules"
    regras.parent.mkdir(parents=True)
    regras.write_text(REGRA + "\n")
    r = recrutar(amb, "Reviewer", "Uther")
    rc(r, 0)
    assert "prefix_rule" not in r.stderr, r.stderr
    assert regras.read_text() == REGRA + "\n"


def test_builder_claude_nao_consulta_o_codex(amb):
    rc(recrutar(amb, "Builder", "Grom"), 0)
    assert amb.codex() == []


def test_spec_file_role_nota_e_bloco_nesta_ordem(amb):
    rc(recrutar(amb, "Builder", "Grom"), 0)
    i, c = unico_start(amb)
    assert valor_de(c, "--spec-file"), c
    spec = amb.arquivo_da_chamada(i)
    role = (SK / "agents" / papeis()["Builder"]["role"]).read_text().replace("<SK>", str(amb.link)).rstrip("\n")
    assert spec.startswith(role), spec[:300]
    nota = amb.nota.read_text().rstrip("\n")
    bloco = bloco_retorno().rstrip("\n")
    assert nota in spec and bloco in spec
    assert spec.index(nota) > len(role) - 1 and spec.index(bloco) > spec.index(nota)


def test_argv_do_worker_start(amb):
    rc(recrutar(amb, "Builder", "Grom"), 0)
    _, c = unico_start(amb)
    assert "--display-name" not in c, c
    assert tem_par(c, "--task-title", "003 WP-01 Builder"), c
    assert tem_par(c, "--worktree", f"path:{amb.repo}"), c
    assert tem_par(c, "--environment", "local"), c
    assert "--json" in c, c
    nome_no_worktree(amb, amb.repo, "Grom · Builder")
    # o nome vai no worktree antes de o worker subir
    chamadas = amb.orca()
    i_set = next(i for i, x in enumerate(chamadas) if x[:2] == ["worktree", "set"])
    i_start = next(i for i, x in enumerate(chamadas) if x[:2] == ["orchestration", "worker-start"])
    assert i_set < i_start, chamadas


def test_falha_do_worktree_set_so_avisa(amb):
    # O worker-start recusa --display-name em worktree existente; o nome vai por `orca worktree set`,
    # que é cosmético: se falhar, o recrutamento segue com aviso no stderr.
    amb.responde("worktree_set", saida="erro do orca\n", rc=1)
    r = recrutar(amb, "Builder", "Grom")
    rc(r, 0)
    unico_start(amb)
    assert r.stderr.strip(), "falha do worktree set sem aviso"


def test_stdout_nome_e_dispatch_id(amb):
    r = recrutar(amb, "Builder", "Grom")
    rc(r, 0)
    assert r.stdout.splitlines()[:2] == ["Grom", "ctx_abc123"], r.stdout


def test_nenhum_maestri_no_modo_orca(amb):
    rc(recrutar(amb, "Builder", "Grom"), 0)
    rc(recrutar(amb, "Reviewer", "Uther"), 0)
    assert amb.maestri() == []


def test_falha_do_worker_start_sai_3(amb):
    amb.responde("orchestration_worker-start", saida="erro do orca\n", rc=1)
    r = recrutar(amb, "Builder", "Grom")
    rc(r, 3)
    assert "erro do orca" in r.stderr


@pytest.mark.parametrize(
    "args",
    [
        ["Mago", "Grom", "--dir", "{repo}", "--nota", "{nota}", "--titulo", "003 WP-01"],
        ["Builder", "Grom", "--nota", "{nota}", "--titulo", "003 WP-01"],
        ["Builder", "Grom", "--dir", "{repo}", "--nota", "{tmp}/nao-existe.md", "--titulo", "003 WP-01"],
        ["Builder", "Grom", "--dir", "{tmp}/sem-git", "--nota", "{nota}", "--titulo", "003 WP-01"],
        ["Builder", "Grom", "--dir", "{repo}", "--nota", "{nota}"],
        ["Builder"],
    ],
)
def test_argumento_invalido_sai_2_sem_chamar_o_orca(amb, args):
    (amb.tmp / "sem-git").mkdir()
    a = [x.format(repo=amb.repo, nota=amb.nota, tmp=amb.tmp) for x in args]
    r = amb.rodar(["bash", str(RECRUTAR), *a], SDD_MODO="orca")
    rc(r, 2)
    assert amb.orca() == [] and amb.codex() == []


def test_reviewer_so_vira_claude_com_contingencia(amb):
    rc(recrutar(amb, "Reviewer", "Uther"), 0)
    rc(recrutar(amb, "Reviewer", "Uther", extra=["--contingencia-claude"]), 0)
    agentes = [valor_de(c, "--agent") for _, c in starts(amb)]
    assert agentes == ["codex", "claude"], agentes


def test_spec_file_traz_o_bloco_de_orca_md_literal(amb):
    rc(recrutar(amb, "Reviewer", "Uther"), 0)
    i, _ = unico_start(amb)
    assert bloco_retorno().rstrip("\n") in amb.arquivo_da_chamada(i)


def test_delegar_manda_handoff_com_body_file(amb):
    r = amb.rodar(["bash", str(DELEGAR), "ctx_abc123", "--wp", "WP-02", "--nota", str(amb.nota)], SDD_MODO="orca")
    rc(r, 0)
    sends = [(i, c) for i, c in enumerate(amb.orca()) if c[:2] == ["orchestration", "send"]]
    assert len(sends) == 1, amb.orca()
    i, c = sends[0]
    assert tem_par(c, "--to", "dispatch:ctx_abc123"), c
    assert tem_par(c, "--type", "handoff"), c
    assert tem_par(c, "--subject", "WP-02"), c
    assert tem_par(c, "--environment", "local"), c
    assert "--body-file" in c and "--body" not in c, c
    assert amb.arquivo_da_chamada(i) == amb.nota.read_text()


@pytest.mark.parametrize(
    "args", [[], ["ctx_1"], ["ctx_1", "--wp", "WP-02"], ["ctx_1", "--wp", "WP-02", "--nota", "{tmp}/nao-existe.md"]]
)
def test_delegar_argumento_invalido_sai_2(amb, args):
    a = [x.format(tmp=amb.tmp) for x in args]
    r = amb.rodar(["bash", str(DELEGAR), *a], SDD_MODO="orca")
    rc(r, 2)
    assert amb.orca() == []


def test_delegar_falha_do_orca_sai_3(amb):
    amb.responde("orchestration_send", saida="erro no send\n", rc=1)
    r = amb.rodar(["bash", str(DELEGAR), "ctx_1", "--wp", "WP-02", "--nota", str(amb.nota)], SDD_MODO="orca")
    rc(r, 3)
    assert "erro no send" in r.stderr


def test_help_dos_dois_sai_0(amb):
    for s in (RECRUTAR, DELEGAR):
        r = amb.rodar(["bash", str(s), "--help"], SDD_MODO="orca")
        rc(r, 0)
        assert r.stdout.startswith("uso:"), s
    assert amb.orca() == []


def test_suite_tem_os_testes():
    # E3 da 005-endurecer: a suíte inteira roda na etapa testes do wp-check.sh (tests/run.sh), não
    # dentro do oráculo. Aqui fica o que ela garantia além do exit 0, conferido no texto.
    from pathlib import Path

    raiz = Path(__file__).resolve().parents[2]
    lib = (raiz / "tests" / "lib.sh").read_text()
    assert 'SDD_SK_LINK="$TMP/' in lib, "tests/lib.sh sem o link da skill sob $TMP"
    assert 'PATH="$TMP/orca-falso:$TMP/maestri-falso:$PATH"' in lib, "tests/lib.sh sem orca e maestri falsos no PATH"
    for t in ("test_recrutar.sh", "test_delegar.sh"):
        assert (raiz / "tests" / t).is_file(), t
