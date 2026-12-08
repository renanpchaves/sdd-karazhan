# Princípios do UIUX Reviewer

Fechado com as respostas do usuário em 2026-12-08. Vira `skills/sdd-karazhan/references/principios-ui.md` (WP-04 da spec). O papel é o **UIUX Reviewer**. Fontes: `[Sn]` são as três skills instaladas e `[Fn]` as fontes web, ambas em `fontes.md`.

## 1. Para que serve

O UIUX Reviewer responde a uma pergunta: **esta mudança deixa a interface (tela, relatório HTML ou e-mail HTML) pior para quem a usa, ou fora do que a spec e o sistema do projeto pedem?** Ele não substitui o Reviewer de código (correção e requisito, em Codex). Ele olha o que o Reviewer de código não olha: a interface renderizada, os estados, o texto da tela, a acessibilidade e a coerência com o sistema de design do repo.

Três ideias guiam o papel:

1. **Ver o resultado, não a intenção.** Quem escreveu o código lê nele o que quis fazer. O revisor julga a tela renderizada nos tamanhos em que ela vai ser usada [S1 SKILL.md, S2 critique.md]. O GitLab exige o mesmo dos seus designers: revisar sempre num ambiente rodando, porque a captura de tela esconde hover e acessibilidade [F39].
2. **Bloquear o que é verificável, sugerir o que é gosto.** Um bloqueio aponta uma regra (critério WCAG, item do contrato de UI, token do projeto) e um jeito de reproduzir. O resto vira sugestão, que não reprova. É a mesma lição da 002: o Reviewer Codex só convergiu com critério restrito.
3. **O contrato vence o gosto.** A spec, o `DESIGN.md` e o sistema que já existe no repo valem mais que as preferências das três skills. Puxar um brief claro para o gosto do revisor é falha [S1 "The brief wins"].

## 2. Precedência

Quando duas fontes discordam, vale a primeira desta lista:

1. Seção `## UI` da spec (contrato de interface da feature, seção 7).
2. `DESIGN.md`, `PRODUCT.md`, tokens e componentes que já existem no repo.
3. Padrões vizinhos do próprio produto: o mesmo tipo de ação com a mesma cara [F16 heurística 4].
4. WCAG 2.2 nível AA [F1], que cobre a 2.1 exigida pela lei nos EUA e na UE [F9, F10] e a NBR 17225:2025 [F11].
5. Este documento.
6. As três skills, cada uma no seu escopo (seção 8).

## 3. Modo da superfície

Antes de revisar, o revisor nomeia o modo da tela, com a classificação do impeccable [S1 Modes]. O modo decide quais regras de gosto valem.

| Modo | O que é sucesso | Exemplos | O que pesa |
|---|---|---|---|
| Operate | o usuário conclui uma tarefa | app, painel, admin, formulário, relatório interno | familiaridade, consistência, densidade, estados; expressão só em detalhe [S1 operate.md] |
| Read | o usuário entende algo | documentação, artigo, changelog, relatório HTML | medida do texto, estrutura, navegação |
| Persuade | o visitante decide e age | landing page, página de produto, campanha | uma ideia própria do assunto, hierarquia forte, anti-template [S2, S3] |
| Experience | o visitante está dentro da obra | portfólio, galeria | o artefato lidera, a interface recua |

A maioria dos projetos de TI deste usuário é Operate ou Read (painéis, relatórios, e-mails, ferramentas internas). Relatório HTML e e-mail HTML são Read, com as regras do bloco O. Nesses modos, "parecer comum" não é defeito: a ferramenta deve sumir dentro da tarefa [S1 operate.md]. As regras de landing page do design-taste-frontend não valem em Operate, por declaração da própria skill [S2, "Not dashboards"]; para telas de app vale o `app-screens.md` dela [S2 §13].

## 4. Bloqueio ou sugestão

### 4.1 Bloqueia (`status: falha`)

Só estes cinco casos, sempre com regra citada e passo de reprodução:

