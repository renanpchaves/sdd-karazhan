. "$(dirname "$0")/lib.sh"; S=skills/sdd-karazhan/scripts/pick-name.sh
assert_exit 0 bash $S --help
assert_exit 2 bash $S xyz
out=$(SDD_SEED=1 bash $S bld --em-uso /dev/null); assert_eq "Grom" "$out" "primeiro livre com seed, inicial maiúscula, sem prefixo"
printf '| Grom | Builder |\n' > $TMP/equipe.md
out=$(SDD_SEED=1 bash $S bld --em-uso $TMP/equipe.md); assert_eq "Saurfang" "$out" "pula nome em uso"
# formato antigo (prefixo-nome) em equipe.md também conta como em uso
printf '| eng-grom | Builder |\n' > $TMP/antigo.md
out=$(SDD_SEED=1 bash $S bld --em-uso $TMP/antigo.md); assert_eq "Saurfang" "$out" "formato antigo em uso"
# palavra inteira: Grommash não ocupa Grom
printf '| Grommash | Builder |\n' > $TMP/parecido.md
out=$(SDD_SEED=1 bash $S bld --em-uso $TMP/parecido.md); assert_eq "Grom" "$out" "só palavra inteira"
printf '| Antonidas |\n| Jaina |\n| Aethas |\n| Khadgar |\n| Aegwynn |\n| Kelthuzad |\n' > $TMP/cheio.md
assert_exit 1 bash $S orch --em-uso $TMP/cheio.md
# várias fontes de nomes em uso, sem diferenciar maiúsculas; arquivo ausente não é erro
printf 'saurfang\n' > $TMP/sorteados.txt
out=$(SDD_SEED=1 bash $S bld --em-uso $TMP/equipe.md --em-uso $TMP/sorteados.txt --em-uso $TMP/nao-existe); assert_eq "Durotan" "$out" "várias fontes em uso"
# sem seed: sorteia um nome livre do pool
out=$(bash $S git --em-uso /dev/null); assert_contains "Gazlowe Gallywix Mekkatorque Thermaplugg Brann Sprocket" "$out" "sorteio dentro do pool"
# roster com maiúscula é normalizado (cópia da skill em $TMP, o roster real fica intacto)
cp -R skills/sdd-karazhan $TMP/sk; jq '.bld[0] = "Grom"' skills/sdd-karazhan/roster.json > $TMP/sk/roster.json
out=$(SDD_SEED=1 bash $TMP/sk/scripts/pick-name.sh bld --em-uso $TMP/equipe.md); assert_eq "Saurfang" "$out" "roster normalizado em minúsculas"
# pool ui: os dez Ancestrais
out=$(SDD_SEED=1 bash $S ui --em-uso /dev/null); assert_eq "Cenarius" "$out" "ui: primeiro Ancestral com seed"
printf '| Cenarius | UIUX Reviewer |\n' > $TMP/ui.md
out=$(SDD_SEED=1 bash $S ui --em-uso $TMP/ui.md); assert_eq "Aviana" "$out" "ui: pula Ancestral em uso"
out=$(bash $S ui --em-uso /dev/null); assert_contains "Cenarius Aviana Goldrinn Ashamane Ursoc Aessina Malorne Tortolla Agamaggan Ohnahra" "$out" "ui: sorteio dentro do pool"
assert_contains "$(bash $S --help)" "|ui>" "uso lista ui"
# o prefixo antigo eng deixou de existir
assert_exit 2 bash $S eng --em-uso /dev/null
# modo orca: JSON no formato real do Orca (2026-12-08). O worker-list não tem nome; o nome está no
# displayName do worktree (--display-name do worker-start) e no title do terminal de cada worker vivo.
mkdir -p $TMP/orca-pick
cat > $TMP/orca-pick/orca <<'SH'
#!/bin/sh
printf '%s\n' "$*" >> "$TMP/orca-pick/chamadas"
case "$1 $2" in
  "orchestration worker-list") cat <<'JSON'
{"ok":true,"result":{"workers":[
 {"dispatchId":"ctx_1","taskId":"task_1","state":"ready","outcome":"in_progress","liveness":"live","agent":"claude/claude-opus-5-5","terminal":"term_a","terminalState":"retained","workspace":"repo1::/ws/003-wp01","host":"local"},
 {"dispatchId":"ctx_2","taskId":"task_2","state":"succeeded","liveness":"live","agent":"codex/gpt","terminal":"term_b","terminalState":"reclaimable","workspace":"repo1::/ws/003-wp02","host":"local","autoReleaseAt":"2026-12-09T02:36:32Z"},
 {"dispatchId":"ctx_3","taskId":"task_3","state":"succeeded","liveness":"exited","terminal":"term_c","terminalState":"released","workspace":"repo1::/ws/003-wp03","host":"local"}]}}
