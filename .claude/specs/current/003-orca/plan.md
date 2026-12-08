# Plan — 003-orca

Rascunho (2026-12-08), junto com a spec. Só vale depois do checkpoint do usuário.

## Ordem

1. Pré-condições: merge da 002 em main (ou empilhar, pergunta 1); piloto da Fase 2 confirma Codex rodando `orca` no sandbox (pergunta 2).
2. Onda 1: WP-01 (detecção do modo). É a fundação: todas as outras perguntam o modo.
3. Onda 2, em paralelo: WP-02 (worktrees, dona do `lib/orca.sh`) e WP-04 (roles e painel).
4. Onda 3: WP-03 (recrutar e delegar), que usa o `lib/orca.sh` da WP-02.
5. Onda 4: WP-05 (prosa, migração, 0.2.0).
6. Piloto real com o usuário: um andar Pequeno num repo de teste, Builder Claude e Reviewer Codex no Orca, até o `aprovado`. Resultado em `decisoes.md`.

## Tamanho e time sugeridos

Média, nível 2 (integração com ferramenta externa): 4 áreas (lib/scripts de modo, worktrees, recrutamento, prosa). Builders em Claude, Reviewer em Codex. Enquanto o modo Orca não existe, este andar roda no modo Maestri ou subagente.

## Riscos

- Codex sem acesso ao `orca` no sandbox: o Reviewer não consegue mandar `worker_done`.
- Tela de trust ou de hooks parando o worker, sem um `ask --raw` para resolver.
- `orca worktree create --branch` diferente do esperado (nome de branch ou base): o plano B é a D4b.
- O CLI do Orca muda entre versões: os testes usam `orca` falso, então só o piloto pega uma quebra real.
