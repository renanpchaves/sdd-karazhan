# Spec — 006-gatilho-ui

> Escrita pelo Architect em 2026-12-11, sobre o `main` em `d587208` (versão 0.4.0). Nível 1, uma WP. Pedido do usuário em 2026-12-11; a decisão abaixo é dele e não se reabre.

## Objetivo

O `toca-ui.sh` deixa de dizer `ui: sim` por uma palavra solta na spec. Caso real: uma spec cujo relatório era um arquivo markdown acusou UI, e o Orchestrator teve de registrar desvio para dispensar o UIUX Reviewer. Versão 0.4.1.

## Decisão (do usuário, 2026-12-11)

1. O veredito (linha 1, `ui: sim` ou `ui: não`) sai só dos sinais de fato: grupos 1 a 6 (e-mail HTML, relatório HTML, extensão, caminho, arquivo de sistema, Python de tela) e grupo 8 (seção `## UI` na spec).
2. As palavras (grupo 7) viram indício: saem numa terceira linha, sem mudar o veredito. As linhas 1 e 2 mantêm o formato de hoje; a linha `motivos:` deixa de trazer `palavra "<p>" na spec`.
3. A seção `## UI` na spec continua sendo a declaração explícita de que há tela.
4. Não mudam: a lista de palavras, os grupos 1 a 6, as listas de extensão e de pasta.

## Saída nova

```
ui: sim|não
motivos: <m1> · <m2> ...   |   motivos: nenhum
indícios: <p1> · <p2> ...  |   indícios: nenhum
```

- A linha 3 sai sempre, também sem `--spec` (aí `indícios: nenhum`), e sempre depois das duas de hoje.
- Cada palavra da lista achada na spec (mesma busca de hoje: palavra inteira, sem diferenciar maiúscula e acento) sai uma vez, com a grafia de exibição da lista (`relatório`, `e-mail`, `botão`), na ordem da lista, separadas por ` · `.
- Exit e erros iguais: 0 em sim e em não; 2 sem stdout em argumento inválido.

Texto: `references/revisao-ui.md` e `README.md` dizem que palavra é indício e não decide; o exemplo do gatilho ganha a linha `indícios:`. As linhas "Basta um sinal" e "Dúvida (só uma palavra solta...)" do `revisao-ui.md` mudam: indício sem sinal dá `ui: não`, o Orchestrator não convoca o UIUX Reviewer, não pergunta e não registra desvio; se a mudança muda uma tela, o relatório HTML ou o e-mail HTML, a spec ganha a seção `## UI` (leitura do Architect sobre a decisão 1 e 3; o usuário pode mudar no checkpoint).

## Dentro

