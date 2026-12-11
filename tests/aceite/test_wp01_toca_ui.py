"""Oráculo de aceite da WP-01 (004-revisor-ui): gatilho `scripts/toca-ui.sh` (spec D1).

  toca-ui.sh [--spec <spec.md>] [--tasks <tasks.md>] [--base <branch>]
Roda na raiz do repo. Linha 1: `ui: sim|não`; linha 2: `motivos: ...` (`motivos: nenhum` no não).
Linha 3 (006-gatilho-ui): `indícios: ...`; palavra na spec é indício, não motivo.
Sai 0 nos dois casos, 2 em argumento inválido (sem stdout). Arquivos: `## Dentro` da spec, `Possui:`
do tasks.md e `git diff --name-only <base>...HEAD`; sem opção, `git ls-files`.
Repos de fixture em tmp; ambiente isolado de orca_falso.py (nenhum orca, maestri ou codex real).
"""

import subprocess

import pytest

from orca_falso import RAIZ, SK, Amb, rc

TOCA = SK / "scripts" / "toca-ui.sh"

SPEC_NEUTRA = """# Spec — 009-sync

## Objetivo

Sincronizar registros do banco com a API do fornecedor, a cada hora.

## Dentro

{dentro}

## Fora

- docs/
"""

EXT_FRONT = [".css", ".scss", ".sass", ".less", ".styl", ".pcss", ".jsx", ".tsx", ".vue", ".svelte", ".astro",
             ".mdx", ".hbs", ".handlebars", ".njk", ".liquid", ".twig", ".ejs", ".pug", ".erb", ".razor",
             ".cshtml", ".xib", ".storyboard", ".xaml"]
EXT_TEMPLATE = [".html", ".htm", ".j2", ".jinja", ".jinja2", ".mjml", ".eml"]
CAMINHOS = ["components", "ui", "pages", "views", "layouts", "styles", "theme", "themes", "screens", "widgets",
            "public", "static", "assets", "fonts", "icons", "locales", "i18n", "messages",
            "templates", "emails", "email", "relatorios", "relatorio", "reports", "report"]
ARQ_SISTEMA = ["tailwind.config.js", "postcss.config.cjs", "theme.yaml", "tokens.json", "cores.tokens.json",
               "DESIGN.md", "PRODUCT.md", "botao.stories.js", ".storybook/main.js"]
PALAVRAS = ["tela", "Relatório", "RELATORIO", "e-mail", "botão", "dashboard", "acessibilidade", "WCAG", "layout"]


@pytest.fixture
def amb(tmp_path):
    a = Amb(tmp_path)
    r = a.criar_repo()
    (r / "pkg").mkdir()
    (r / "pkg" / "sync.py").write_text("import json\n\n\ndef sincronizar(dados):\n    return json.dumps(dados)\n")
    git(a, "add", "-A")
    git(a, "commit", "-q", "-m", "sync")
    return a


def git(amb, *args):
    subprocess.run(["git", "-C", str(amb.repo), *args], check=True, capture_output=True)


def escreve(amb, rel, texto="x\n"):
    f = amb.repo / rel
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(texto)
    return f


def spec(amb, dentro=("pkg/sync.py",), extra=""):
    f = amb.tmp / "spec.md"
    f.write_text(SPEC_NEUTRA.format(dentro="\n".join(f"- {d}" for d in dentro)) + extra)
    return f


def tasks(amb, possui):
    f = amb.tmp / "tasks.md"
    f.write_text(
        "# Tasks\n\n<!--\n### WP-01 — <título>\n- Possui: web/exemplo.tsx\n-->\n\n"
        f"### WP-01 — coisa\n- Lane: planejado\n- Possui: {', '.join(possui)}\n"
    )
    return f


def toca(amb, *args):
    return amb.rodar(["bash", str(TOCA), *args], SDD_MODO="subagente")


def linhas(r):
    rc(r, 0)
    ls = r.stdout.splitlines()
    assert len(ls) >= 2, r.stdout
    assert ls[1].startswith("motivos: "), r.stdout
    return ls[0], ls[1]


def sim(r):
    l1, l2 = linhas(r)
    assert l1 == "ui: sim", r.stdout
    return l2


def nao(r):
    l1, l2 = linhas(r)
    assert l1 == "ui: não", r.stdout
    assert l2 == "motivos: nenhum", r.stdout


def test_script_existe():
    assert TOCA.is_file(), f"falta {TOCA.relative_to(RAIZ)}"


def test_email_html_em_python_da_sim(amb):
    escreve(amb, "pkg/envio.py",
            'from email.mime.text import MIMEText\n\n\ndef montar(corpo):\n    return MIMEText(corpo, "html")\n')
    l2 = sim(toca(amb, "--spec", str(spec(amb, ["pkg/envio.py"]))))
    assert "e-mail HTML" in l2, l2


def test_email_em_texto_puro_nao_conta(amb):
    escreve(amb, "pkg/envio.py",
            'from email.mime.text import MIMEText\n\n\ndef montar(corpo):\n    return MIMEText(corpo, "plain")\n')
    nao(toca(amb, "--spec", str(spec(amb, ["pkg/envio.py"]))))


