# Plan — 003-orca

Spec aprovada pelo usuário em 2026-12-08. Oráculo e WPs escritos em 2026-12-08, oráculo aprovado pelo usuário em 2026-12-08. Nenhuma pergunta em aberto: a A fechou em 2026-12-08 (Codex em "Approve for me" roda o `orca` com a regra de execpolicy em `~/.codex/rules/default.rules`, pré-requisito do usuário). O Git Manager é subagente Claude em todos os modos (D3), então o risco de sandbox no merge saiu.

## Ordem

1. Pré-condições: a 003 fica empilhada na `feat/002-licoes-em-script` (decisão do usuário); o Codex roda `orca` no sandbox em "Approve for me" com a regra de execpolicy (pergunta A, confirmada em 2026-12-08).
2. Onda 1: WP-01 (detecção do modo). É a fundação: todas as outras perguntam o modo.
3. Onda 2, em paralelo: WP-02 (worktrees, dona do `lib/orca.sh`) e WP-04 (roles, `references/orca.md` e painel).
4. Onda 3: WP-03 (recrutar e delegar), que usa o `lib/orca.sh` da WP-02 e o `references/orca.md` da WP-04.
5. Onda 4: WP-05 (prosa da skill, migração, 0.2.0).
6. Onda 5: WP-06 (README com o Orca primeiro, o Maestri como legado e o subagente como reserva).
7. Piloto real com o usuário: um andar Pequeno num repo de teste, Builder Claude e Reviewer Codex no Orca, até o `aprovado`. Resultado em `decisoes.md`.

## Tamanho e time sugeridos

Média, nível 2 (integração com ferramenta externa): 4 áreas (lib/scripts de modo, worktrees, recrutamento, prosa e README). Builders em Claude, Reviewer em Codex. Enquanto o modo Orca não existe, este andar roda no modo Maestri ou subagente.

## Riscos

- Regra de execpolicy ausente em `~/.codex/rules/default.rules`: o sandbox nega o `orca` (EPERM) e o Reviewer Codex trava sem ler mensagens. Mitigação: pré-requisito documentado e aviso do `recrutar.sh`.
- Escalação falsa "Worker stopped without reporting" na abertura de todo Codex (o `approv` digitado antes do brief): o Orchestrator a ignora se o worker seguir.
- Tela de trust ou pedido de permissão parando o worker: por decisão do usuário não se aperta tecla; libera-se antes com `/permissions` ou aprova-se na aba (perguntas B a D, respondidas).
- `orca worktree create --branch` diferente do esperado (nome de branch ou base): a D4b foi rejeitada pelo usuário, então um defeito aqui vira bloqueio, não troca de plano.
- O CLI do Orca muda entre versões: os testes usam `orca` falso, então só o piloto pega uma quebra real.
