# Tasks — 002-licoes-em-script

<!--
### WP-01 — <título>
- Lane: planejado
- Dono: Builder
- Possui: <path/**, outro/arquivo.py>
- Fora de escopo: <paths de outros donos>
- Objetivo: <resultado, não receita>
- Aceite: <critério binário>
- Evidência: <o que volta como prova>
- Depende de: <WP-NN ou nenhuma>
-->

### WP-01 — raiz estável da skill no inventário
- Lane: pronto
- Dono: Builder
- Possui: skills/sdd-karazhan/scripts/inventario.sh, skills/sdd-karazhan/lib/common.sh, tests/lib.sh, tests/test_inventario.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/hooks/**, hooks/**, skills/sdd-karazhan/agents/**, skills/sdd-karazhan/scripts/wp-check.sh
- Objetivo: `inventario.sh` cria ou corrige o link estável para a raiz da skill; `lib/common.sh` expõe o caminho do link para os outros scripts.
- Aceite: `tests/aceite/test_wp01_raiz_estavel.py` passa inteiro e `bash tests/run.sh` sai 0 (contrato na seção da spec).
- Evidência: saída do pytest do oráculo e linhas finais de `bash tests/run.sh`. · rodada 1: reprovada (Reviewer, 2dc1e2c): SDD_SK_LINK começando com hífen lido como opção do echo (common.sh:13); CDPATH faz o cd imprimir caminho e recriar link correto (inventario.sh:31) · rodada 2: reprovada (Reviewer, 258aa23): hífen inicial ainda quebra dirname, ln e rm (inventario.sh:34,39); CDPATH no cd do ROOT pela chamada via link (common.sh:6) · rodada 3: reprovada (Reviewer, 1b82937): SDD_SK_LINK igual a hífen solto vira cd para OLDPWD (inventario.sh:32) · rodada 4: aprovada (Reviewer, 62c80d1; aceite 89/89 com regressão, run.sh 12/12)
- Depende de: nenhuma

### WP-02 — nota do agente por script
- Lane: pronto
- Dono: Builder
- Possui: skills/sdd-karazhan/scripts/nota.sh, tests/test_nota.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/lib/tasks.sh, skills/sdd-karazhan/lib/common.sh, skills/sdd-karazhan/scripts/wp-check.sh
- Objetivo: `scripts/nota.sh` imprime no stdout o texto da nota `tasks-<Nome>`. O Orchestrator continua quem cria a nota no Maestri.
- Aceite: `tests/aceite/test_wp02_nota.py` passa inteiro e `bash tests/run.sh` sai 0 (contrato na seção da spec).
- Evidência: saída do pytest do oráculo e linhas finais de `bash tests/run.sh`. · rodada 1: aprovada (Reviewer, 89dc089; aceite 140/140 com regressão, run.sh 15/15)
- Depende de: WP-01

### WP-03 — recrutar e esperar por script
- Lane: pronto
- Dono: Builder
- Possui: skills/sdd-karazhan/config.json, skills/sdd-karazhan/lib/maestri.sh, skills/sdd-karazhan/scripts/recrutar.sh, skills/sdd-karazhan/scripts/espera.sh, tests/test_recrutar.sh, tests/test_espera.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/lib/common.sh, skills/sdd-karazhan/references/**, maestri real
- Objetivo: `scripts/recrutar.sh` e `scripts/espera.sh`, com a tabela de telas em `config.json` e as funções comuns em `lib/maestri.sh`.
- Aceite: `tests/aceite/test_wp03_recrutar.py` passa inteiro e `bash tests/run.sh` sai 0 (contrato na seção da spec).
- Evidência: saída do pytest do oráculo e linhas finais de `bash tests/run.sh`. · rodada 1: reprovada (Reviewer, bfcfbb4): nome final só do stdout (recrutar.sh:68); tela de hooks sem a saída com pronto sai 0 (maestri.sh:107); leitura depois do timeout (maestri.sh:147); janela sem brancos finais (maestri.sh:77) julgada correta pelo Orchestrator, spec emendada · rodada 2: reprovada (Reviewer, 1afec2d): CR removido depois do corte dos brancos finais (maestri.sh:77); duplicata prévia de .maestri/ no exclude (recrutar.sh:63) julgada fora de contrato · Builder novo · rodada 3: aprovada (Reviewer, 34581e6; aceite 120/120 com regressão, run.sh 14/14)
- Depende de: nenhuma

### WP-04 — documentação, migração e versão 0.1.4
- Lane: pronto
- Dono: Builder
- Possui: skills/sdd-karazhan/references/recrutamento.md, skills/sdd-karazhan/references/ciclo.md, README.md, CHANGELOG.md, .claude-plugin/**, tests/test_manifests.sh, tests/test_docs.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/agents/**, skills/sdd-karazhan/SKILL.md, skills/sdd-karazhan/references/convocacao.md
- Objetivo: a prosa passa a usar os três scripts e a raiz estável; versão 0.1.4.
- Aceite: `tests/aceite/test_wp04_docs_versao.py` passa inteiro e `bash tests/run.sh` sai 0 (contrato na seção da spec).
- Evidência: saída do pytest do oráculo e linhas finais de `bash tests/run.sh`. · rodada 1: reprovada (Reviewer, 97e4ca1): nota.sh, recrutar.sh e espera.sh com modo 100644 (corrigido na feature pelo Git Manager, modo 100755 como os demais scripts); prosa do pouso do nota.sh diverge da saída e da validação reais (recrutamento.md:179 e 188, README.md:137, CHANGELOG.md:10) · rodada 2: aprovada (Reviewer, 66be305; aceite 147/147 com regressão, run.sh 15/15)
- Depende de: WP-01, WP-02, WP-03
