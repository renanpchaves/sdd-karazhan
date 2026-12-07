#!/usr/bin/env bash
# Funções comuns de recrutar.sh e espera.sh: tabela de telas do config.json, leitura e classe da tela.
# Uso, depois do common.sh: . "$(dirname "$0")/../lib/maestri.sh"
# Saídas usadas pelos scripts: 0 ok; 2 argumento inválido; 3 maestri falhou; 4 tela que pede decisão; 5 timeout.

MCFG="$ROOT/config.json"
SEP=$'\037'

# num_ok <texto>: verdadeiro se for número de segundos (inteiro ou fração, zero aceito).
num_ok() {
  local re='^([0-9]+([.][0-9]*)?|[.][0-9]+)$'
  [[ $1 =~ $re ]]
}

# agora: segundos desde a época, com milissegundos (bash 3.2 não tem EPOCHREALTIME).
agora() {
  if [ -n "${EPOCHREALTIME:-}" ]; then echo "$EPOCHREALTIME"; return; fi
  perl -MTime::HiRes=time -e 'printf "%.3f\n", time'
}

# maior_igual <a> <b>: verdadeiro se a >= b (números com fração).
maior_igual() { awk -v a="$1" -v b="$2" 'BEGIN { exit !(a + 0 >= b + 0) }'; }

# somar <a> <b>: imprime a + b.
somar() { awk -v a="$1" -v b="$2" 'BEGIN { printf "%.3f\n", a + b }'; }

# re_escape <texto>: escapa o texto para ERE.
re_escape() { printf '%s' "$1" | sed 's/[][\.*^$+?(){}|/]/\\&/g'; }