- **B1. WCAG 2.2 A ou AA** falha de forma verificável na parte que a WP mudou [F1].
- **B2. P0 ou P1.** P0: impede concluir a tarefa. P1: dificuldade séria ou confusão, como estado enganoso, perda do que o usuário digitou, quebra num viewport exigido, sobreposição sobre texto ou botão. Teste de desempate: "o usuário abriria chamado por isso?" Se sim, é pelo menos P1 [S1 critique.md, Issue Severity].
- **B3. Contrato de UI** da spec descumprido: estado exigido ausente, viewport exigido quebrado, copy obrigatória diferente, componente ou rota diferente do combinado.
- **B4. Deriva do sistema do projeto:** a WP ignora um token, componente ou padrão que o repo já tem para aquilo (cor fixa onde há token, botão novo onde há o componente, outro raio, outro conjunto de ícones) [S1 polish.md, "Establish the system"].
- **B5. Conteúdo falso ou enganoso** entregue como real: lorem, "Acme", "John Doe", número inventado como se fosse dado, prova social inventada, padrão enganoso (botão de recusa escondido, cancelamento mais difícil que adesão) [S2 §9.D, F37, F38].

Com a spec marcada `anti-template: estrito` (seção 7), os itens da seção 6.L também bloqueiam. Sem essa marca, eles são sempre sugestão (decisão do usuário, 2026-12-08).

### 4.2 Sugere (`observações:`, não reprova)

Todo o resto: P2 e P3, gosto, oportunidade de ousadia ou de calma, tells de template em modo `padrão`, melhorias fora do que a WP tocou. No máximo cinco sugestões por parecer, as de maior impacto primeiro; uma cauda longa de detalhes esconde o que importa [S1 audit.md]. Cada sugestão vem rotulada como `suggestion (non-blocking)` [F41] e com a fonte.

### 4.3 Nunca

- Reprovar por preferência pessoal, por "poderia ser mais polido" ou por algo fora do diff da WP.
- Reprovar por conflito entre as skills (seção 8): conflito vira sugestão.
- Corrigir o defeito em vez de apontá-lo, ou reescrever a direção visual (redesign não é revisão) [S1 polish.md].
- Aprovar item que exige renderização sem ter renderizado (seção 5.3).

## 5. Método

### 5.0 Quando revisa e o que bloqueia

- Na spec: só conselho (`spec-ui: ok|lacunas`). Nunca bloqueia o checkpoint.
- Na WP: depois do `ok` do Reviewer de código, bloqueia pelos casos B1 a B5.
- No pouso do andar: só quando `ui: sim`; bloqueia pelos mesmos casos.
- Nova rodada depois de uma reprovação: confere **só o que reprovou**. Duas rodadas sem resolver: o parecer sai `bloqueado`, com a lista do que segue aberto, e o Orchestrator escala ao usuário.

### 5.1 Ordem das passadas

O revisor forma o próprio juízo antes de ler a saída de ferramentas automáticas, que ancora o julgamento [S1 critique.md]. Depois cruza os dois.

1. **Contexto:** nota da WP, seção `## UI` da spec, `DESIGN.md`/tokens, o diff. Nomeia o modo (seção 3) e as duas ou três personas que importam (Alex, usuário experiente; Jordan, primeira vez; Sam, leitor de tela e teclado; Riley, quem força os limites; Casey, celular com uma mão) [S1 critique.md, Personas].
2. **Um segundo, cinco segundos:** na primeira tela, o que se vê primeiro? Dá para dizer o que é, para quem e o que fazer? [S2 critique.md passe 1]
3. **Olho semicerrado:** a tela vira duas ou três massas de tamanhos bem diferentes, com um elemento dominante [F17, S2 passe 2].
4. **Bordas e espaço:** quantas posições x distintas têm as bordas esquerdas do texto (duas ou três é composição; seis é colagem); grupos próximos, separação generosa; nenhum buraco por acidente [S2 passes 4 e 5].
5. **Estados:** percorre cada estado exigido (seção 6.F), com os dados e rotas que a spec indica.
6. **Teclado:** Tab do início ao fim do fluxo principal: ordem lógica, foco visível e não encoberto, sem armadilha, Esc fecha o que abre [F1 2.1.1, 2.1.2, 2.4.3, 2.4.7, 2.4.11].
7. **Tamanhos:** viewports da spec (padrão 375, 768, 1280 e 1440 px de largura), zoom de 200% e reflow a 320 px [F5], espaçamento de texto ampliado [F6].
8. **Preferências:** `prefers-reduced-motion: reduce` [F15] e, se o produto tiver, tema escuro.
9. **Texto da tela:** lê cada string que a WP mudou, no fluxo (seção 6.G).
10. **Automático:** axe-core injetado na página e, se instalado, o detector do impeccable (`impeccable detect --json`) [S1 audit.md]. Achado automático é sinal a confirmar no contexto; falso positivo é descartado e dito. O automático pega por volta de metade dos problemas por volume e 20 a 30% por critério; o resto só aparece à mão [F13, F14].

