# Roadmap · D5Star

O que veio antes da 0.17.0 está nas tags (`v0.1.0` a `v0.17.0`) e no histórico do git.

Este roadmap é também o do workspace (`Gaming/`): a D5Star é o `home`, e a sessão aberta em `Gaming/` é a cabeça. Os
itens `T` que um jogo executa dizem quem: a cabeça não escreve num jogo, ela deixa o recado em
`Gaming/.claude/handoff/<jogo>.md` e confere pelo `flow.py`. A ordem é do autor (2026-12-03): "liberar o pocket festival
primeiro e o sw1 depois"; depois o SW4RM e "um release major no framework base da lib, as things. mas eu te instruo
pra frente".

## Releases

| Release | Packs | O que o autor vê |
|---|---|---|
| 0.17.0 A tela feita de Things | | a View e o ViewHost (2026-11-18) |
| 0.17.1 O clone próprio | P1, P2 | o que estava em `main` sem tag ganha versão, e a lib passa a ser mudada só no clone próprio, com plano |
| A reorganização | P4, P5, P6 | o pf e o sw1 montam a D5Star e as libs como submódulos, numa tag, e cada sessão escreve só no seu projeto |
| O SW4RM | P7 | a lib de IA e enxame (antes F00LZ) existe, com o histórico, e o sw1 a pede como pede as outras |
| O major das Things | P3, P8 | o framework base da lib, as Things, numa versão `x` ou `y` que quebra; o escopo vem do autor |

## Packs

| Id | Pack | Features | Release |
|---|---|---|---|
| P1 | Soltos depois da 0.17.0 | D1, D2 | 0.17.1 |
| P2 | O nível do motor | T2 | 0.17.1 |
| P3 | A suíte sem jogo | T3 | O major das Things |
| P4 | O pf liberado | T4, T5 | A reorganização |
| P5 | O sw1 liberado | T6, T7, T8, T9 | A reorganização |
| P6 | O workspace arrumado | T10, T11, T12 | A reorganização |
| P7 | O SW4RM | T13 | O SW4RM |
| P8 | As Things | D3, D4 | O major das Things |
| P9 | Fora do workspace | T14, T15 | |

## Backlog

| Id | Item | Release |
|---|---|---|
| D1 | 2026-11-19 Outcome guarda o que os dados de cada lado somaram, `rolled` e `foe_rolled` (`afd3181`) | 0.17.1 |
| D2 | 2026-11-28 PathManager e AssetManager acham o arquivo de um jogo exportado pelo seu `.import` ou `.remap` (`d58f38e`) | 0.17.1 |
| T2 | [D] 2026-12-03 "isolar a D5star": o clone próprio em `Gaming/d5star`, o Flow e o `CLAUDE.md` do repo | 0.17.1 |
| T3 | [P] 2026-12-03 um projeto-hospedeiro no nível do motor (um Godot mínimo com a D5Star e as libs), para a suíte delas rodar sem um jogo | O major das Things |
| T4 | [D] 2026-12-03 "liberar o pocket festival primeiro": o pf sobe `addons/d5star` para `v0.17.1` (hoje em `afd3181`). Quem: a sessão do pf, pelo `handoff/pf.md` | |
| T5 | o pf troca a pasta `addons/w4v3s` pelo submódulo `Slaxis/w4v3s` em `v0.1.0`, e `game/modules/w4v3s` fica como cópia de `module/`, vigiada por um teste ([D] 2026-12-03, até o D4). Quem: a sessão do pf | |
| T6 | o sw1 entra no Flow: `/flow init indie` (o `plan.json` vira `flow.json`, o `process.md` vira `flow.md`), `uses` com a D5Star, e o roadmap passa os itens do motor a pedidos. Quem: a sessão do sw1 | |
| T7 | o sw1 sobe `addons/d5star` para `v0.17.1` (hoje em `d58f38e`, o mesmo código). Quem: a sessão do sw1 | |
| T8 | a H3X4X e a C4RD5 no GitHub: o autor cria `Slaxis/h3x4x` e `Slaxis/c4rd5`, vazios; a cabeça envia `main`, `dev` e `v0.1.0` | |
| T9 | o sw1 troca `engine/h3x4x` e `engine/c4rd5` pelos submódulos no mesmo caminho, provando com as mesmas sementes byte a byte. Quem: a sessão do sw1 | T8 |
| T10 | [P] 2026-12-03 `Gaming/` como repo git pequeno e privado, só com `CLAUDE.md` e `.claude/`, para as regras e os recados terem histórico | |
| T11 | as letras dos ids (`D`, `H`, `K`, `A`, e `S` para o SW4RM) e a versão inicial 0.1.0 da H3X4X e da C4RD5: confirmar antes do T8, porque a tag enviada não muda | |
| T12 | apagar `Gaming/FLOW-SETUP.md`, como ele mesmo pede, quando o sw1 estiver liberado | T9 |
| T13 | [D] 2026-12-03 o SW4RM, "o addon de IA", antes F00LZ: "as tecnicas de swarm intelligence so ficaram no brinquedo e nao foram pra lib. entao pronto, mais trabalho pra ca". `Gaming/libs/sw4rm` com o histórico do F00LZ (`engine/f00lz` do `main` do sw1), o Flow e o roadmap do J399 do sw1. Hoje o enxame vive no brinquedo (`k3n/ScrapWarriorsOne/tools/sw4rm/`) e no conteúdo do sw1 (`mechanic/*_brain`, `thing/ai/`, `mechanic/swarm/`) | |
| D3 | [D] 2026-12-03 "um release major no framework base da lib, as things. mas eu te instruo pra frente": o escopo vem do autor, e se desdobra com `/roadmap unfold`. A spec chegou em 2026-12-03 e está, com a análise e as decisões em aberto, em `docs/SPEC-0.18.md` | |
| D4 | w4v3s:R1 · [P] 2026-12-03 achar o módulo que uma lib traz: hoje o `ModuleManager` só olha `res://game/modules` e `user://modules`, então o `module/` daqui tem que ser copiado para dentro do jogo. Adotado para o major das Things, porque mexe no `ModuleManager` ([D] 2026-12-03) | |
| T14 | o FlagFootballManager (parado, na D5Star 0.4.x) e a SugarLoaf entram no workspace; conferir se `sugar-loaf/engine/` é uma cópia antiga da D5Star | |
| T15 | os jogos da LXZ entram no workspace quando o autor disser quais | |

## Pedidos

| Id | Para | Pedido | Espera | Estado |
|---|---|---|---|---|
