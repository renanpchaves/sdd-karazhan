"""Oráculo de aceite da WP-03 (002-licoes-em-script): recrutar e esperar por script.

Um `maestri` falso no começo do PATH registra cada chamada (argumentos separados por NUL,
um arquivo por chamada) e devolve telas de fixture no `check`, uma por chamada, repetindo
a última. O `maestri` real nunca roda. HOME temporário. Só stdlib e pytest.
"""

import json
import os
import subprocess
from pathlib import Path

import pytest

RAIZ = Path(__file__).resolve().parents[2]
SK = RAIZ / "skills" / "sdd-karazhan"
RECRUTAR = SK / "scripts" / "recrutar.sh"
ESPERA = SK / "scripts" / "espera.sh"
CFG = SK / "config.json"

FALSO = r"""#!/bin/bash
d="$FAKE_DIR"
mkdir -p "$d/calls"
n=$(ls "$d/calls" | wc -l | tr -d ' ')
printf '%s\0' "$@" > "$d/calls/$(printf '%06d' $((n + 1)))"
sub="$1"
if [ "$sub" = recruit ] && [ -n "${FAKE_EXCLUDE:-}" ]; then
  if grep -qx '.maestri/' "$FAKE_EXCLUDE" 2>/dev/null; then : > "$d/exclude_antes_do_recruit"; fi
fi
case "$sub" in
  check)
    k=$(cat "$d/nchecks" 2>/dev/null || echo 0); k=$((k + 1)); echo "$k" > "$d/nchecks"
    total=$(ls "$d/telas" | wc -l | tr -d ' ')
    [ "$k" -le "$total" ] || k="$total"
    cat "$d/telas/$(printf '%03d' "$k")"
    ;;
  recruit)
    if [ -f "$d/recruit.out" ]; then cat "$d/recruit.out"; else echo "Recruited $2"; fi
    ;;
esac
if [ -f "$d/rc.$sub" ]; then exit "$(cat "$d/rc.$sub")"; fi
exit 0
"""

# Medidos no maestri check em 2026-12-07.
PRONTO = "› \n\n  ← for agents · ? for shortcuts\n"  # Codex ocioso
PRONTO_CLAUDE = (
    "◐ medium · /effort\n"
    "❯ Try \"fix lint errors\"\n"
    "⏵⏵ auto mode on (shift+tab to cycle) · ← 2 agents\n"
)
OCUPADO = "✻ Pensando…\n⏵⏵ auto mode on (shift+tab to cycle) · esc to interrupt · ← 2 agents\n"
TRUST_CLAUDE = (
    "Do you trust the files in this folder?\n"
    "  1. Yes, proceed\n❯ 2. No, exit\nMARCA-TRUST-CLAUDE\n"
)
TRUST_CODEX = (
    "Do you trust the contents of this directory?\n"
    "› 1. Yes, continue\n  2. No, quit\nPress enter to continue\n"
)
UPDATE_CODEX = "✨ Update available! 0.9 -> 1.0\n› 1. Update now\n  2. Skip\n  3. Skip until next version\n"
HOOKS = (
    "Hooks need review\n"
    "2 hooks are new or changed.\n"
    "Hooks can run outside the sandbox after you trust them.\n"
    "› 1. Review hooks\n"
    "  2. Trust all and continue\n"
    "  3. Continue without trusting (hooks won't run)\n"
    "enter confirm · esc skip\n"
    "MARCA-HOOKS\n"
)
HOOKS_SEM_SAIDA = (
    "Hooks need review\n"
    "Hooks can run outside the sandbox after you trust them.\n"
    "› 1. Review hooks\n"
    "  2. Trust all and continue\n"
    "MARCA-HOOKS-SEM-SAIDA\n"
)
DESCONHECIDA = "Choose the text style\n› 1. Dark mode\n  2. Light mode\nMARCA-DESCONHECIDA\n"

ICONES = {
    "Architect": ("pencil.and.ruler", "purple"),
    "Builder": ("hammer", "orange"),
    "Reviewer": ("shield.checkered", "red"),
    "Git Manager": ("gearshape", "cyan"),
}