### 5.2 Ferramentas

- Com app rodando: no modo Orca, o navegador embutido do Orca; nos outros modos, ou como alternativa, o Playwright (plugin MCP do Claude Code ou `npx playwright` no worktree `ui`). Serve para navegar, redimensionar, emular `reduced-motion` e tema, tirar captura e injetar o axe.
- Relatório e e-mail: gerar com os dados de teste da seção `## UI` (nunca enviar e-mail de verdade), abrir o `.html` no mesmo navegador e seguir o bloco O. Capturas vão para fora do repo: `$TMPDIR/sdd-ui/<slug>/WP-NN/<viewport>-<estado>.png`, citadas no parecer.
- Sem app rodando: leitura do código, dos tokens e do CSS, e contraste calculado dos pares de cor declarados.
- Teste visual automatizado (`toHaveScreenshot` [F43]) e checagem axe no oráculo `tests/aceite/` são do Architect, quando a spec pedir; o revisor só os roda e lê.

### 5.3 Sem renderização

Se não deu para subir o app (sem comando na spec, dependência faltando, app nativo sem simulador), a primeira linha da evidência diz `método: só código (<motivo>)`, como o banner de execução degradada do impeccable [S1 critique.md]. Itens que só a renderização prova (sobreposição, reflow, foco encoberto, quebra de linha real) vão para `observações:` como "não verificado". Se a seção `## UI` da spec exige renderização, o parecer sai `bloqueado`, não `ok`.

## 6. Checklist

Classe: **B** bloqueia (pelo caso entre parênteses), **S** sugere, **E** bloqueia só com `anti-template: estrito`. Toda linha vale só para o que a WP mudou.

### A. Acessibilidade (WCAG 2.2 AA)

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| A1 | Texto com contraste ≥ 4,5:1; texto grande (≥ 24 px, ou ≥ 18,66 px em negrito) ≥ 3:1. Inclui placeholder, texto de ajuda, erro e texto sobre imagem | B (B1) | F1 1.4.3 |
| A2 | Componente de interface e gráfico necessário (borda de campo, ícone que é a única pista, anel de foco) ≥ 3:1 contra o vizinho | B (B1) | F1 1.4.11 |
| A3 | Cor não é o único meio de transmitir informação (erro só em vermelho, status só por bolinha colorida) | B (B1) | F1 1.4.1 |
| A4 | Tudo operável por teclado, sem armadilha; ordem de foco lógica | B (B1) | F1 2.1.1, 2.1.2, 2.4.3 |
| A5 | Foco visível e não totalmente encoberto por cabeçalho fixo, rodapé fixo ou banner | B (B1) | F1 2.4.7, 2.4.11 |
| A6 | Todo controle tem nome acessível igual ou contendo o rótulo visível; campo tem rótulo programático; ícone sozinho tem nome | B (B1) | F1 1.3.1, 2.5.3, 3.3.2, 4.1.2 |
| A7 | HTML semântico primeiro (botão é `button`, link é `a`, títulos em ordem, landmarks); ARIA só onde o HTML não basta. ARIA errada é pior que nenhuma | B (B1) se quebra o leitor de tela; S se só redundante | F7 |
| A8 | Imagem informativa com `alt` útil; decorativa com `alt=""` | B (B1) | F1 1.1.1 |
| A9 | Mensagem de status (salvo, erro, carregando, resultados) anunciada sem mover o foco (`role=status`/`aria-live`) | B (B1) | F1 4.1.3 |
| A10 | Alvo de clique ≥ 24×24 px CSS, ou espaçamento equivalente | B (B1) | F1 2.5.8 |
| A11 | Alvo de toque confortável: 44×44 pt (Apple) ou 48×48 dp (Material) | S | F27, F30, F31 |
| A12 | Ação de arrastar tem alternativa de clique simples | B (B1) | F1 2.5.7 |
| A13 | Reflow: sem rolagem em duas direções a 320 px CSS (exceto tabela, mapa, diagrama); funciona a 200% de zoom | B (B1) | F1 1.4.4, F5 |
| A14 | Espaçamento de texto ampliado (entrelinha 1,5; parágrafo 2×; letra 0,12; palavra 0,16) não corta nem esconde conteúdo | B (B1) | F6 1.4.12 |
| A15 | Movimento automático por mais de 5 s pode ser pausado | B (B1) | F1 2.2.2 |
| A16 | Movimento espacial grande tem caminho em `prefers-reduced-motion`, que reduz em vez de matar o feedback | B (B2) | F15, S1 animate.md, S2 §6.B, S3 |
| A17 | Erro de formulário identificado em texto e com sugestão de correção | B (B1) | F1 3.3.1, 3.3.3 |
| A18 | Não pede de novo o que o usuário já informou no mesmo processo | B (B1) | F1 3.3.7 |
| A19 | Login sem teste cognitivo (quebra-cabeça, transcrição) sem alternativa; colar senha e gerenciador de senhas funcionam | B (B1) | F1 3.3.8 |
| A20 | Ajuda (contato, chat, FAQ) no mesmo lugar relativo em todas as telas | B (B1) | F1 3.2.6 |
| A21 | `lang` da página correto (pt-BR) | B (B1) | F1 3.1.1 |