# m_carregar: lê a chave `maestri` do config.json para JANELA, INTERVALO, TIMEOUT_RECRUTAR,
# TIMEOUT_ESPERA, OCUPADO[], PRONTO[] e a tabela T_ID[], T_TEM[] (1 se tem teclas), T_TECLAS[], T_TODOS[]
# (trechos separados por \037).
m_carregar() {
  need jq
  [ -r "$MCFG" ] || die "config ausente: $MCFG" 2
  JANELA="$(jqr '.maestri.janela' "$MCFG")"
  INTERVALO="$(jqr '.maestri.intervalo' "$MCFG")"
  TIMEOUT_RECRUTAR="$(jqr '.maestri.timeout_recrutar' "$MCFG")"
  TIMEOUT_ESPERA="$(jqr '.maestri.timeout_espera' "$MCFG")"
  OCUPADO=()
  PRONTO=()
  T_ID=()
  T_TEM=()
  T_TECLAS=()
  T_TODOS=()
  local l id tem teclas todos
  while IFS= read -r l; do OCUPADO+=("$l"); done < <(jqr '.maestri.ocupado[]' "$MCFG")
  while IFS= read -r l; do PRONTO+=("$l"); done < <(jqr '.maestri.pronto[]' "$MCFG")
  while IFS= read -r id && IFS= read -r tem && IFS= read -r teclas && IFS= read -r todos; do
    T_ID+=("$id")
    T_TEM+=("$tem")
    T_TECLAS+=("$teclas")
    T_TODOS+=("$todos")
  done < <(jqr '.maestri.telas[] | .id,
      (if .teclas == null then "0" else "1" end),
      (.teclas // ""),
      (.todos | join("\u001f"))' "$MCFG")
}

# m_falhou <saída>: imprime a saída do maestri em stderr e sai 3.
m_falhou() {
  [ -z "$1" ] || printf '%s\n' "$1" >&2
  exit 3
}

# m_ler <nome>: TELA = últimas JANELA linhas de `maestri check`, sem CR e sem brancos finais. Sai 3 se o check falhar.
m_ler() {
  local out err rc=0
  err="$(mktemp)"
  out="$(maestri check "$1" 2>"$err")" || rc=$?
  if [ "$rc" -ne 0 ]; then
    out="$out$(cat "$err")"
    rm -f "$err"
    m_falhou "$out"
  fi
  rm -f "$err"
  # Sem CR e sem as linhas em branco finais (só espaço ou tab), e só então o recorte da janela.
  TELA="$(printf '%s\n' "$out" | tr -d '\r' \
    | awk '/^[ \t]*$/ { b = b $0 "\n"; next } { printf "%s%s\n", b, $0; b = "" }' \
    | tail -n "$JANELA")"
}

# tem_trecho <trecho>: verdadeiro se TELA contém o trecho (substring literal).
tem_trecho() {
  case "$TELA" in
    *"$1"*) return 0 ;;
  esac
  return 1
}

# m_classe: CLASSE = tela|ocupado|pronto|nada, nesta prioridade; IDX = índice da tela na tabela.
m_classe() {
  local i t ok todos
  CLASSE=nada
  IDX=-1
  i=0
  while [ "$i" -lt "${#T_ID[@]}" ]; do
    ok=1
    IFS="$SEP" read -r -a todos <<< "${T_TODOS[$i]}"
    for t in "${todos[@]}"; do
      tem_trecho "$t" || { ok=0; break; }
    done
    if [ "$ok" -eq 1 ]; then
      CLASSE=tela
      IDX=$i
      return 0
    fi
    i=$((i + 1))
  done
  # Tela parcial: o primeiro trecho de uma tela da tabela, sem os outros, é tela desconhecida (nada),
  # e nem ocupado nem pronto a mascaram (ex.: hooks sem `Continue without trusting`). Vale só para
  # primeiro trecho exclusivo de uma tela (`trust` abre duas e é palavra comum demais).
  local j primeiro outros
  i=0
  while [ "$i" -lt "${#T_ID[@]}" ]; do
    primeiro="${T_TODOS[$i]%%"$SEP"*}"
    outros=0
    j=0
    while [ "$j" -lt "${#T_ID[@]}" ]; do
      [ "$j" -ne "$i" ] && [ "${T_TODOS[$j]%%"$SEP"*}" = "$primeiro" ] && outros=1
      j=$((j + 1))
    done
    if [ "$outros" -eq 0 ] && [ "$primeiro" != "${T_TODOS[$i]}" ] && tem_trecho "$primeiro"; then
      return 0
    fi
    i=$((i + 1))
  done
  for t in "${OCUPADO[@]}"; do
    if tem_trecho "$t"; then CLASSE=ocupado; return 0; fi
  done
  for t in "${PRONTO[@]}"; do
    if tem_trecho "$t"; then CLASSE=pronto; return 0; fi
  done
  return 0
}

# m_esperar <nome> <timeout> <intervalo> <teclas: 1 manda as teclas da tabela, 0 nunca manda>
# Lê a tela a cada intervalo até ocioso (duas leituras seguidas em pronto) ou timeout; nenhuma
# leitura passa do prazo.
# Retorna 0 ocioso, 4 tela que pede decisão, 5 timeout; TELA fica com a última leitura.
# Sai 3 se um comando do maestri falhar.
m_esperar() {
  local nome="$1" timeout="$2" intervalo="$3" manda="$4"
  local fim prontos=0 tratadas=" " id out
  fim="$(somar "$(agora)" "$timeout")"
  while :; do
    m_ler "$nome"
    m_classe
    case "$CLASSE" in
      tela)
        id="${T_ID[$IDX]}"
        [ "$manda" = 1 ] || return 4
        [ "${T_TEM[$IDX]}" = 1 ] || return 4
        case "$tratadas" in *" $id "*) return 4 ;; esac
        out="$(maestri ask "$nome" --raw "${T_TECLAS[$IDX]}" 2>&1)" || m_falhou "$out"
        tratadas="$tratadas$id "
        prontos=0
        ;;
      pronto)
        prontos=$((prontos + 1))
        [ "$prontos" -lt 2 ] || return 0
        ;;
      *) prontos=0 ;;
    esac
    # A próxima leitura cairia depois do prazo: timeout agora, sem dormir nem ler de novo.
    if maior_igual "$(somar "$(agora)" "$intervalo")" "$fim"; then
      [ "$CLASSE" = nada ] && return 4
      return 5
    fi
    sleep "$intervalo"
  done
}

# m_linhas_stderr: imprime a última tela (até JANELA linhas) em stderr.
m_linhas_stderr() { printf '%s\n' "$TELA" >&2; }
