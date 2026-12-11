# Revisão de UI

Quando o UIUX Reviewer entra, onde fica no ciclo, em que worktree roda, como é recrutado em cada modo e o que acontece quando reprova. O papel está em `<SK>/agents/uiux-reviewer.md`; os critérios de bloqueio, o método e o modelo da seção `## UI` estão em `<SK>/references/principios-ui.md`.

## Gatilho

O Orchestrator decide sobre fatos: roda `<SK>/scripts/toca-ui.sh` na raiz do repo e lê a saída, sem adivinhar.

```
toca-ui.sh [--spec <spec.md>] [--tasks <tasks.md>] [--base <branch>]
ui: sim
motivos: e-mail HTML (envio.py) · ext .j2
indícios: relatório · e-mail
```

- A primeira linha é `ui: sim` ou `ui: não`; a segunda, os motivos (ou `motivos: nenhum`); a terceira, sempre, os indícios (ou `indícios: nenhum`).
- Basta um sinal de fato para `ui: sim`: relatório ou e-mail HTML (o sinal mais forte), arquivo de front-end ou de tela, ou a seção `## UI` na spec.
- Palavra de UI na spec é indício, não sinal: sai em `indícios:` e não muda o veredito.
- Saída de CLI e de log não conta. TUI conta quando usa `textual`.
- Mudança de backend conta quando a spec diz que a tela, o relatório ou o e-mail muda.
- Indício sem sinal dá `ui: não`: o Orchestrator não convoca o UIUX Reviewer, não pergunta e não registra desvio. Se a mudança muda uma tela, o relatório HTML ou o e-mail HTML, a spec ganha a seção `## UI`.
- `ui: sim` convoca o UIUX Reviewer sempre, além do Reviewer de código. O Orchestrator não pode dispensá-lo; só o usuário, com uma linha em `decisoes.md` ("usuário dispensou o UIUX Reviewer: <motivo>").
- Na folha, o papel entra na linha `Terminais:` com o motivo, e a folha continua com sete linhas. Prefixo `ui`; `ui` exige `bld`, como `rev`. O UIUX Reviewer não é área nem Builder: não muda o tamanho do time.

## Três momentos no ciclo

Só os dois últimos bloqueiam.

1. **Spec, antes do checkpoint (passo 3): só conselho.** Com `ui: sim`, o Architect escreve a seção `## UI` (seção 7 do `principios-ui.md`). O UIUX Reviewer, como subagente, lê só essa seção e o `DESIGN.md` e devolve `spec-ui: ok` ou `spec-ui: lacunas`, com a lista. O Architect decide o que incorpora; o checkpoint do usuário não espera `ok`.
2. **Por WP com UI, depois do Reviewer de código (passo 6): bloqueia.** Builder `ok`, o Git Manager commita e integra, e o Reviewer de código (Codex) revisa no worktree `rev`. Se o Reviewer de código reprova, a WP volta ao Builder e o UIUX Reviewer não roda. Aprovada pelo código, o Git Manager posiciona o worktree `ui` no mesmo commit (`git -C <ui> checkout --detach feat/NNN-slug-WP-NN`) e o UIUX Reviewer revisa. Lane `aprovado` só com os dois `ok`.
3. **Pouso do andar (passo 7), antes do merge: bloqueia.** O pouso de UI só acontece com `ui: sim`; andar com `ui: não` não tem pouso de UI. Com as WPs de UI em `pronto`, o UIUX Reviewer percorre o caminho inteiro em `feat/NNN-slug` e confere a consistência entre as WPs (mesmo termo, mesmo componente, mesmo estado, o mesmo e-mail nos clientes da spec). Os critérios são os mesmos; achado de outra WP é bloqueio do pouso, não reprovação retroativa.

## Worktree `ui`

O UIUX Reviewer tem um worktree próprio, desanexado e único no andar: o `rev` é do Codex e é usado em série, e subir servidor ou gerar relatório nele misturaria artefatos com a revisão de código. O Git Manager, subagente do Orchestrator em Claude Haiku nos três modos, cria o worktree com a mesma forma do `rev` (sem WP e sem `--paths`):

```bash
<SK>/scripts/worktree.sh ui NNN-slug
# modo Orca: worktree <repo>-NNN-slug-ui, branch feat/NNN-slug-ui a partir de feat/NNN-slug, desanexado
# modos subagente e Maestri: git worktree add --detach .worktrees/ui feat/NNN-slug (nunca chama o orca)
# em todos: guarda do papel ui e setup.sh, se existir; o caminho sai na primeira linha do stdout
```

Argumento a mais (inclusive `--paths`) sai 2 sem criar nada. O Git Manager instala as dependências de front ou do gerador de relatório ali; o UIUX Reviewer não instala nada.

## Recrutamento por modo

- **Orca** (principal): `<SK>/scripts/recrutar.sh uiux-reviewer <Nome> --dir <worktree ui> --nota <arquivo> --titulo "<NNN WP-NN>"`. Sai com `--agent claude` e o modelo de `orca.tiers["claude/capaz"]`; nunca Codex, e `--contingencia-claude` sai 2. O nome de exibição é "<Nome> · UIUX Reviewer", do campo `rotulo` da entrada `uiux-reviewer` de `orca.papeis`. O `recrutar.sh` o aplica antes do `worker-start` com `orca worktree set --worktree path:<worktree ui> --display-name "<Nome> · UIUX Reviewer" --environment local`, porque o `worker-start` recusa `--display-name` em worktree existente; se o `worktree set` falha, o `recrutar.sh` só avisa no stderr. A nota da WP vai por `delegar.sh` a cada revisão, como a do Reviewer.
- **Subagente:** subagente Claude no `.worktrees/ui`.
- **Maestri** (congelado): o Maestri não ganha o papel. `recrutar.sh uiux-reviewer` ali sai 2, sem chamar o `maestri`, dizendo que no Maestri o UIUX Reviewer roda como subagente. Num andar Maestri, o UIUX Reviewer roda como subagente da sessão do Orchestrator, e a folha diz isso na primeira linha, como as outras degradações.

## O que lê e como responde

Lê a nota da WP (bloco da WP, seção `## UI` literal, `DESIGN.md`, como rodar ou gerar o relatório e o e-mail, viewports, clientes de e-mail, diretório das capturas), o diff contra a base e os tokens, componentes e templates citados. Não lê a spec inteira nem `decisoes.md`. Verifica pelo método da seção 5 do `principios-ui.md` e responde com o bloco de Retorno do role (seção 9 do `principios-ui.md`); no modo Orca, pelo canal do `<SK>/references/orca.md`.

## Rodadas

- `falha` volta ao Builder com os defeitos anotados no `- Evidência:` da WP (rodada e defeitos).
- Na rodada seguinte, o UIUX Reviewer confere só o que reprovou, não a WP inteira de novo.
- O limite de duas rodadas e o que acontece depois delas (entrada em `bloqueios.md`, dono o usuário) estão em `ciclo.md` §6, para código e UI.
- Disputa de gosto (o Builder discorda e o defeito não é B1 a B5) vai direto ao usuário, em `bloqueios.md`.
- Contrato de UI ambíguo: o Architect emenda a seção `## UI`, como nas outras ambiguidades.
- `bloqueado` por falta de render exigido: o Orchestrator abre bloqueio, e o Git Manager ou o usuário resolve o ambiente.