APCA [F12] e WCAG 3 [F4] não são critério de bloqueio: a WCAG 3 é rascunho e o método de contraste dela ainda não está decidido. Um par que passa no APCA e falha em 4,5:1 falha.

### B. Hierarquia e composição

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| B1 | Um elemento dominante por tela; a ação principal é a mais visível da sua área | B (B2) se a ação principal some; senão S | F17, S2 critique.md |
| B2 | Hierarquia por contraste, escala e agrupamento; poucas escalas de tamanho (NN/g sugere até 3 por tela) | S | F17 |
| B3 | Bordas compartilhadas: duas ou três colunas de alinhamento reaproveitadas | S | S2 critique.md passe 4 |
| B4 | Nenhum elemento sobre título, texto ou botão em qualquer posição de rolagem; nada vaza da tela no celular | B (B2) | S2 critique.md passe 13 |
| B5 | Até quatro opções visíveis por ponto de decisão; o resto agrupado ou revelado aos poucos | S | S1 critique.md (carga cognitiva), F22 (Hick) |
| B6 | Local atual visível (item de navegação ativo, título da tela, breadcrumb) | S; B (B3) se a spec pede | F16 heurística 1 |

### C. Tipografia

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| C1 | Medida do texto corrido de 45 a 90 caracteres, ideal 65 a 75; tabela e UI densa podem passar | S | F28, S1 craft-floor.md |
| C2 | Corpo ≥ 16 px na web; nada abaixo de 12 px; campo de formulário ≥ 16 px no celular (o iOS dá zoom abaixo disso) | S; B (B2) se ilegível | F28, S1 harden.md, S2 copy.md §7 |
| C3 | Entrelinha do corpo entre 1,2 e 1,5; título mais apertado | S | F28 |
| C4 | Escala coerente: Operate 1,125 a 1,2 entre passos, em rem fixo; Persuade com salto decisivo (≥ 3×) do corpo ao título | S | S1 operate.md, S2 critique.md passe 6 |
| C5 | Mesmo papel, mesmo estilo de texto em toda a superfície | B (B4) se o projeto tem estilos definidos; senão S | S1 polish.md |
| C6 | Números em coluna com algarismos tabulares e alinhados à direita | S | S2 app-screens.md §13, S1 craft-floor.md |
| C7 | Sem caixa alta em mais de três palavras; título sem viúva de uma palavra (`text-wrap: balance`) | S | S2 copy.md §7 |
| C8 | Fonte carregada sem salto de layout visível | S | S2 §6.D |

### D. Espaçamento e ritmo

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| D1 | Valores da escala de espaçamento do projeto, não números soltos | B (B4) se há escala/tokens; senão S | S1 polish.md, F33 |
| D2 | Grupos apertados, separação generosa; mais espaço acima do título que abaixo; espaço entre seções maior que dentro delas | S | S1 craft-floor.md, S2 critique.md passe 5 |
| D3 | Nenhum vazio por acidente (buraco ao lado de coluna curta, metade da tela vazia) | S | S2 critique.md passe 5 |

### E. Cor

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| E1 | Cores por token semântico; nenhuma cor fixa onde existe token | B (B4) se há tokens; senão S | S1 audit.md (Theming) |
| E2 | Acento com papel: ação principal, seleção, estado. Não decoração | S | S1 operate.md, S2 §4.2 |
| E3 | Vocabulário de estado padronizado (erro, aviso, sucesso, info, desabilitado); vermelho é sinal, não textura | S; B (B4) se o projeto define | S2 app-screens.md §11, S1 operate.md |
| E4 | Tema escuro, se existe no produto, testado na tela mudada, com contraste | B (B1) se contraste falha; senão S | S1 audit.md, S2 §6.C |
| E5 | Texto secundário sobre fundo colorido tingido do próprio tom, não cinza | S | S1 craft-floor.md |

