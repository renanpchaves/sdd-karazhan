# Tasks — 006-gatilho-ui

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

Oráculo em `tests/aceite/` (spec.md, seções "Aceite" e "Emendas a oráculos antigos"), escrito pelo Architect em 2026-12-11. Uma onda, uma WP.

Estado do oráculo em 2026-12-11, medido arquivo por arquivo (`pytest -q -p no:cacheprovider <arquivo>`, nesta máquina; teto do Architect: 60 s por arquivo).

| WP | Arquivo | Testes | Falham hoje | Tempo |
|---|---|---|---|---|
| WP-01 | `test_wp01_006_gatilho_ui.py` | 8 | 8 | 3 s |

Oráculos antigos com as emendas E1 e E2: `test_wp01_toca_ui` 28 s (falham hoje os 9 casos da E1, critério da WP-01), `test_wp12_005_versao` 1 s (verde), `test_wp08_005_dentro` 3 s (verde, sem emenda). O `test_wp01_toca_ui.py::test_teste_de_shell_existe_e_passa` roda o `tests/test_toca_ui.sh` inteiro (vem da 004); passa hoje e só volta a passar depois da WP-01 se o Builder reescrever os casos de duas linhas.

### WP-01 — palavra vira indício no gatilho de UI
- Lane: planejado
- Dono: Builder
- Possui: skills/sdd-karazhan/scripts/toca-ui.sh, tests/test_toca_ui.sh, skills/sdd-karazhan/references/revisao-ui.md, README.md, CHANGELOG.md, .claude-plugin/**, tests/test_manifests.sh
- Fora de escopo: tests/aceite/**, skills/sdd-karazhan/lib/**, skills/sdd-karazhan/references/convocacao.md, skills/sdd-karazhan/references/ciclo.md, skills/sdd-karazhan/references/recrutamento.md, skills/sdd-karazhan/agents/**
- Objetivo: spec "Decisão" e "Saída nova". O veredito sai só dos grupos 1 a 6 e 8; as palavras do grupo 7 saem na linha 3, `indícios: <p1> · <p2>` ou `indícios: nenhum`, sempre; `motivos:` sem `palavra ... na spec`. Lista de palavras, grupos 1 a 6 e listas de extensão e pasta sem mudança. `revisao-ui.md` e `README.md` dizem que palavra é indício; `tests/test_toca_ui.sh` com os casos de duas linhas (17, 37, 131) e de palavra (56, 60) reescritos. Versão 0.4.1 nos manifests e no `test_manifests.sh`; `## 0.4.1 — 2026-12-11` no topo do `CHANGELOG.md`.
- Aceite: `python3 -m pytest tests/aceite/test_wp01_006_gatilho_ui.py tests/aceite/test_wp01_toca_ui.py tests/aceite/test_wp12_005_versao.py tests/aceite/test_wp08_005_dentro.py` sai 0 e `bash tests/run.sh` sai 0.
- Evidência: saída do `wp-check.sh WP-01` e a saída do `toca-ui.sh --spec` com a spec do caso real (relatório em markdown).
- Depende de: nenhuma
