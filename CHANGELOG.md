# Changelog

## 0.1.4 — 2026-12-07

Lições repetidas do Maestri viram script.

- Raiz estável da skill: o `inventario.sh` mantém o link `~/.claude/sdd-karazhan/sk` apontado para a raiz física da versão instalada (cria se falta, troca se aponta para outra versão ou quebrou, só avisa se o caminho existe e não é link). `$SDD_SK_LINK` troca o caminho. Roles, notas e delegações usam caminhos sob o link, que sobrevivem à atualização do plugin. O stdout do inventário não muda.
- `recrutar.sh`: recruta no Maestri com role, ícone e cor do papel, lê o nome final (`<Nome> #2`), põe `.maestri/` no `info/exclude`, cria e conecta a nota `tasks-<nome final>` e lê a tela até ocioso, mandando só as teclas da tabela `maestri.telas` do `config.json` (trust do Claude e do Codex, update do Codex, hooks do Codex). Hooks nunca são aceitos: a tecla segue sem confiar. Saídas: 0 ocioso, 2 argumento inválido, 3 `maestri` falhou, 4 tela desconhecida ou que pede decisão, 5 timeout.
- `espera.sh`: lê a tela até o agente ficar ocioso, sem mandar tecla; rode antes de ler um retorno. Mesmos códigos de saída.
- `nota.sh`: imprime a nota `tasks-<Nome>` do Builder, do Reviewer ou do pouso, com o `wp-check` sob o link. Builder e Reviewer levam o bloco da WP de `tasks.md` e a seção da WP de `spec.md` copiados literalmente; o pouso não leva bloco nem seção, só o `wp-check` com `--tudo` e o critério. O Orchestrator cria a nota (`recrutar.sh --nota`, `maestri note create --name` ou `note write`).
- `references/recrutamento.md` e `references/ciclo.md` usam os três scripts e o link; os comandos `maestri` à mão ficam como alternativa.

**Migração**
- Rode o `inventario.sh` uma vez para criar o link.
- Roles criados até a 0.1.3 gravaram o caminho de versão do cache (`.../plugins/cache/sdd-karazhan/sdd-karazhan/0.1.3/skills/sdd-karazhan`), que some na atualização. Na próxima sessão o Orchestrator compara cada role com o texto gerado com o link e mostra o diff. Eles são reescritos uma vez, só com o seu ok: `maestri role write` continua só com o usuário, de preferência sem recruta vivo com aquele role, porque reescrever pode reiniciá-lo. Sem o ok, o Orchestrator não recruta com o role antigo (o do `Orchestrator` segue como está).

## 0.1.3 — 2026-11-16

- `bash-guard.sh`: hook `PreToolUse` para `Bash` (`hooks/hooks.json`). Acha, por heurística, os alvos de escrita do comando (`>`, `>>`, `&>`, `N>`, `tee`, `sed -i`, `perl -i`, destino de `cp`/`mv`/`install`/`ln`, origem do `mv`, `rm`, `touch`, `truncate`, `dd of=`), também dentro de `&&`, `||`, `;`, `|` e `bash -c '...'`, com chaves sem aspas expandidas e glob sem aspas bloqueado quando pode casar com alvo proibido, e aplica as regras do `path-guard.sh`: o Builder não escreve pelo shell fora dos paths, em `.sdd-role`, em `tests/aceite/**` nem fora do worktree; o Reviewer não escreve. `/dev/null`, `/dev/std*`, `/tmp`, `/private/tmp` e `$TMPDIR` ficam livres. Limites (em `guardrails.md`): escrita por dentro de programa (`python`, `node`), alvo com `$`, crase, `~` ou `$'...'`, `$(...)`, `xargs`, `find -exec` e symlink (a resolução é só lexical); valem o role, o `pre-commit` e o `wp-check.sh`.
- `lib/guard.sh`: `canon`, `norm`, raiz do worktree, leitura do `.sdd-role` e regras do Builder saem do `path-guard.sh` e são usadas pelos dois hooks. O `path-guard.sh` não muda de comportamento.
- Suíte volta a passar no `/bin/bash` 3.2 do macOS: sintaxe do `case` dentro de `$( )` no `wp-check.sh` e `agents/orchestrator.md` dentro do limite de 250 palavras.

- `wp-check.sh`: sem `feat/<slug>`, a base sai da branch da WP (`feat/NNN-slug-WP-NN` sem o sufixo, também com HEAD desanexado no worktree do Reviewer). `main` fica como último recurso e aparece no resumo como `base: main (aviso: …)`, para `fora-dos-paths: falha` não ser lido como defeito da WP.
- Orchestrator não roda `wp-check.sh` nem testes: a evidência é do Builder (sem flag) e do Reviewer (`--regressao`). Antes do commit, `diff` e `fora-dos-paths` saem vazios e não são evidência.
- Worktree sem `setup.sh`: o Git Manager devolve `bloqueado` em vez de deixar o Builder instalar dependência, o que cai em prompt de permissão e para o andar.
- Dispensar agente no Maestri apaga também a nota `tasks-<Nome>` dele, antes do `dismiss`. Antes a nota ficava órfã no canvas, fora do alcance do CLI. O ok do usuário para dispensar cobre as duas; `painel-NNN-slug`, notas de quem continua e notas do usuário ficam.

## 0.1.2 — 2026-10-24

- Worktrees das WPs e do Reviewer ficam dentro do repo, em `.worktrees/WP-NN` e `.worktrees/rev`, escondidos pelo `info/exclude` do git. Nada mais de pastas irmãs na raiz de projetos.
- `scaffold.sh` cria `.claude/specs/.gitignore`: `equipe.md`, `painel.md`, `karazhan.json`, `mapa.md` e `bloqueios.md` não vão para o git.
- Arquivos versionados (`tasks.md`, `decisoes.md`) usam o papel (`Dono: Builder`), nunca o nome do personagem.
- `mapa-padrao.md` e exemplos da rubrica sem nomes de repos ou serviços internos.

**Migração**
- Worktrees antigos em `../<repo>-WP-NN` e `../<repo>-rev`: o andar em curso continua neles (os caminhos saem do `git worktree list`). No pouso, o Orchestrator propõe `git worktree remove` dos que estão limpos e integrados, só com o seu ok.
- `equipe.md`, `painel.md`, `karazhan.json`, `mapa.md` ou `bloqueios.md` já commitados em `.claude/specs/`: rode o `scaffold.sh` uma vez e `git rm --cached` neles. Guarde antes uma cópia do `karazhan.json`: o `pull` desse commit noutro clone apaga o arquivo local (presets).

## 0.1.1 — 2026-10-24

- Nome no canvas é o personagem (inicial maiúscula); o badge mostra o papel. Roles do Maestri genéricos e globais.
- Tudo do agente fica na nota `tasks-<Nome>`.
- Orchestrator se renomeia com `maestri arrange`; o role `Orchestrator` é atribuído por você, uma vez, pelo app.
- Ícone e cor por papel no `recruit`. `maestri role delete` só com o seu ok.

**Migração (breaking)**
- Engineer virou **Builder**: chave `eng` → `bld`, `eng_max` → `bld_max`. `role=eng` e `eng_max` ainda são aceitos.
- Roles antigos (`Engineer`, roles com nome de personagem): `maestri role list` e `maestri role delete "<Nome>"`.

## 0.1.0 — 2026-10-23

- Primeira versão: convocação por inventário, contrato em níveis, oráculo de aceite, guardrails (`path-guard`, `pre-commit`, `wp-check`) e elenco de Warcraft.