class Amb:
    def __init__(self, tmp: Path):
        self.tmp = tmp
        self.fake = tmp / "fake"
        (self.fake / "telas").mkdir(parents=True)
        fbin = tmp / "bin"
        fbin.mkdir()
        (fbin / "maestri").write_text(FALSO)
        (fbin / "maestri").chmod(0o755)
        home = tmp / "home"
        home.mkdir()
        self.repo = tmp / "repo"
        self.repo.mkdir()
        subprocess.run(["git", "init", "-q"], cwd=self.repo, check=True)
        self.exclude = Path(
            subprocess.run(
                ["git", "rev-parse", "--absolute-git-dir"], cwd=self.repo, capture_output=True, text=True, check=True
            ).stdout.strip()
        ) / "info" / "exclude"
        self.nota = tmp / "nota.txt"
        self.nota.write_text("Orchestrator: Antonidas · Git Manager: Gazlowe\nlinha 2 com acento é\n\n")
        self.env = dict(os.environ)
        self.env.update(
            {"HOME": str(home), "PATH": f"{fbin}{os.pathsep}{os.environ.get('PATH', '')}", "FAKE_DIR": str(self.fake)}
        )
        self.env["FAKE_EXCLUDE"] = str(self.exclude)
        self.env.pop("SDD_SK_LINK", None)
        # 003-orca (D1): este oráculo é do ramo Maestri; força o modo, também dentro de uma sessão do Orca.
        self.env["SDD_MODO"] = "maestri"

    def telas(self, *textos):
        for i, t in enumerate(textos, 1):
            (self.fake / "telas" / f"{i:03d}").write_text(t)

    def chamadas(self):
        d = self.fake / "calls"
        if not d.exists():
            return []
        return [f.read_bytes().decode().split("\0")[:-1] for f in sorted(d.iterdir())]

    def asks(self):
        return [c for c in self.chamadas() if c and c[0] == "ask"]

    def recrutar(self, papel="Builder", nome="Grom", extra=None, timeout="3"):
        args = [
            "bash", str(RECRUTAR), papel, nome, "--preset", "cc", "--dir", str(self.repo),
            "--nota", str(self.nota), "--timeout", timeout, "--intervalo", "0.05",
        ]
        if extra is not None:
            args = ["bash", str(RECRUTAR), *extra]
        return subprocess.run(args, env=self.env, capture_output=True, text=True, timeout=60)

    def espera(self, nome="Grom", timeout="3"):
        return subprocess.run(
            ["bash", str(ESPERA), nome, "--timeout", timeout, "--intervalo", "0.05"],
            env=self.env, capture_output=True, text=True, timeout=60,
        )


@pytest.fixture
def amb(tmp_path):
    return Amb(tmp_path)


def rc(r, esperado):
    assert r.returncode == esperado, f"rc={r.returncode}, esperado {esperado}; stdout={r.stdout!r} stderr={r.stderr!r}"


def test_tabela_do_config():
    m = json.loads(CFG.read_text())["maestri"]
    assert (m["janela"], m["intervalo"], m["timeout_recrutar"], m["timeout_espera"]) == (25, 2, 90, 900)
    assert m["ocupado"] == ["esc to interrupt", "Working"]
    assert m["pronto"] == ["? for shortcuts", "context left", "shift+tab to cycle"]
    telas = [(t["id"], t["todos"], t["teclas"]) for t in m["telas"]]
    assert telas == [
        ("hooks_codex", ["Hooks need review", "Continue without trusting"], "\\e[B\\e[B\\n"),
        ("trust_claude", ["trust", "No, exit"], "\\e[B\\n"),
        ("trust_codex", ["trust", "No, quit"], "\\n"),
        ("update_codex", ["Update available", "Skip"], "\\e[B\\n"),
    ]
    assert json.loads(CFG.read_text())["bld_max"] == 3, "chaves antigas do config continuam"


@pytest.mark.parametrize("papel", list(ICONES))
def test_recruit_com_role_icone_e_cor_do_papel(amb, papel):
    amb.telas(PRONTO)
    r = amb.recrutar(papel=papel)
    rc(r, 0)
    assert r.stdout == "Grom\n"
    icone, cor = ICONES[papel]
    rec = [c for c in amb.chamadas() if c[0] == "recruit"]
    assert rec == [
        ["recruit", "Grom", "--preset", "cc", "--role", papel, "--dir", str(amb.repo), "--icon", icone, "--color", cor]
    ]


def test_nome_final_com_numero_vale_para_nota_connect_e_check(amb):
    (amb.fake / "recruit.out").write_text('Recruited "Grom #2" (name was taken)\n')
    amb.telas(PRONTO)
    r = amb.recrutar()
    rc(r, 0)
    assert r.stdout == "Grom #2\n"
    ch = amb.chamadas()
    assert [c[:4] for c in ch if c[0] == "note"] == [["note", "create", "--name", "tasks-Grom #2"]]
    assert [c for c in ch if c[0] == "connect"] == [["connect", "Grom #2", "tasks-Grom #2"]]
    checks = [c for c in ch if c[0] == "check"]
    assert checks and all(c == ["check", "Grom #2"] for c in checks)


