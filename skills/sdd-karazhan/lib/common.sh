#!/usr/bin/env bash
# Funções comuns dos scripts do sdd-karazhan. Uso: . "$(dirname "$0")/lib/common.sh"
set -eu

# Diretório da skill (pai de lib/), independente do cwd. CDPATH vazio e stdout do cd descartado:
# com CDPATH, cd de caminho relativo imprime o destino e ROOT ganharia uma linha a mais.
ROOT="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." >/dev/null && pwd)"
export ROOT

# sk_link: caminho do link estável para a raiz da skill (o inventario.sh o mantém).
# $SDD_SK_LINK se definida e não vazia; senão $HOME/.claude/sdd-karazhan/sk.
sk_link() {
  if [ -n "${SDD_SK_LINK:-}" ]; then
    printf '%s\n' "$SDD_SK_LINK"
  else
    printf '%s\n' "$HOME/.claude/sdd-karazhan/sk"
  fi
}

# com_prazo <segundos> <cmd...>: roda o comando num grupo de processos próprio e limita a captura ao prazo
# (consulta ao orca que trava não pode travar o script). No prazo, mata o grupo inteiro: um filho em
# segundo plano que segura o stdout não prende o $(...) de quem chamou. Se o comando sai antes e o grupo
# esvazia, volta na hora. Exit: o do comando; 124 se o prazo estourou com ele ainda rodando.
# Perl se houver (o timeout do macOS e o GNU esperam o filho que segura o stdout); senão timeout; senão sem prazo.
com_prazo() {
  local s="$1"
  shift
  if command -v perl >/dev/null 2>&1; then
    perl -MPOSIX=WNOHANG -MTime::HiRes=time,sleep -e '
      my $s = shift @ARGV;
      my $pid = fork;
      exit 127 unless defined $pid;
      if (!$pid) { setpgrp(0, 0); exec @ARGV or POSIX::_exit(127); }
      setpgrp($pid, $pid);
      my $fim = time + $s;
      my $rc;
      while (1) {
        if (!defined $rc && waitpid($pid, WNOHANG) == $pid) { $rc = $? }
        last if defined $rc && !kill(0, -$pid);
        if (time >= $fim) {
          kill "KILL", -$pid;
          if (!defined $rc) { waitpid($pid, 0); $rc = 124 << 8 }
          last;
        }
        sleep 0.02;
      }
      exit($rc & 127 ? 128 + ($rc & 127) : $rc >> 8);
    ' "$s" "$@"
  elif command -v timeout >/dev/null 2>&1; then
    timeout "$s" "$@"
  else
    "$@"
  fi
}

# Prazo, em segundos, de cada consulta ao orca ($SDD_ORCA_PRAZO, padrão 10).
orca_prazo() { printf '%s\n' "${SDD_ORCA_PRAZO:-10}"; }

# sdd_modo: imprime orca, maestri ou subagente (spec 003, D1). A primeira regra que vale decide:
# 1. SDD_MODO com valor válido (orca|maestri|subagente); valor inválido é ignorado.
# 2. orca: ORCA_TERMINAL_HANDLE ou ORCA_WORKSPACE_ID não vazia, orca no PATH e `orca status` saindo 0.
# 3. maestri: maestri no PATH e `maestri list` saindo 0.
# 4. subagente: os demais casos.
sdd_modo() {
  case "${SDD_MODO:-}" in
    orca|maestri|subagente) printf '%s\n' "$SDD_MODO"; return 0 ;;
  esac
  if { [ -n "${ORCA_TERMINAL_HANDLE:-}" ] || [ -n "${ORCA_WORKSPACE_ID:-}" ]; } &&
    command -v orca >/dev/null 2>&1 &&
    com_prazo "$(orca_prazo)" orca status --environment local </dev/null >/dev/null 2>&1; then
    echo orca
  elif command -v maestri >/dev/null 2>&1 && maestri list </dev/null >/dev/null 2>&1; then
    echo maestri
  else
    echo subagente
  fi
}

# die <msg> [código=2]: mensagem em stderr e sai.
die() {
  echo "${1:-erro}" >&2
  exit "${2:-2}"
}

# usage <texto>: imprime o texto e sai 0. Chamar quando o argumento for --help:
#   case "${1:-}" in -h|--help) usage "uso: x.sh <arg>" ;; esac
usage() {
  echo "$1"
  exit 0
}

# need <cmd...>: sai 2 nomeando o primeiro comando ausente.
need() {
  local c
  for c in "$@"; do
    command -v "$c" >/dev/null 2>&1 || die "comando obrigatório ausente: $c" 2
  done
}

# jqr <args>: jq -r sem CR (no Windows o jq emite CRLF). Usar para ler strings de JSON.
jqr() { jq -r "$@" | tr -d '\r'; }

# palavras (stdin): uma palavra por linha, em minúsculas. Tudo que não é letra ASCII separa,
# então o formato antigo prefixo-nome rende o nome, e "Grommash" não contém "grom" como palavra.
palavras() { LC_ALL=C tr -c 'A-Za-z' '\n' | LC_ALL=C tr 'A-Z' 'a-z' | grep -v '^$' || true; }

# capitalizar (stdin): inicial maiúscula em cada linha (bash 3.2 não tem ${var^}).
capitalizar() { awk '{ print toupper(substr($0, 1, 1)) substr($0, 2) }'; }

# dias_desde <YYYY-MM-DD>: imprime os dias inteiros entre a data e hoje.
# GNU date (Linux, Git Bash) com fallback BSD (macOS). Retorna 1 se a data for inválida.
dias_desde() {
  local ts agora
  ts="$(date -d "$1" +%s 2>/dev/null)" || ts="$(date -j -f %Y-%m-%d "$1" +%s 2>/dev/null)" || return 1
  agora="$(date +%s)"
  echo $(((agora - ts) / 86400))
}

# tem_dry_run: 0 se o ./run.sh do cwd passa --dry-run (spec 005, D9): uma linha do run.sh cita
# --dry-run fora de comentário, ou repassa "$@" e uma linha de *.py ou */*.py cita a flag fora de comentário.
tem_dry_run() {
  [ -f run.sh ] || return 1
  grep -q '^[^#]*--dry-run' run.sh && return 0
  grep -q '^[^#]*"\$@"' run.sh && grep -q '^[^#]*--dry-run' ./*.py ./*/*.py 2>/dev/null
}
