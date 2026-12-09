"""Ambiente falso comum aos oráculos da 003-orca (não é teste; o pytest não coleta).

- `orca` falso: grava cada chamada (argumentos separados por NUL, um arquivo por chamada) e copia
  o conteúdo de `--spec-file`/`--body-file` no momento da chamada. Responde pela chave do
  subcomando (`status`, `worktree_create`, `orchestration_worker-start`...): `out.<chave>` vira o
  stdout e `rc.<chave>` o código de saída. Sem `rc.worktree_create`, o `worktree create` cria um
  worktree git de verdade em `$FAKE_WS/<--name>` e responde o JSON com `result.worktree.path`.
- `maestri` e `codex` falsos: gravam as chamadas; `rc.maestri_list` e `out.codex` controlam a resposta.
- PATH só com os falsos, um diretório com links para `jq` e `git` e `/usr/bin:/bin:/usr/sbin:/sbin`:
  o `orca`, o `maestri` e o `codex` reais nunca rodam. HOME temporário; `ORCA_*` e `SDD_MODO` limpos.
Só stdlib.
"""

import json
import os
import shutil
import subprocess
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
SK = RAIZ / "skills" / "sdd-karazhan"

ORCA = r"""#!/bin/bash
d="$FAKE_DIR"
mkdir -p "$d/orca" "$d/arquivos"
n=$(ls "$d/orca" | wc -l | tr -d ' ')
id=$(printf '%06d' $((n + 1)))
printf '%s\0' "$@" > "$d/orca/$id"
prev=""
for a in "$@"; do
  case "$prev" in --spec-file|--body-file) cp "$a" "$d/arquivos/$id" 2>/dev/null || true ;; esac
  prev="$a"
done
case "$1" in status) chave=status ;; *) chave="$1_${2:-}" ;; esac
if [ "$chave" = worktree_create ] && [ ! -f "$d/rc.$chave" ]; then
  nome=""; branch=""; base=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --name) nome="$2"; shift ;;
      --branch) branch="$2"; shift ;;
      --base-branch) base="$2"; shift ;;
    esac
    shift
  done
  p="$FAKE_WS/$nome"
  git -C "$FAKE_REPO" worktree add -q -b "$branch" "$p" "$base" >&2 || exit 1
  printf '{"id":"x","ok":true,"result":{"worktree":{"path":"%s","branch":"refs/heads/%s"}}}\n' "$p" "$branch"
  exit 0
fi
[ -f "$d/out.$chave" ] && cat "$d/out.$chave"
[ -f "$d/rc.$chave" ] && exit "$(cat "$d/rc.$chave")"
exit 0
"""

MAESTRI = r"""#!/bin/bash
d="$FAKE_DIR"
mkdir -p "$d/maestri"
n=$(ls "$d/maestri" | wc -l | tr -d ' ')
printf '%s\0' "$@" > "$d/maestri/$(printf '%06d' $((n + 1)))"
[ -f "$d/out.maestri_$1" ] && cat "$d/out.maestri_$1"
[ -f "$d/rc.maestri_$1" ] && exit "$(cat "$d/rc.maestri_$1")"
exit 0
"""

CODEX = r"""#!/bin/bash
d="$FAKE_DIR"
mkdir -p "$d/codex"
n=$(ls "$d/codex" | wc -l | tr -d ' ')
printf '%s\0' "$@" > "$d/codex/$(printf '%06d' $((n + 1)))"
if [ -f "$d/out.codex" ]; then cat "$d/out.codex"; else echo '{"matchedRules":[]}'; fi
[ -f "$d/rc.codex" ] && exit "$(cat "$d/rc.codex")"
exit 0
"""

# Saídas reais do `codex execpolicy check` (Codex 0.174.0, 2026-12-08).
REGRA = (
    'prefix_rule(pattern=["orca", ["orchestration", "status", "skills"]], decision="allow", '
    'justification="Worker do Orca falando com o coordenador.")'
)
CODEX_COM_REGRA = (
    '{"matchedRules":[{"prefixRuleMatch":{"matchedPrefix":["orca","orchestration"],"decision":"allow",'
    '"justification":"Worker do Orca falando com o coordenador."}}],"decision":"allow"}\n'
)
CODEX_SEM_REGRA = '{"matchedRules":[]}\n'