def test_nota_com_name_e_conteudo_do_arquivo(amb):
    amb.telas(PRONTO)
    rc(amb.recrutar(), 0)
    notas = [c for c in amb.chamadas() if c[0] == "note"]
    assert notas == [["note", "create", "--name", "tasks-Grom", amb.nota.read_text().rstrip("\n")]]


def test_ordem_exclude_recruit_note_connect_check(amb):
    amb.telas(PRONTO)
    rc(amb.recrutar(), 0)
    assert (amb.fake / "exclude_antes_do_recruit").exists(), ".maestri/ não estava no exclude antes do recruit"
    subs = [c[0] for c in amb.chamadas()]
    primeiros = []
    for s in subs:
        if s not in primeiros:
            primeiros.append(s)
    assert primeiros[:4] == ["recruit", "note", "connect", "check"], subs


def test_maestri_uma_vez_no_exclude_comum_tambem_de_worktree(amb):
    amb.exclude.parent.mkdir(parents=True, exist_ok=True)
    amb.exclude.write_text("# do usuário\n.worktrees/\n")
    autor = dict(amb.env)
    for k in ("GIT_AUTHOR_NAME", "GIT_COMMITTER_NAME"):
        autor[k] = "Teste"
    for k in ("GIT_AUTHOR_EMAIL", "GIT_COMMITTER_EMAIL"):
        autor[k] = "teste@example.com"
    subprocess.run(["git", "commit", "-q", "--no-gpg-sign", "--allow-empty", "-m", "i"], cwd=amb.repo, env=autor, check=True)
    wt = amb.repo / ".worktrees" / "WP-01"
    subprocess.run(["git", "worktree", "add", "-q", "-b", "feat/x-WP-01", str(wt)], cwd=amb.repo, check=True)
    amb.telas(PRONTO)
    for _ in range(2):
        r = amb.recrutar(extra=["Builder", "Grom", "--preset", "cc", "--dir", str(wt), "--nota", str(amb.nota),
                                "--timeout", "3", "--intervalo", "0.05"])
        rc(r, 0)
    linhas = amb.exclude.read_text().splitlines()
    assert linhas.count(".maestri/") == 1, linhas
    assert "# do usuário" in linhas and ".worktrees/" in linhas


def test_trust_do_claude_manda_seta_e_enter_uma_vez(amb):
    amb.telas(OCUPADO, TRUST_CLAUDE, PRONTO)
    r = amb.recrutar()
    rc(r, 0)
    assert amb.asks() == [["ask", "Grom", "--raw", "\\e[B\\n"]]


def test_update_e_trust_do_codex_mandam_as_teclas_da_tabela(amb):
    amb.telas(UPDATE_CODEX, TRUST_CODEX, PRONTO)
    r = amb.recrutar(papel="Reviewer", nome="Uther")
    rc(r, 0)
    assert amb.asks() == [["ask", "Uther", "--raw", "\\e[B\\n"], ["ask", "Uther", "--raw", "\\n"]]


def test_hooks_do_codex_segue_sem_confiar(amb):
    amb.telas(HOOKS, PRONTO)
    r = amb.recrutar(papel="Reviewer", nome="Uther")
    rc(r, 0)
    assert amb.asks() == [["ask", "Uther", "--raw", "\\e[B\\e[B\\n"]]


def test_hooks_sem_continuar_sem_confiar_sai_4_sem_tecla(amb):
    amb.telas(HOOKS_SEM_SAIDA)
    r = amb.recrutar(papel="Reviewer", nome="Uther", timeout="1")
    rc(r, 4)
    assert amb.asks() == []
    assert r.stdout.splitlines()[0] == "Uther"
    assert "MARCA-HOOKS-SEM-SAIDA" in r.stderr


def test_claude_ocioso_pelo_shift_tab_e_ocupado_vence(amb):
    amb.telas(OCUPADO, OCUPADO, PRONTO_CLAUDE)
    r = amb.recrutar()
    rc(r, 0)
    assert amb.asks() == []
    assert len([c for c in amb.chamadas() if c[0] == "check"]) >= 4


def test_tela_desconhecida_sai_4_sem_tecla_com_as_linhas(amb):
    amb.telas(DESCONHECIDA)
    r = amb.recrutar(timeout="1")
    rc(r, 4)
    assert amb.asks() == []
    assert r.stdout.splitlines()[0] == "Grom"
    assert "MARCA-DESCONHECIDA" in r.stderr
    subs = [c[0] for c in amb.chamadas()]
    assert "note" in subs and "connect" in subs, "nota e connect antes da leitura da tela"