- skills/sdd-karazhan/scripts/toca-ui.sh
- tests/test_toca_ui.sh
- skills/sdd-karazhan/references/revisao-ui.md
- README.md
- CHANGELOG.md
- .claude-plugin/**
- tests/test_manifests.sh

## Fora

- tests/aceite/**
- skills/sdd-karazhan/lib/**
- skills/sdd-karazhan/references/convocacao.md
- skills/sdd-karazhan/references/ciclo.md
- skills/sdd-karazhan/references/recrutamento.md
- skills/sdd-karazhan/agents/**

O `convocacao.md:49`, o `ciclo.md:48`, o `recrutamento.md:39` e os roles citam só `ui: sim|não` e os motivos, sem palavra: ficam como estão (conferido com `grep -rn palavra` em 2026-12-11).

## Consumidores da saída

Nenhum script lê a saída do `toca-ui.sh` (o `inventario.sh` não o chama); quem lê é o Orchestrator, pela prosa do `ciclo.md` e do `revisao-ui.md`. Pela posição de linha, só testes:

- `tests/test_toca_ui.sh` (do Builder, nesta WP): as linhas 17, 37 e 131 comparam a saída inteira com duas linhas e quebram com a terceira; a linha 56 espera `palavra "relatório" na spec` nos motivos e a 60 testa palavra inteira pelo veredito. O Builder reescreve esses casos (palavra vira `indícios:`; a de palavra inteira passa a olhar a linha 3). Os `sed -n 1p`/`2p` não quebram.
- `tests/aceite/test_wp01_toca_ui.py`: lê só as duas primeiras linhas (`len >= 2`); a terceira não quebra. Ver E1.
- `tests/aceite/test_wp08_005_dentro.py::test_toca_ui_le_o_mesmo_primeiro_token`: lê só a linha 1, com sinal de fato (`templates/email.html`); não quebra.

## Emendas a oráculos antigos

- **E1** `tests/aceite/test_wp01_toca_ui.py::test_palavra_na_spec_da_sim` vira `test_palavra_na_spec_sozinha_da_nao`: a mesma spec com uma palavra da lista dá `ui: não`, `motivos: nenhum` (decisão 1). Docstring cita a linha 3. Falha hoje; passa com a WP-01.
- **E2** `tests/aceite/test_wp12_005_versao.py`: a 0.4.1 vem por cima, como a E7 da 005 fez com a 0.3.0. `test_manifests_em_040` aceita versão ≥ 0.4.0, igual nos dois manifests; `test_changelog_040_no_topo_com_a_migracao` exige a seção `## 0.4.0` com os termos, não mais no topo; `test_test_manifests_passa` exige no `test_manifests.sh` a versão do `plugin.json`, não `0.4.0` fixo. Passa hoje e depois.

Sem outra emenda: os `test_wp0*_ui_*.py` não rodam o `toca-ui.sh` nem citam palavra; `test_wp05_ui_prosa_versao.py` já aceita versão nova.

## Aceite

- `python3 -m pytest tests/aceite/test_wp01_006_gatilho_ui.py tests/aceite/test_wp01_toca_ui.py tests/aceite/test_wp12_005_versao.py tests/aceite/test_wp08_005_dentro.py` sai 0.
- `bash tests/run.sh` sai 0.
- Manifests em 0.4.1; `CHANGELOG.md` com `## 0.4.1` como primeira seção, citando `toca-ui.sh` e `indícios`.

## WP-01 — palavra vira indício no gatilho de UI

- Dono: Builder.
- Possui: `skills/sdd-karazhan/scripts/toca-ui.sh`, `tests/test_toca_ui.sh`, `skills/sdd-karazhan/references/revisao-ui.md`, `README.md`, `CHANGELOG.md`, `.claude-plugin/**`, `tests/test_manifests.sh`.
- Aceite (um teste por item, em `tests/aceite/test_wp01_006_gatilho_ui.py`):
  - spec só com palavras dá `ui: não`, `motivos: nenhum` e `indícios:` com as palavras, na ordem da lista e com acento;
  - o caso real (relatório em markdown) dá `ui: não`;
  - spec com `## UI` dá `ui: sim` com `motivos: seção ## UI na spec` e as palavras em `indícios:` (o próprio título traz `UI`, que é da lista: `indícios: tela · UI`);
  - `.tsx` no `## Dentro` dá `ui: sim` com `motivos: ext .tsx` e as palavras à parte;
  - spec sem palavra, só `--tasks` e sem opção dão `indícios: nenhum` na linha 3, e a saída tem três linhas;
  - `revisao-ui.md` e `README.md` falam de `indícios`; o `revisao-ui.md` não diz mais que uma palavra basta;
  - manifests em 0.4.1, `## 0.4.1` primeiro no `CHANGELOG.md` com `toca-ui.sh` e `indícios`, `test_manifests.sh` com `0.4.1`.
- Comando de aceite: o da seção Aceite.
- Depende de: nenhuma.

## Estado do oráculo em 2026-12-11

Medido com `pytest -q -p no:cacheprovider <arquivo>`, em venv no `$TMPDIR`:

- `test_wp01_006_gatilho_ui.py`: 8 testes, 8 falham (3 s). Os seis de saída porque o `toca-ui.sh` de hoje dá `ui: sim` por palavra, põe `palavra ... na spec` nos motivos e não imprime a linha 3; o de texto porque `revisao-ui.md` e `README.md` não falam de indício; o de versão porque está em 0.4.0.
- `test_wp01_toca_ui.py` com a E1: 93 testes, 9 falham (28 s), os nove casos de `test_palavra_na_spec_sozinha_da_nao`, que dependem da WP-01.
- `test_wp12_005_versao.py` com a E2: 4 passam (1 s). `test_wp08_005_dentro.py`: 18 passam (3 s).