JSON
  ;;
  "terminal list") cat <<'JSON'
{"id":"x","ok":true,"result":{"terminals":[
 {"handle":"term_a","title":"003 WP-01 Builder","worktreeId":"repo1::/ws/003-wp01","worktreePath":"/ws/003-wp01","agentIdentity":"claude"},
 {"handle":"term_b","title":"Uther · Reviewer","worktreeId":"repo1::/ws/003-wp02","worktreePath":"/ws/003-wp02","agentIdentity":"codex"},
 {"handle":"term_z","title":"Durotan","worktreeId":"repo1::/ws/outro","worktreePath":"/ws/outro","agentIdentity":"claude"}]}}
JSON
  ;;
  "worktree list") cat <<'JSON'
{"ok":true,"result":{"hostScope":"local","totalCount":4,"truncated":false,"worktrees":[
 {"id":"repo1::/ws/003-wp01","path":"/ws/003-wp01","displayName":"Grom · Builder","branch":"refs/heads/x"},
 {"id":"repo1::/ws/003-wp02","path":"/ws/003-wp02","displayName":"003-wp02","branch":"refs/heads/y"},
 {"id":"repo1::/ws/003-wp03","path":"/ws/003-wp03","displayName":"Orgrim · Builder","branch":"refs/heads/z"},
 {"id":"repo1::/ws/outro","path":"/ws/outro","displayName":"Cairne · Builder","branch":"refs/heads/w"}]}}
JSON
  ;;
esac
exit 0
SH
printf '#!/bin/sh\necho chamado >> "$TMP/orca-pick/maestri-chamado"\necho Durotan\n' > $TMP/orca-pick/maestri
chmod +x $TMP/orca-pick/orca $TMP/orca-pick/maestri
printf '| Saurfang | Builder |\n' > $TMP/equipe-orca.md
# Grom (worktree de worker vivo) e Saurfang (equipe.md) em uso; Durotan só num terminal sem worker e
# Orgrim só no worktree de worker exited não contam
out=$(PATH="$TMP/orca-pick:$PATH" SDD_MODO=orca SDD_SEED=1 bash $S bld --em-uso $TMP/equipe-orca.md); assert_eq "Durotan" "$out" "orca: worktree do worker vivo e equipe.md em uso"
# Uther: title do terminal de worker vivo
out=$(PATH="$TMP/orca-pick:$PATH" SDD_MODO=orca SDD_SEED=1 bash $S rev --em-uso /dev/null); assert_eq "Tirion" "$out" "orca: title do terminal em uso"
chamadas="$(cat $TMP/orca-pick/chamadas)"
assert_contains "$chamadas" "orchestration worker-list --environment local --json" "worker-list com --environment local"
assert_contains "$chamadas" "terminal list --environment local --json" "terminal list com --environment local"
assert_contains "$chamadas" "worktree list --environment local --json" "worktree list com --environment local"
[ ! -e $TMP/orca-pick/maestri-chamado ] || fail "modo orca consultou o maestri"
# worker-list falhando ou com saída inválida não derruba o sorteio e avisa em stderr
printf '#!/bin/sh\necho "nao e json"\nexit 1\n' > $TMP/orca-pick/orca
err=$(PATH="$TMP/orca-pick:$PATH" SDD_MODO=orca SDD_SEED=1 bash $S bld --em-uso /dev/null 2>&1 >/dev/null)
out=$(PATH="$TMP/orca-pick:$PATH" SDD_MODO=orca SDD_SEED=1 bash $S bld --em-uso /dev/null 2>/dev/null); assert_eq "Grom" "$out" "worker-list falhando"
assert_contains "$err" "aviso: orca orchestration worker-list falhou" "aviso em stderr"
# orca travado: o prazo (1 s) corta a consulta; folga de 60 s contra máquina carregada, longe dos 300 s sem prazo
printf '#!/bin/sh\nsleep 300\n' > $TMP/orca-pick/orca
ini=$(date +%s)
out=$(PATH="$TMP/orca-pick:$PATH" SDD_MODO=orca SDD_ORCA_PRAZO=1 SDD_SEED=1 bash $S bld --em-uso /dev/null 2>/dev/null); assert_eq "Grom" "$out" "orca travado"
[ $(( $(date +%s) - ini )) -lt 60 ] || fail "prazo da consulta ao orca não cortou"
# fake de tests/lib.sh: JSON vazio válido, sem aviso
err=$(SDD_MODO=orca SDD_SEED=1 bash $S bld --em-uso /dev/null 2>&1 >/dev/null); assert_eq "" "$err" "orca falso da suíte sem aviso"
# worker exited com displayName no próprio worker-list não ocupa o nome (mesmo filtro das três fontes)
cat > $TMP/orca-pick/orca <<'SH'
#!/bin/sh
[ "$1 $2" = "orchestration worker-list" ] &&
  echo '{"ok":true,"result":{"workers":[{"dispatchId":"ctx_9","liveness":"exited","displayName":"Grom · Builder"},{"dispatchId":"ctx_8","displayName":"Saurfang · Builder"}]}}'
