# Plan — 005-endurecer

Nível 2, doze WPs pequenas em quatro ondas. Tamanho proposto: Média (áreas: guarda, scripts, prosa); o Orchestrator confirma na folha. Contratos na `spec.md` (D1 a D16), WPs em `tasks.md`.

## Por que doze WPs

Na 004, WP grande com contrato frouxo custou quatro rodadas. Aqui cada WP é revisável num diff curto e tem um oráculo de um arquivo, rápido (tempos em `tasks.md`).

A guarda é a parte mais arriscada e foi partida em quatro:
- **WP-01** troca só a leitura do papel (diretório git primeiro, `.sdd-role` como reserva) e a regra comum de alvo, em `lib/guard.sh`, `path-guard.sh` e `pre-commit`;
- **WP-02** reescreve o `bash-guard.sh` pequeno, já lendo o papel pelo `lib/guard.sh`;
- **WP-03** troca a gravação (`guard-install.sh`) para o diretório git;
- **WP-04** acrescenta a conferência depois do fato (`stop-guard.sh`), o `onFailure` e o `guardrails.md`.

A ordem WP-01 → WP-02 → WP-03 existe porque quem grava o papel e quem o lê precisam concordar a cada merge: o `bash-guard.sh` de hoje só lê `.sdd-role`, então a gravação só pode mudar depois que ele for trocado. A leitura de reserva do `.sdd-role` (uma linha, D1) é o que deixa cada passo verde sozinho, e de quebra mantém guardados os worktrees abertos na 0.3.0.

## Ondas

Um dono por arquivo na spec inteira (`donos.sh` sai 0); duas WPs em paralelo nunca tocam o mesmo arquivo.

| Onda | WPs | Pontos de colisão e quem os tem |
|---|---|---|
| 1 | WP-01, WP-05, WP-07, WP-08, WP-09 | `lib/guard.sh`, `pre-commit`, `path-guard.sh`: WP-01 · `lib/common.sh`, `wp-check.sh`: WP-05 · `nota.sh`: WP-07 · `lib/tasks.sh`: WP-08 · `recrutamento.md`, `tests/test_docs.sh`: WP-09 |
| 2 | WP-02, WP-04, WP-06, WP-10, WP-11 | `bash-guard.sh`: WP-02 · `hooks.json`, `guardrails.md`: WP-04 · `tests/lib.sh`, `inventario.sh`: WP-06 · `ciclo.md`: WP-10 · roles de revisão e referências de UI: WP-11 |
| 3 | WP-03 | `guard-install.sh` |
| 4 | WP-12 | `README.md`, `CHANGELOG.md`, manifests |

Dependências que fixam as ondas:
- WP-02 e WP-04 usam a busca do papel e a regra comum da WP-01.
- WP-03 só depois da WP-02 (o `bash-guard.sh` de hoje não acha o papel no diretório git).
- WP-06 usa o `tem_dry_run` que a WP-05 põe em `lib/common.sh`.
- WP-10 descreve o teto e o `tests/run.sh` (WP-05) e o `nota.sh --rodada` (WP-07), e tira "Builder novo" do `ciclo.md`, o que só passa no `test_docs.sh` depois da WP-09.
- WP-11 tira texto que o `test_docs.sh` exigia antes da WP-09.
- WP-12 é a última: versão, CHANGELOG e README contam o que as outras fizeram.

## Fluxo de revisão nesta feature

A própria 005 ainda roda com o `wp-check.sh` da 0.3.0 até a WP-05 pousar: até lá a etapa `testes` não roda o `tests/run.sh`, e o comando de aceite de cada WP traz `bash tests/run.sh` explícito. O Orchestrator pode já aplicar a regra da D11 (no máximo duas rodadas, Reviewer novo por WP), que é decisão do usuário anterior a esta spec.

## Riscos

- **Guarda pequena deixa passar mais.** É de propósito: o que ela não pega está listado na D3 e é pego pelo `stop-guard.sh` e pelo `wp-check.sh`. O oráculo da WP-04 prova isso com os casos que saíram do oráculo da 001.
- **Entre a WP-01 e a WP-03, num worktree de verdade**, nada muda: o `guard-install.sh` ainda grava `.sdd-role`, e os hooks o leem pela reserva.
- **`onFailure`** exige Claude Code 2.1.295 ou mais novo; a máquina do usuário tem 2.1.341. O CHANGELOG diz a versão mínima.
