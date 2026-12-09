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
# o prefixo antigo eng deixou de existir
assert_exit 2 bash $S eng --em-uso /dev/null
# modo orca: nomes em uso vêm do displayName do worker-list (com --environment local) e do --em-uso; maestri não é consultado
mkdir -p $TMP/orca-pick
cat > $TMP/orca-pick/orca <<'SH'
#!/bin/sh
printf '%s\n' "$*" >> "$TMP/orca-pick/chamadas"
[ "$1 $2" = "orchestration worker-list" ] && printf '{"ok":true,"result":{"workers":[{"displayName":"Grom · Builder","dispatchId":"ctx_1"}]}}\n'
exit 0
SH
printf '#!/bin/sh\necho chamado >> "$TMP/orca-pick/maestri-chamado"\necho Durotan\n' > $TMP/orca-pick/maestri
chmod +x $TMP/orca-pick/orca $TMP/orca-pick/maestri
printf '| Saurfang | Builder |\n' > $TMP/equipe-orca.md
out=$(PATH="$TMP/orca-pick:$PATH" SDD_MODO=orca SDD_SEED=1 bash $S bld --em-uso $TMP/equipe-orca.md); assert_eq "Durotan" "$out" "orca: worker-list e equipe.md em uso"
assert_contains "$(cat $TMP/orca-pick/chamadas)" "orchestration worker-list --environment local" "worker-list com --environment local"
[ ! -e $TMP/orca-pick/maestri-chamado ] || fail "modo orca consultou o maestri"
# worker-list falhando ou com saída inválida não derruba o sorteio
printf '#!/bin/sh\necho "nao e json"\nexit 1\n' > $TMP/orca-pick/orca
out=$(PATH="$TMP/orca-pick:$PATH" SDD_MODO=orca SDD_SEED=1 bash $S bld --em-uso /dev/null); assert_eq "Grom" "$out" "worker-list falhando"