exit 0
SH
out=$(PATH="$TMP/orca-pick:$PATH" SDD_MODO=orca SDD_SEED=1 bash $S bld --em-uso /dev/null); assert_eq "Grom" "$out" "displayName de worker exited não conta"
printf 'grom\n' > $TMP/so-grom.txt
out=$(PATH="$TMP/orca-pick:$PATH" SDD_MODO=orca SDD_SEED=1 bash $S bld --em-uso $TMP/so-grom.txt); assert_eq "Durotan" "$out" "displayName de worker sem liveness conta"
printf '#!/bin/sh\n[ "$1 $2" = "orchestration worker-list" ] && echo %s\nexit 0\n' \
  "'{\"ok\":true,\"result\":{\"workers\":[{\"liveness\":\"exited\",\"displayName\":\"Grom\"}]}}'" > $TMP/orca-pick/orca
out=$(PATH="$TMP/orca-pick:$PATH" SDD_MODO=orca SDD_SEED=1 bash $S bld --em-uso /dev/null); assert_eq "Grom" "$out" "repro do Reviewer: Grom encerrado volta a ficar livre"
# com_prazo (lib/common.sh) pelo caminho Perl: filho em segundo plano segurando o stdout não prende a captura
command -v perl >/dev/null 2>&1 || fail "perl ausente: o caminho principal do com_prazo não roda"
agora_ms() { perl -MTime::HiRes=time -e 'printf "%d\n", time * 1000'; }
ini=$(agora_ms)
out=$(bash -c '. "$1"; com_prazo 1 sh -c "sleep 30 & echo x"' _ skills/sdd-karazhan/lib/common.sh)
dur=$(( $(agora_ms) - ini ))
assert_eq "x" "$out" "com_prazo devolve a saída do comando"
[ "$dur" -lt 2500 ] || fail "com_prazo com filho segurando o stdout levou ${dur} ms no prazo de 1 s"
ini=$(agora_ms); rc=0
bash -c '. "$1"; com_prazo 1 sleep 30' _ skills/sdd-karazhan/lib/common.sh || rc=$?
assert_eq 124 "$rc" "com_prazo: prazo estourado sai 124"
[ $(( $(agora_ms) - ini )) -lt 2500 ] || fail "com_prazo não cortou o comando travado"
rc=0; out=$(bash -c '. "$1"; com_prazo 5 sh -c "echo ok; exit 3"' _ skills/sdd-karazhan/lib/common.sh) || rc=$?
assert_eq "ok 3" "$out $rc" "com_prazo preserva saída e exit do comando que termina a tempo"