def test_tela_tratada_que_volta_sai_4(amb):
    amb.telas(TRUST_CLAUDE)
    r = amb.recrutar()
    rc(r, 4)
    assert amb.asks() == [["ask", "Grom", "--raw", "\\e[B\\n"]]
    assert "MARCA-TRUST-CLAUDE" in r.stderr


def test_ocupado_ate_o_timeout_sai_5(amb):
    amb.telas(OCUPADO)
    r = amb.recrutar(timeout="1")
    rc(r, 5)
    assert amb.asks() == []
    assert r.stdout.splitlines()[0] == "Grom"


def test_tela_velha_acima_da_janela_e_ignorada(amb):
    velha = TRUST_CLAUDE + HOOKS + "".join(f"saída {i}\n" for i in range(40))
    amb.telas(velha + PRONTO)
    r = amb.recrutar()
    rc(r, 0)
    assert amb.asks() == []


@pytest.mark.parametrize(
    "extra",
    [
        ["Recon", "Grom", "--preset", "cc", "--dir", "{repo}", "--nota", "{nota}"],
        ["Builder", "Grom", "--preset", "cc", "--dir", "{repo}", "--nota", "{tmp}/nao-existe.txt"],
        ["Builder", "Grom", "--preset", "cc", "--dir", "{tmp}/sem-git", "--nota", "{nota}"],
        ["Builder", "Grom", "--dir", "{repo}", "--nota", "{nota}"],
        ["Builder", "Grom", "--preset", "cc", "--dir", "{repo}", "--nota", "{nota}", "--timeout", "dez"],
        ["Builder"],
    ],
)
def test_argumento_invalido_sai_2_sem_chamar_o_maestri(amb, extra):
    (amb.tmp / "sem-git").mkdir()
    args = [a.format(repo=amb.repo, nota=amb.nota, tmp=amb.tmp) for a in extra]
    r = amb.recrutar(extra=args)
    rc(r, 2)
    assert amb.chamadas() == []


def test_recruit_que_falha_sai_3_sem_nota(amb):
    (amb.fake / "rc.recruit").write_text("1")
    (amb.fake / "recruit.out").write_text("erro do maestri\n")
    amb.telas(PRONTO)
    r = amb.recrutar()
    rc(r, 3)
    assert [c[0] for c in amb.chamadas()] == ["recruit"]


def test_espera_ocupado_e_depois_pronto_sai_0_sem_tecla(amb):
    amb.telas(OCUPADO, OCUPADO, PRONTO)
    r = amb.espera()
    rc(r, 0)
    assert amb.asks() == []
    assert "? for shortcuts" in r.stdout
    assert len([c for c in amb.chamadas() if c[0] == "check"]) >= 4, "ocioso pede duas leituras seguidas em pronto"


def test_espera_timeout_ocupado_sai_5(amb):
    amb.telas(OCUPADO)
    r = amb.espera(timeout="1")
    rc(r, 5)
    assert amb.asks() == []


@pytest.mark.parametrize("tela,marca", [(TRUST_CLAUDE, "MARCA-TRUST-CLAUDE"), (DESCONHECIDA, "MARCA-DESCONHECIDA")])
def test_espera_tela_da_tabela_ou_desconhecida_sai_4_sem_tecla(amb, tela, marca):
    amb.telas(tela)
    r = amb.espera(timeout="1")
    rc(r, 4)
    assert amb.asks() == []
    assert marca in r.stderr


def test_help_dos_dois_sai_0(amb):
    for s in (RECRUTAR, ESPERA):
        r = subprocess.run(["bash", str(s), "--help"], env=amb.env, capture_output=True, text=True, timeout=30)
        assert r.returncode == 0, s
        assert r.stdout.startswith("uso:"), s
    assert amb.chamadas() == []


def test_suite_tem_os_dois_testes():
    # E3 da 005-endurecer: a suíte inteira roda na etapa testes do wp-check.sh (tests/run.sh), não
    # dentro do oráculo. Aqui fica o que ela garantia além do exit 0, conferido no texto.
    from pathlib import Path

    raiz = Path(__file__).resolve().parents[2]
    lib = (raiz / "tests" / "lib.sh").read_text()
    assert 'SDD_SK_LINK="$TMP/' in lib, "tests/lib.sh sem o link da skill sob $TMP"
    assert 'PATH="$TMP/orca-falso:$TMP/maestri-falso:$PATH"' in lib, "tests/lib.sh sem orca e maestri falsos no PATH"
    for t in ("test_recrutar.sh", "test_espera.sh"):
        assert (raiz / "tests" / t).is_file(), t