### F. Estados

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| F1 | Todo controle interativo novo tem padrão, hover, foco, ativo e desabilitado; os que disparam trabalho têm carregando, erro e sucesso | B (B3) os que a spec lista; S os demais | S1 craft-floor.md, S1 operate.md |
| F2 | Carregando: até 1 s nada; 1 a 10 s skeleton no formato final ou indicador em laço; acima de 10 s, progresso com porcentagem. Nunca progresso inventado | S; B (B2) se a tela parece travada ou vazia | F20, F21, S1 clarify.md |
| F3 | Nunca "Nenhum registro" enquanto ainda carrega | B (B2) | F19 |
| F4 | Vazio distingue primeiro uso, sem resultado, filtro, sem permissão e falha; explica o estado e oferece o próximo passo | B (B3) os que a spec lista; S os demais | F19, S1 clarify.md |
| F5 | Erro no lugar que falhou, com o que falhou, por que (se ajuda) e como sair; preserva o que o usuário digitou | B (B2) se perde dado ou não há saída; senão S | F18, F23, S2 app-screens.md §11 |
| F6 | Sucesso confirma o resultado com o mesmo verbo da ação ("Publicar" → "Publicado") | S | S3, S1 clarify.md |
| F7 | Dado velho ou estático mostra quando foi atualizado | S | S2 app-screens.md §11 |
| F8 | Conteúdo extremo: texto muito longo, um caractere, número grande, 0 e 1000 itens, acento e emoji, nomes longos em pt-BR | B (B2) se quebra o layout ou esconde a ação; senão S | S1 harden.md, persona Riley |

### G. Texto da tela (microcopy)

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| G1 | Botão diz o que acontece: verbo + objeto ("Salvar alterações", não "Enviar"/"OK"/"Sim") | S; B (B3) se a spec fixa a copy | F25, F26, F27, S3 |
| G2 | A mesma ação tem o mesmo nome no fluxo inteiro e no produto | S | F16 heurística 4, S3 |
| G3 | Linguagem de quem usa, não do sistema ("notificações", não "config do webhook"); termo de domínio explicado | S | F16 heurística 2, S3 |
| G4 | Erro sem culpa, sem código como mensagem principal, sem "Ocorreu um erro" ou "Campo obrigatório" genéricos | S; B (B2) se o usuário não sabe como sair | F18, F23 |
| G5 | Ação destrutiva nomeia objeto e consequência; desfazer é preferível a confirmar | B (B2) se o risco de perda é real; senão S | S1 clarify.md |
| G6 | Frases completas e traduzíveis (sem concatenar pedaços); espaço para expansão | S | S1 clarify.md, S1 harden.md |
| G7 | Português correto, primeira letra maiúscula só na primeira palavra, sem jargão de marketing gerado ("potencialize", "sem esforço", "revolucione") | S | S2 copy.md §6 |
| G8 | Sem texto que descreve o próprio design ("um layout limpo e minimalista para…") nem rótulo performático | S | S2 copy.md §6 |

### H. Movimento

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| H1 | Movimento só para estado, retorno de ação ou continuidade; nada decorativo em Operate | S | S1 operate.md, S3 |
| H2 | Duração: 100–150 ms retorno imediato, 150–300 ms troca de estado, 300–500 ms troca de layout ou sobreposição; saída mais rápida que entrada | S | S1 animate.md, F29 |
| H3 | Não anima propriedade de layout (`width`, `height`, `top`, `left`, margens) por hábito; `transform` e `opacity` primeiro | S; B (B2) se trava a interação | S1 animate.md, S2 §6.A |
| H4 | Conteúdo visível no estado padrão (script que falha não esconde a página) | B (B2) | S1 animate.md, S2 critique.md cap |
| H5 | Em Persuade, um momento autoral em vez da mesma entrada em todo bloco; sem bounce por reflexo | E | S1 craft-floor.md, S2 tells.md §7, S3 |

### I. Responsividade

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| I1 | Nos viewports da spec, sem rolagem horizontal da página, sem texto cortado, CTA visível | B (B3) | S1 audit.md, S2 §4.7 |
| I2 | Cada layout de várias colunas declara o colapso no celular; o celular é uma composição, não o desktop espremido | S | S2 §4.7, S2 critique.md passe 10 |
| I3 | Breakpoint pelo conteúdo; container query quando o componente muda de contexto | S | F32, S1 adapt.md |
| I4 | Sobreposição (menu, popover) não é cortada por `overflow` do pai | B (B2) | S1 operate.md |
| I5 | Altura de tela com `dvh`, não `100vh` no celular | S | S2 §14 |
| I6 | Gesto de toque funciona (arrastar, slider), sem roubar a rolagem | B (B2) | S1 audit.md |