def test_relatorio_html_por_to_html_da_sim(amb):
    escreve(amb, "pkg/resumo.py", "def gerar(df, destino):\n    destino.write_text(df.to_html(index=False))\n")
    l2 = sim(toca(amb, "--tasks", str(tasks(amb, ["pkg/resumo.py"]))))
    assert "relatório HTML" in l2, l2


def test_template_j2_da_sim(amb):
    escreve(amb, "pkg/modelo.j2", "<p>{{ total }}</p>\n")
    sim(toca(amb, "--tasks", str(tasks(amb, ["pkg/modelo.j2"]))))


@pytest.mark.parametrize("ext", EXT_FRONT + EXT_TEMPLATE)
def test_cada_extensao_da_sim(amb, ext):
    sim(toca(amb, "--tasks", str(tasks(amb, [f"pkg/arquivo{ext}"]))))


@pytest.mark.parametrize("seg", CAMINHOS)
def test_cada_caminho_da_sim(amb, seg):
    sim(toca(amb, "--tasks", str(tasks(amb, [f"pkg/{seg}/dados.txt"]))))


@pytest.mark.parametrize("nome", ARQ_SISTEMA)
def test_cada_arquivo_de_sistema_da_sim(amb, nome):
    sim(toca(amb, "--tasks", str(tasks(amb, [nome]))))


def test_python_de_tela_streamlit_da_sim(amb):
    escreve(amb, "pkg/painel_app.py", "import streamlit as st\n\nst.write('ok')\n")
    l2 = sim(toca(amb, "--tasks", str(tasks(amb, ["pkg/painel_app.py"]))))
    assert "streamlit" in l2, l2


def test_repo_so_python_sem_tela_da_nao(amb):
    nao(toca(amb, "--spec", str(spec(amb)), "--tasks", str(tasks(amb, ["pkg/sync.py"]))))


# E1 da 006-gatilho-ui: palavra sozinha não decide mais (vira indício, linha 3).
@pytest.mark.parametrize("palavra", PALAVRAS)
def test_palavra_na_spec_sozinha_da_nao(amb, palavra):
    s = spec(amb, extra=f"\n## Nota\n\nO pedido cita {palavra} uma vez.\n")
    nao(toca(amb, "--spec", str(s)))


def test_secao_ui_na_spec_da_sim(amb):
    s = spec(amb, extra="\n## UI\n\n- Superfície e modo: nenhuma · Read\n")
    l2 = sim(toca(amb, "--spec", str(s)))
    assert "## UI" in l2, l2


def test_base_le_o_diff_e_so_ele(amb):
    escreve(amb, "web/antigo.tsx", "export const A = 1\n")
    git(amb, "add", "-A")
    git(amb, "commit", "-q", "-m", "tela antiga")
    git(amb, "switch", "-q", "-c", "feat/009-sync")
    escreve(amb, "pkg/novo.py", "X = 1\n")
    git(amb, "add", "-A")
    git(amb, "commit", "-q", "-m", "só python")
    nao(toca(amb, "--base", "main"))
    escreve(amb, "pkg/styles/base.css", "body { margin: 0 }\n")
    git(amb, "add", "-A")
    git(amb, "commit", "-q", "-m", "css")
    sim(toca(amb, "--base", "main"))


def test_sem_opcao_varre_os_arquivos_rastreados(amb):
    nao(toca(amb))
    escreve(amb, "web/App.vue", "<template><p>oi</p></template>\n")
    git(amb, "add", "-A")
    git(amb, "commit", "-q", "-m", "vue")
    sim(toca(amb))


def test_app_so_conta_com_package_json(amb):
    t = str(tasks(amb, ["app/rotas.txt"]))
    nao(toca(amb, "--tasks", t))
    escreve(amb, "package.json", '{"name": "x"}\n')
    sim(toca(amb, "--tasks", t))


@pytest.mark.parametrize(
    "args",
    [
        ["--xyz"],
        ["--spec"],
        ["--spec", "/nao/existe/spec.md"],
        ["--tasks", "/nao/existe/tasks.md"],
        ["--base", "branch-que-nao-existe"],
    ],
)
def test_argumento_invalido_sai_2_sem_stdout(amb, args):
    r = toca(amb, *args)
    rc(r, 2)
    assert r.stdout == "", r.stdout


def test_help_sai_0(amb):
    r = toca(amb, "--help")
    rc(r, 0)
    assert r.stdout.startswith("uso:"), r.stdout


def test_teste_de_shell_existe_e_passa():
    t = RAIZ / "tests" / "test_toca_ui.sh"
    assert t.is_file(), "falta tests/test_toca_ui.sh"
    r = subprocess.run(["bash", str(t)], cwd=RAIZ, capture_output=True, text=True, timeout=300)
    assert r.returncode == 0, r.stdout[-1500:] + r.stderr[-1500:]
