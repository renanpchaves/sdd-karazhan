# Decisões

Entrada: `## data · papel · decisão` (papel, não o nome do agente: este arquivo é versionado), com racional, alternativas, custo de reverter e escopo.

## 2026-11-15 · Orchestrator · folha da 001-guarda-bash
- Pedido: o usuário pediu um time pequeno para fechar a lacuna da guarda (Builder editando arquivo pelo shell), com o Reviewer aprovando antes de atualizar o plugin.
- Tamanho Pequena, nível 1: 1 área (guarda de hooks: hooks.json + hooks/*.sh + tests/ + manifests de versão); sem banco, integração ou auth.
- Architect subagente (Pequena), Git Manager subagente (Pequena), Builder terminal claude/capaz (guarda é segurança: tier capaz), Reviewer terminal Codex.
- Recon não convocado: repo pequeno e conhecido; o Architect lê hooks/, tests/test_guard.sh e lib/ direto.
- Desvio: o inventário diz `repo: novo` e `testes: não` porque só reconhece Python; o repo é bash com suíte em tests/run.sh. Tratado como brownfield com testes.
- Desvio: o repo não tem setup.sh nem pytest. O oráculo de aceite fica em tests/aceite/test_wp01_*.py (pytest chamando bash) e o Git Manager cria um .venv com pytest em cada worktree (excluído pelo info/exclude), no lugar do setup.sh. A suíte do plugin (tests/run.sh) é evidência obrigatória a mais.
- Desvio: presets Antigravity, OpenCode e Shell continuam fora do karazhan.json (mesmo desvio da feature anterior).
- Commit: o commit pré-revisão fica na branch da WP (local); nada entra em main antes do `aprovado` do Reviewer, como o usuário pediu. Push só com o ok do usuário.
- Ajuste do usuário (2026-11-15): Git Manager vira terminal no canvas (Mekkatorque), em vez de subagente; o Architect da spec segue subagente porque já estava escrevendo.

## 2026-11-15 · Orchestrator · bloqueio do Architect: run.sh já falha no HEAD
- O oráculo exige `bash tests/run.sh` com 0, mas no HEAD 1cdd92b falham test_docs (agents/orchestrator.md com 253 palavras, limite 250) e test_wp_check (wp-check.sh:98, `case` dentro de `$( )`, não parseia no /bin/bash 3.2 do macOS).
- Decisão: entram no Possui da WP-01 como correção mínima: enxugar orchestrator.md e só a sintaxe da linha 98 do wp-check.sh, sem mudar comportamento. Alternativa (relaxar o critério) rejeitada: o Reviewer roda o wp-check em HEAD desanexado, justamente o caminho quebrado no macOS. Custo de reverter: baixo. Escopo: só esta WP.
- path-guard.sh e tests/test_manifests.sh entraram no Possui (helper comum em lib/ e versão 0.1.3); docs/** e tests/run.sh saíram (não precisam mudar).

## 2026-11-16 · Orchestrator · checkpoint da spec
- O usuário mandou seguir ("Pode voltar de onde parou") depois de ver o resumo da spec; tomado como ok do checkpoint. Builder recrutado em .worktrees/WP-01.

## 2026-11-16 · Orchestrator · bloqueio do Builder: test_docs também falha em architect.md e builder.md
- `agents/architect.md` e `agents/builder.md` têm 251 palavras cada (limite 250). O test_docs para no primeiro fail, por isso só o orchestrator.md apareceu antes.
- Decisão: os dois entram no Possui da WP-01, cada um enxuga 1+ palavra sem mudar regra. Mesmo racional da decisão anterior. Custo de reverter: baixo.
- Lacuna apontada pelo Builder: `mv fora/x dentro/x` remove a origem fora dos paths. Decisão: entra na WP-01 (a origem do `mv` também conta como alvo de escrita), com casos em tests/test_bash_guard.sh; o oráculo não muda.

## 2026-11-16 · Orchestrator · terceira falha antiga do test_docs: convocacao.md
- `references/convocacao.md` tem 1110 palavras (limite 1050); estava escondida atrás das falhas dos agents/*.md no mesmo teste. O Builder conferiu as três checagens de tamanho: é a última.
- Decisão: entra no Possui da WP-01; cortar ≥ 60 palavras só de prosa, sem mudar regra, tabela, exemplo de folha nem comando. O Reviewer confere o diff do convocacao.md frase a frase contra a versão anterior.

## 2026-11-16 · Orchestrator · segunda devolução da WP-01
- Reviewer: ponto 1 (glob/chaves sem aspas no alvo) é DEFEITO: com paths=tests/**, `tee tests/{aceite,outro}/x.py` passa e grava em tests/aceite. Pontos 2 ($, crase, ~, $'...'), 3 ($(...), crases, xargs, find -exec) e 4 (symlink) são LIMITE.
- Decisão: o mesmo Builder corrige o ponto 1 (defeitos distintos a cada rodada, não o mesmo erro duas vezes; regra dos dois erros não se aplica) e documenta em guardrails.md os limites 2 a 4 com exemplos. Se a próxima revisão devolver de novo, Builder novo com contexto limpo.

## 2026-12-07 · Orchestrator · folha da 002-licoes-em-script
- Pedido: o usuário aprovou levar ao código as lições repetidas do Maestri, em versão Pequena, com três itens: recrutamento por script (trust, tela de update, nome da nota, `.maestri/` no exclude, espera por ocioso), nota do agente com a seção da spec copiada literalmente, e raiz da skill estável nos roles (hoje os roles gravam o caminho da versão do cache, que some na atualização).
- Tamanho Pequena, nível 1: uma área (scripts de recrutamento + references + tests + manifests); os três itens mexem juntos em `references/recrutamento.md`. Sem banco, integração nova ou auth.
- Architect subagente e Git Manager subagente (Pequena); Builder terminal claude/capaz; Reviewer terminal Codex.
- Recon não convocado: repo pequeno e conhecido.
- Desvio (mesmo da 001): o inventário diz `repo: novo` e `testes: não` porque só reconhece Python; o repo é bash com suíte em tests/run.sh. Oráculo em tests/aceite/test_wp<NN>_*.py (pytest chamando bash) e .venv com pytest por worktree no lugar do setup.sh; `bash tests/run.sh` é evidência obrigatória a mais.
- Fora do andar, por decisão do usuário: Reviewer Codex sem terminal (fica como alternativa futura; o terminal segue padrão), Git Manager como script, métricas de custo, suporte a bash/Lovable no inventário, validação do `Possui` e detecção do Codex no inventário.

## 2026-12-07 · Architect · fatiamento e contrato da 002-licoes-em-script
- Quatro WPs: WP-01 link estável (inventario.sh, `sk_link` em lib/common.sh, tests/lib.sh exporta SDD_SK_LINK no TMP para a suíte nunca tocar o HOME real); WP-02 nota.sh (depende da WP-01 por `sk_link`); WP-03 recrutar.sh + espera.sh + lib/maestri.sh + chave `maestri` no config.json (paths disjuntos, sem dependência); WP-04 documentação, CHANGELOG com migração e versão 0.1.4 (depende das três). Arquivos compartilhados (recrutamento.md, ciclo.md, README, CHANGELOG, manifests, test_docs.sh) ficam só na WP-04.
- Alvo do link = caminho físico da skill (`pwd -P`), para o inventário chamado pelo próprio link não apontar o link para si mesmo. Caminho que existe e não é link não é tocado.
- Telas: tabela fechada em config.json (hooks_codex sem tecla, trust_claude, trust_codex, update_codex), lida só nas últimas 25 linhas do `maestri check`, com prioridade tela > ocupado > pronto > nada. Ocioso exige um trecho positivo de `pronto` em duas leituras seguidas; sem ele, tela estável vira "desconhecida" (sai 4) em vez de sucesso falso. Os textos reais não foram capturados: os trechos são conservadores e configuráveis. A tecla do trust do Codex (Enter na opção 1) não veio medida das lições; fica na tabela para o usuário corrigir sem código.
- Recrutar cria nota e connect antes de tratar as telas: tela desconhecida deixa o agente já ligado à nota, só esperando a decisão do Orchestrator.
- Conflito para o pouso: tests/aceite/test_wp01_guarda_bash.py (da 001) fixa a versão 0.1.3, roda na `--regressao` da WP-04 (glob test_wp01_*) e no `--tudo`, e quebra depois do salto para 0.1.4. A delegação proíbe o Architect de tocá-lo; decisão do Orchestrator antes da WP-04 (proposta: aposentar o arquivo para .claude/specs/archive/hooks/001-guarda-bash/, já que tests/test_bash_guard.sh cobre o hook na suíte).

## 2026-12-07 · Orchestrator · checkpoint da spec 002
- O usuário aprovou a spec (4 WPs) e a recomendação sobre o oráculo da 001: o Architect tira de `tests/aceite/test_wp01_guarda_bash.py` só as checagens de versão 0.1.3 (sem skip); o resto da guarda continua na regressão. Alternativa (aposentar o arquivo) rejeitada para manter a cobertura do hook no `--tudo`. Custo de reverter: baixo.
- Execução: WP-01 e WP-03 em paralelo (paths disjuntos), WP-02 depois da WP-01, WP-04 por último. Cada Builder é dispensado, com a nota, assim que a WP dele entra em `feat/002-licoes-em-script` (o usuário não quer agente parado no canvas).

## 2026-12-07 · Architect · emenda no oráculo da 001
- Com o ok do usuário no checkpoint, saiu de tests/aceite/test_wp01_guarda_bash.py o teste `test_versao_013_e_changelog` inteiro (só conferia versão 0.1.3 nos manifests e no CHANGELOG). Sem skip nem xfail; as demais checagens da guarda ficam. A versão passa a ser coberta por test_wp04_docs_versao.py. Custo de reverter: baixo.

## 2026-12-07 · Orchestrator · roles e telas reais no recrutamento da 002
- Roles: o `Reviewer` global está igual ao `agents/reviewer.md`; o `Builder` difere numa palavra ("Você implementa" × "Implementa", o corte de palavras da 001), sem mudança de regra. Recrutado com o role como está; a reescrita fica para a migração da WP-04, com o ok do usuário.
- Telas medidas no recrutamento: Claude Code ocioso mostra `shift+tab to cycle` e não `? for shortcuts`; o Codex abre na tela "Hooks need review" e segue sem confiar nos hooks com a opção 3. O contrato da WP-03 foi emendado pelo Architect antes de o Builder da WP-03 começar.

## 2026-12-07 · Architect · emenda da WP-03 com telas medidas
- O Orchestrator capturou no `maestri check` a tela de hooks do Codex e as linhas de pronto do Codex e do Claude Code. `pronto` ganha `shift+tab to cycle` (o Claude Code ocioso não mostra `? for shortcuts`; trabalhando, a mesma linha traz `esc to interrupt`, e a prioridade ocupado > pronto resolve).
- `hooks_codex` passa a casar `Hooks need review` + `Continue without trusting`, com a tecla `\e[B\e[B\n` (opção 3, segue sem confiar). A regra de nunca aceitar hooks continua. O trecho solto `hook` saiu porque casaria com a saída normal de quem trabalha neste repo. Tela de hooks sem a opção de continuar sem confiar cai como desconhecida (sai 4, sem tecla). Fixtures do oráculo com os textos reais.

## 2026-12-07 · Orchestrator · rodada 1 da WP-03 reprovada
- Reviewer devolveu quatro pontos. Três voltam ao Builder como defeito: nome final lido também do stderr (recrutar.sh:68, a spec diz stdout); tela de hooks sem "Continue without trusting" pode sair 0 se houver marcador de pronto (maestri.sh:107, o aceite diz sair 4 sem tecla); leitura feita depois do prazo pode declarar ocioso (maestri.sh:147, a spec diz ler até o timeout).
- O quarto (maestri.sh:77, linhas em branco finais removidas antes do recorte da janela) não é defeito: o `maestri check` real termina com dezenas de linhas em branco, e sem o corte a janela nunca vê o pronto. O Architect explicita isso na spec. Custo de reverter: baixo.
- Primeira reprovação: o mesmo Builder corrige.

## 2026-12-07 · Architect · janela da tela sem brancos finais (decisão do Orchestrator)
- Na revisão da WP-03, o Reviewer apontou que lib/maestri.sh corta as linhas em branco finais antes de pegar as últimas `janela` linhas. O Orchestrator decidiu que o Builder está certo: o `maestri check` real termina com dezenas de linhas em branco (medido no Codex) e, sem o corte, a janela só teria brancos. A spec da WP-03 passa a dizer "sem CR e sem as linhas em branco finais". O oráculo não muda: nenhuma fixture depende de brancos finais.

## 2026-12-07 · Orchestrator · regra de tela parcial na WP-03
- O Builder generalizou o critério "tela de hooks sem `Continue without trusting` sai 4": uma tela que traz o primeiro trecho de uma entrada da tabela sem os demais vira classe `nada`, mas só nas entradas cujo primeiro trecho não abre outra entrada (hoje hooks e update; trust fica fora por ser palavra comum). Aceito: cumpre o critério sem amarrar o código ao id e evita prender agente que só escreve "trust". Custo de reverter: baixo.

## 2026-12-07 · Orchestrator · rodada 2 da WP-03 reprovada: Builder novo
- Reviewer devolveu dois pontos. Defeito: lib/maestri.sh:77 tira as linhas em branco finais antes do CR, então brancos em CRLF ficam e empurram o pronto para fora da janela; a spec diz "sem CR e sem as linhas em branco finais".
- Fora de contrato: recrutar.sh:63 não remove duplicatas de `.maestri/` que já estavam no exclude; a spec manda garantir a linha sem apagar o resto, e duplicata prévia não foi criada pelo script. Vai como observação, não reprova.
- Segunda reprovação da WP-03 por outro motivo: regra dos dois erros (references/ciclo.md, passo 6). Builder novo, de contexto limpo, no mesmo worktree e guarda, com os defeitos; o antigo para e sai do canvas com a nota.

## 2026-12-07 · Orchestrator · rodada 1 da WP-01 reprovada
- Dois defeitos aceitos, ambos baratos: `sk_link` com `echo` não imprime valor que começa com hífen (common.sh:13); com `CDPATH` definido, o `cd` imprime o caminho e o inventário recria um link que já estava certo (inventario.sh:31). O mesmo Builder corrige.
- Limite do contrato para as próximas rodadas: outros valores patológicos de ambiente (além de hífen no início e `CDPATH`) ficam fora de contrato e vão em observações.

## 2026-12-07 · Orchestrator · rodada 2 da WP-01 reprovada: Builder novo
- Reviewer devolveu as mesmas duas classes de defeito da rodada 1, em pontos que a correção não cobriu: valor de `SDD_SK_LINK` com hífen inicial ainda chega como opção a `dirname`, `ln` e `rm` (inventario.sh:34 e 39); `CDPATH` ainda afeta o `cd` que monta `ROOT` em lib/common.sh:6 na chamada pelo link. Dentro do contrato (as duas classes foram aceitas na rodada 1).
- Segunda reprovação da WP-01: regra dos dois erros. Builder novo, de contexto limpo, no mesmo worktree, com a instrução de varrer as duas classes em todo o Possui. O antigo sai do canvas com a nota.

## 2026-12-07 · Orchestrator · rodada 3 da WP-01 reprovada
- Defeito: `SDD_SK_LINK` igual a `-` faz o `cd -- -` ir para `OLDPWD` (inventario.sh:32). Efeito pequeno (o link correto é recriado), mas está na classe "hífen no início" aceita na rodada 1. Primeira reprovação do Builder novo: ele mesmo corrige (caminho relativo prefixado com `./`).
- Daqui em diante, para a WP-01: qualquer outro caso de borda de ambiente vai em observações; a WP só volta por critério do aceite que falhe.

## 2026-12-07 · Orchestrator · critério restrito na rodada 3 da WP-03
- Mesma regra da WP-01: a partir da rodada 3, a WP-03 só reprova por critério do aceite que falhe; outros casos de borda vão em observações. Motivo: o contrato é fechado e as rodadas 1 e 2 já trataram os casos dentro dele.

## 2026-12-08 · Orchestrator · rodada 1 da WP-04 reprovada; modo dos scripts novos
- Reviewer achou `nota.sh`, `recrutar.sh` e `espera.sh` com modo 100644 no git, enquanto os demais scripts de `scripts/` são 100755; a prosa da WP-04 os chama direto. Correção na origem, não na prosa: o Git Manager marca os três como executáveis na feature (metadado, sem mudar conteúdo das WP-02 e WP-03 já aprovadas) e faz merge na WP-04.
- Os outros dois pontos (pouso do `nota.sh` sem o bloco da WP e a seção da spec; seção ausente só sai 2 para builder e reviewer) são prosa que contradiz o comportamento real: dentro do critério. O mesmo Builder corrige (primeira reprovação).

## 2026-12-08 · Orchestrator · pouso da 002: `testes: ausente` no --tudo
- O `wp-check.sh --tudo` saiu 0 com `aceite: ok` (147/147) e `testes: ausente`: o wp-check não detecta runner genérico neste repo, cuja suíte é `bash tests/run.sh`. O Reviewer rodou `bash tests/run.sh` em separado (saída 0, 15/15). Bloqueio resolvido: a suíte do repo satisfaz o `testes: ok` do pouso. Mesmo cenário da 001. Melhoria possível depois: o wp-check reconhecer `tests/run.sh`.

## 2026-12-08 · Architect · oráculo de aceite da 003-orca aprovado
- O usuário aprovou o oráculo (`tests/aceite/test_wp0{1..6}_*` da 003 e `orca_falso.py`, commit 829ddbc) e a quebra em seis WPs, ponto a ponto:
  1. interface do `recrutar.sh` no Orca (`<Papel> <Nome> --dir --nota --titulo [--tier] [--contingencia-claude]`);
  2. esquema de `orca.papeis` (`forma`, `familia`, `tier`, `role`), com o Git Manager subagente Claude barato (Haiku) e a chave do UIUX Reviewer fixada como `uiux-reviewer` (`worker`/`claude`/`capaz`), para a 004 usar o mesmo nome;
  3. interface do `delegar.sh` (`<dispatchId> --wp <WP-NN> --nota <arquivo>`);
  4. comentário do painel `<NNN-slug>: X/Y pronto`, sem a onda;
  5. emendas nos oráculos da 002 (inventário com nove linhas, `SDD_MODO=maestri` no oráculo do recrutar, versão exata fora do oráculo de docs);
  6. formatos do Orca supostos; o `dispatchId` do `worker-start` é conferido no primeiro uso real;
  7. os oráculos da 001 e da 002 entram na regressão das WPs da 003 pelo número;
  8. o teste de shell da WP-02 passa a se chamar `tests/test_worktree_orca.sh`, para não confundir com o `tests/test_worktrees.sh` existente.
- Alternativa rejeitada: chave `UIUX Reviewer` (com espaço), como os outros papéis; o usuário preferiu o nome estável `uiux-reviewer`. Custo de reverter: baixo (uma chave no config e um teste). Escopo: 003-orca e o ponto de integração com a 004.
- Próximo: commit do oráculo em `feat/003-orca` pelo Git Manager e a WP-01. Nenhuma WP começou.