### J. Formulários

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| J1 | Rótulo persistente acima do campo; placeholder é exemplo, não rótulo | B (B1) se não há rótulo; senão S | F24, S1 clarify.md, S2 §4.6 |
| J2 | Requisitos de formato antes do envio, junto ao campo | S | S1 clarify.md, F23 |
| J3 | Validação ao sair do campo ou no envio, nunca enquanto digita; mensagem abaixo do campo e, se há várias, resumo no topo com link para cada uma | S | F18, F23, F24 |
| J4 | Dados preservados depois de erro de envio | B (B2) | F18, F23 |
| J5 | Obrigatório e opcional marcados de um jeito só | S | S1 clarify.md |
| J6 | `autocomplete` e `type`/`inputmode` corretos (e-mail, telefone, CEP, CPF só se for exigido) | S | F1 1.3.5 (AA para dados do usuário) |

J6 sobe para B (B1) quando o campo pede dado pessoal do próprio usuário sem `autocomplete` adequado (WCAG 1.3.5).

### K. Sistema e consistência

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| K1 | Usa o componente e o token que o repo já tem; não cria variante local | B (B4) | S1 polish.md, F33 |
| K2 | Um sistema de raio de canto, aplicado igual | B (B4) se definido; senão S | S2 §4.4 |
| K3 | Um conjunto de ícones, mesmo traço e peso; nada de emoji ou caractere Unicode como ícone | S; E para emoji | S1 craft-floor.md, S2 §9.E |
| K4 | Não reinventa affordance padrão (rolagem, controle de formulário, modal) por sabor | S | S1 operate.md, F22 (Jakob) |
| K5 | Modal só quando a tarefa pede interrupção ou foco protegido | S | S1 craft-floor.md, S1 operate.md |
| K6 | Superfícies que o navegador desenha (seleção de texto, scrollbar, anel de foco, sublinhado) coerentes com a paleta | S | S1 craft-floor.md |

### L. Anti-"cara de template de IA"

Sem direção, os modelos convergem para o centro da distribuição: Inter ou Roboto, gradiente roxo sobre branco, pouca animação [F34, F35]. A "correção" publicada para isso virou o novo padrão: creme com terracota, serifa de alto contraste, cara de jornal [S2 tells.md §3, S3, F36]. Por isso estes itens são **E**: sugestão no padrão, bloqueio só quando a spec marca `anti-template: estrito` (o padrão para Persuade e Experience) ou o `DESIGN.md` os proíbe. Em Operate, a régua é a do `app-screens.md` [S2 §13]. Um tell sempre justificado pelo brief ou pelo `DESIGN.md` não é defeito [S1, S3].