class Amb:
    """Ambiente isolado. `falsos` escolhe quais comandos falsos entram no PATH."""

    def __init__(self, tmp: Path, falsos=("orca", "maestri", "codex")):
        self.tmp = tmp
        self.fake = tmp / "fake"
        self.fake.mkdir()
        self.ws = tmp / "workspaces"
        self.ws.mkdir()
        self.bin = tmp / "bin"
        self.bin.mkdir()
        for nome, corpo in (("orca", ORCA), ("maestri", MAESTRI), ("codex", CODEX)):
            if nome in falsos:
                (self.bin / nome).write_text(corpo)
                (self.bin / nome).chmod(0o755)
        ferr = tmp / "ferramentas"
        ferr.mkdir()
        for nome in ("jq", "git"):
            alvo = shutil.which(nome)
            assert alvo, f"{nome} ausente no PATH do teste"
            (ferr / nome).symlink_to(alvo)
        self.home = tmp / "home"
        self.home.mkdir()
        self.link = tmp / "sk-link"
        env = {k: v for k, v in os.environ.items() if not k.startswith("ORCA_") and k != "SDD_MODO"}
        env.update(
            {
                "HOME": str(self.home),
                "PATH": os.pathsep.join([str(self.bin), str(ferr), "/usr/bin", "/bin", "/usr/sbin", "/sbin"]),
                "FAKE_DIR": str(self.fake),
                "FAKE_WS": str(self.ws),
                "SDD_SK_LINK": str(self.link),
                "SDD_SEED": "1",
            }
        )
        self.env = env
        self.repo = None

    # --- controle dos falsos ---
    def responde(self, chave, saida=None, rc=None):
        if saida is not None:
            (self.fake / f"out.{chave}").write_text(saida)
        if rc is not None:
            (self.fake / f"rc.{chave}").write_text(str(rc))

    def _chamadas(self, qual):
        d = self.fake / qual
        if not d.exists():
            return []
        return [f.read_bytes().decode().split("\0")[:-1] for f in sorted(d.iterdir())]

    def orca(self):
        return self._chamadas("orca")

    def maestri(self):
        return self._chamadas("maestri")

    def codex(self):
        return self._chamadas("codex")

    def arquivo_da_chamada(self, indice):
        """Conteúdo do --spec-file/--body-file da chamada `indice` (0-based) do orca."""
        f = self.fake / "arquivos" / f"{indice + 1:06d}"
        return f.read_text() if f.exists() else None

    # --- fixtures ---
    def criar_repo(self, nome="proj"):
        r = self.tmp / nome
        r.mkdir()
        g = ["git", "-C", str(r)]
        subprocess.run([*g, "init", "-q", "-b", "main"], check=True)
        for k, v in (("user.email", "teste@example.com"), ("user.name", "Teste"), ("commit.gpgsign", "false")):
            subprocess.run([*g, "config", k, v], check=True)
        (r / "README.md").write_text("x\n")
        subprocess.run([*g, "add", "-A"], check=True)
        subprocess.run([*g, "commit", "-q", "-m", "inicial"], check=True)
        self.repo = r
        self.env["FAKE_REPO"] = str(r)
        return r

    def rodar(self, args, cwd=None, timeout=120, **extra_env):
        env = dict(self.env)
        env.update(extra_env)
        return subprocess.run(
            args, cwd=cwd or self.repo or self.tmp, env=env, capture_output=True, text=True, timeout=timeout
        )


def tem_par(argv, opcao, valor):
    """argv contém `opcao valor` em posições vizinhas."""
    return any(argv[i] == opcao and argv[i + 1] == valor for i in range(len(argv) - 1))


def valor_de(argv, opcao):
    for i in range(len(argv) - 1):
        if argv[i] == opcao:
            return argv[i + 1]
    return None


def rc(r, esperado):
    assert r.returncode == esperado, f"rc={r.returncode}, esperado {esperado}; stdout={r.stdout!r} stderr={r.stderr!r}"


def config():
    return json.loads((SK / "config.json").read_text())