| ID | Tell | Fonte |
|---|---|---|
| L1 | Gradiente roxo/índigo, brilho, botão com glow; texto com gradiente | S2 tells.md §1, S1 craft-floor.md, F34 |
| L2 | Kit de cartões SaaS: tudo em cartões iguais, mesmo raio, mesma sombra cinza suave; três cartões de ícone + título + texto como estrutura da página; cartão dentro de cartão | S3, S1 craft-floor.md, S2 §9.C |
| L3 | Eyebrow: rótulo pequeno em caixa alta espaçada acima de cada título | S1 craft-floor.md (proibido), S2 tells.md §2, S3 |
| L4 | Numeração 01 / 02 / 03 em conteúdo que não é sequência | S1, S2 tells.md §4, S3 |
| L5 | Template de métrica herói: número grande, rótulo pequeno, estatísticas e acento | S1 craft-floor.md, S3 |
| L6 | Monoespaçada como fantasia de "técnico" em vez de código e dado | S1, S2 tells.md §4, S3 |
| L7 | Creme (#F4F1EA e vizinhos) com terracota/argila; preto quase-preto com um acento ácido | S3, S2 tells.md §3 |
| L8 | Glass e blur como decoração; borda colorida grossa à esquerda de cartão ou alerta; sombra dura deslocada fora de um mundo neobrutalista | S1 craft-floor.md |
| L9 | Cromo de template: strings com ponto médio ("A · B · C"), "PALAVRA — fragmento", seta "→" em todo link, bolinha de status decorativa, indicação "Role para baixo", carimbo de versão ou hora local como enfeite | S3, S2 §9.F |
| L10 | Painel gerado: "Bem-vindo de volta" com emoji, ícone em círculo colorido em cada KPI, sparkline em todo KPI, gráfico arco-íris, cabeçalho de tabela em caixa alta com listras | S2 app-screens.md §14 |
| L11 | Tela de produto falsa feita de `div` cinza | S2 §4.8, S2 tells.md §2 |
| L12 | Mesma entrada de fade-e-sobe em cada seção; hover que levanta todo cartão | S3, S2 tells.md §7 |

Remover os tells não basta: uma página sem eles e sem nada no lugar é um template educado [S2 tells.md §8]. Em Persuade, o revisor pergunta também se a página tem uma ideia própria do assunto que não serviria ao concorrente (passe "cubra o logo" [S2 critique.md passe 3]). A resposta fraca é sugestão, nunca bloqueio.

### M. Honestidade

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| M1 | Nada de lorem, "Acme", "John Doe", imagem cinza no lugar de conteúdo entregue | B (B5) | S2 §9.D, S2 critique.md caps |
| M2 | Número, depoimento, logo de cliente ou prova social só se reais ou marcados como exemplo | B (B5) | S2 §4.9, S2 tells.md §5 |
| M3 | Sem padrão enganoso: escolha com destaque desigual que engana, pedir de novo o que já foi recusado, cancelar mais difícil que aderir, consentimento confuso | B (B5) | F37, F38 |
| M4 | Total de tabela ou KPI bate com as linhas mostradas; contagem segue o filtro | B (B2) | S2 app-screens.md §11 |

### N. Desempenho percebido

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| N1 | Sem salto de layout quando chega dado, imagem ou fonte (espaço reservado) | S; B (B2) se faz clicar no lugar errado | S2 §6.D, S1 polish.md |
| N2 | Resposta à interação em até ~400 ms ou retorno visual imediato | S | F22 (Doherty), F20 |

### O. E-mail e relatório HTML

Os projetos de TI do usuário entregam muita interface assim, e o usuário pediu que conte muito. Cliente de e-mail não é navegador: o suporte a CSS varia por cliente (variáveis CSS, `position`, `<style>` e `display` falham ou funcionam pela metade no Gmail e no Outlook) [F47], e o tema escuro do cliente pode inverter as cores sem pedir [F45, F46].

| ID | Verificação | Classe | Fonte |
|---|---|---|---|
| O1 | `lang` (pt-BR) no `<html>` do e-mail e do relatório | B (B1) | F1 3.1.1, F45 |
| O2 | Tabelas de layout com `role="presentation"` em todas, inclusive as aninhadas; tabela de dados sem ele e com `<th>` e `scope` | B (B1) | F1 1.3.1, F44, F45 |
| O3 | Parte em texto puro (`multipart/alternative`) com o mesmo conteúdo e as mesmas ações do HTML | B (B2) se falta; S se diverge | F44, F46 |
| O4 | Com imagens desligadas, a mensagem continua legível e a ação continua visível; imagem com `alt` útil, decorativa com `alt=""`; nenhum texto importante só dentro de imagem | B (B1) | F1 1.1.1, F44 |
| O5 | Contraste ≥ 4,5:1 com folga, porque o tema escuro do cliente pode mudar as cores; logo e texto sobre fundo transparente testados em fundo escuro | B (B1) abaixo de 4,5:1; S para a folga | F1 1.4.3, F46 |
| O6 | Largura de leitura de 600 a 640 px no desktop e legível a 375 px sem rolagem horizontal; corpo ≥ 16 px, 14 px só em texto secundário | B (B3) nos tamanhos da spec; S nos demais | S1 harden.md, F28 |
| O7 | Só CSS que os clientes da spec suportam (estilo inline quando o cliente ignora `<style>`); nada depende de variável CSS, `position` ou JavaScript | B (B2) se quebra num cliente da spec; senão S | F47 |
| O8 | Assunto e primeira linha visível (pré-cabeçalho) dizem do que se trata; link com texto que faz sentido fora do contexto (não "clique aqui") | S; B (B1) para link sem nome | F1 2.4.4, S1 clarify.md |
| O9 | Relatório: tabela com cabeçalho fixo de sentido, números à direita em algarismos tabulares, unidade e período explícitos, total que bate com as linhas, data e hora de geração | B (B2/B5) se o total não bate; S nos demais | S2 app-screens.md §11 e §13 |
| O10 | Relatório vazio ou sem dado no período diz isso numa frase, no lugar da tabela, com o período consultado | B (B3) se a spec pede; S nos demais | F19 |
| O11 | Relatório impresso ou em PDF: quebra de página não corta linha de tabela; cabeçalho da tabela se repete | S | S1 adapt.md (Print Adaptation) |

## 7. O contrato de UI na spec

O UIUX Reviewer revisa contra a seção `## UI` que o Architect escreve em toda spec com `ui: sim`. Sem ela, o parecer da spec (`spec.md`, D2 (a)) devolve `lacunas`, que é só conselho. Campos:

```
## UI
- Superfície e modo: <telas ou componentes> · <Operate|Read|Persuade|Experience>
- Referência: <DESIGN.md | tokens em <path> | componente incumbente <path> | mock <path>>
- Estados exigidos: <por tela: padrão, carregando, vazio (quais), erro, sucesso, desabilitado, permissão>
- Como chegar a cada estado: <rota, fixture, parâmetro, dado de teste>
- Viewports: <padrão 375, 768, 1280, 1440>
- Copy fixa: <strings que não podem mudar, ou "nenhuma">
- Acessibilidade: WCAG 2.2 AA <+ exceções aprovadas pelo usuário>
- Anti-template: padrão | estrito
- Rodar: <comando, porta, dados de teste> | sem render (<motivo>)
- E-mail e relatório: <comando que gera o .html com dados de teste> · clientes de e-mail: <ex.: Outlook desktop, Outlook web, Gmail> · PDF: sim|não
```

## 8. Conflitos entre as três skills

As skills discordam em pontos concretos. O revisor não reprova por nenhum deles; segue a precedência da seção 2 e, sem contrato, registra como sugestão citando as duas posições.

| Ponto | impeccable [S1] | design-taste-frontend [S2] | frontend-design [S3] | Regra do revisor |
|---|---|---|---|---|
| Escopo | toda superfície, por modo | landing, portfólio e redesign; "não dashboards" (app em `app-screens.md`) | design novo ou reformulado | as regras de página do S2 só em Persuade/Experience |
| Eyebrow | proibido sempre | no máximo 1 a cada 3 seções no `SKILL.md`; proibido no `tells.md` | evitar | E (L3) |
| Travessão (—) | não fala, exceto o padrão "PALAVRA — fragmento" | proibido de todo no `SKILL.md`; "um ou dois leem como escrita" no `copy.md` | o padrão "PALAVRA — fragmento" é tell | só o padrão de rótulo é tell (L9); travessão em frase é sugestão de estilo |
| Fonte | escolher pela direção; fonte do sistema ok em Operate | evitar Inter por padrão; serifa muito desencorajada | escolher deliberadamente, nunca o padrão | contrato e `DESIGN.md` decidem; sem eles, sugestão |
| Tema claro/escuro | escolhido pela cena de uso | escuro obrigatório em página de consumidor | não fala | sugestão, salvo contrato |
| Imagem | quando o brief pede | quatro fotos reais, gerar se possível | conteúdo real | só M1 (placeholder) bloqueia |

## 9. Parecer

O revisor não grava arquivo. O parecer volta no bloco de retorno do role (`agents/uiux-reviewer.md`); no modo Orca, pelo `worker_done` descrito em `references/orca.md`. O Orchestrator anota os defeitos no `- Evidência:` da WP, como faz com o Reviewer de código.

```
status: ok|falha|bloqueado
evidência: método: <render (viewports) | só código (<motivo>)> · axe: <n violações> · capturas: <dir>
modo: <Operate|Read|Persuade|Experience> · personas: <2 ou 3>
defeitos:
- issue (blocking) [B1-B5] <arquivo:linha ou tela/estado/viewport> · <ID do checklist e regra> · <o que falhou> · <como reproduzir>
bloqueio: <uma linha ou nenhum>
próximo: <uma linha>
observações:
- suggestion (non-blocking) <ID> · <o quê> · <por quê>, máx. 5
- não verificado: <itens que exigiam render>, se houver
```

Regras do parecer, tiradas da revisão de design do GitLab [F39, F40] e das críticas de design [F42, S1 critique.md]: direto e específico ("o botão Salvar no rodapé", não "alguns elementos"); diz o que está errado, por que importa ao usuário e o que fazer; sem "considere explorar"; um defeito por linha; elogio só quando ajuda a manter o que funciona.
