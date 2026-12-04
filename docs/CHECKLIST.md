# Checklist

| Id | Feature | Depende de | Estado | Prova |
|---|---|---|---|---|
| T1 | O autor testa à mão, num jogo, a build de `dev` | | todo | 2026-12-03, 0.17.2: a D5Star Demo (`host.py --play`, o `rally` e o `rally_turbo`), "tudo ok" (fechou a release 0.17.2 A reorganização, tag `v0.17.2`); 2026-12-03, 0.17.6: "considera t1 feito" (T16, T17, T18, D4, D15, D5, D6, D7) |
| D1 | Outcome guarda `rolled` e `foe_rolled` | | dev | em `main` desde `afd3181`; o Pocket Festival e o Scrap Tribes já usam |
| D2 | PathManager e AssetManager acham o arquivo exportado | | dev | em `main` desde `d58f38e`; o Scrap Tribes já usa |
| T2 | O clone próprio, o Flow e o `CLAUDE.md` | | dev | `flow.py` abre o cabeçalho; `flow.py --workspace` lista a lib |
| T3 | A D5Star Demo: a lib roda sem jogo, com o `rally` | | dev | PR #1 (`bba246c`), 0.17.2: a smoke e a partida verdes (6 partidas iguais às guardadas); o boot pelo `game.tscn` limpo no `rally` e no `rally_turbo`; com o embalo em `+2` a partida fica vermelha |
| T4 | O pf na D5Star `v0.17.1` (sessão do pf) | | done | pf 0.43.8 (`1627ca6`, T12 do pf): o submódulo em `57d0103` (`v0.17.1`); a suíte inteira (674) e a build exportada, conferidas pela cabeça no git do pf em 2026-12-03 |
| T5 | O pf com a `w4v3s` como submódulo (sessão do pf) | | done | pf `7ef2e1b` + `1627ca6`: `addons/w4v3s` = Slaxis/w4v3s `f2dbfb8` (`v0.1.0`); `game/modules/w4v3s` = `module/` da lib = `0a3bba25` em 934010f, em HEAD e na lib; `tests/test_w4_copia.gd` vigia a cópia; `uses` com `w4v3s` |
| T6 | O sw1 no Flow (sessão do sw1) | | done | sw1 `e9f8eb7b`: o Flow no sw1, a D5Star e as libs só leitura, os itens do motor como pedidos R1 a R8; conferido pela cabeça em 2026-12-03 |
| T7 | O sw1 na D5Star `v0.17.1` (sessão do sw1) | T6 | done | sw1 `2eb638b1`: o submódulo em `57d0103` (`v0.17.1`) |
| T8 | A H3X4X e a C4RD5 no GitHub | T11 | done | 2026-12-03: o autor criou `Slaxis/h3x4x` e `Slaxis/c4rd5`; a cabeça enviou `main`, `dev` e `v0.1.0`; `ls-remote` = local (h3x4x `93964b0f`, c4rd5 `5e5f34a1`) |
| T9 | O sw1 com a H3X4X e a C4RD5 como submódulos (sessão do sw1) | T8, T6 | done | sw1 `930356bf`: `engine/h3x4x` em `93964b0f` e `engine/c4rd5` em `5e5f34a1`, as duas na `v0.1.0`; do commit do sw1: a suíte (750), o boot, o play check, e cinco sementes iguais byte a byte antes e depois |
| T10 | [P] `Gaming/` como repo git | | done | 2026-12-03: `git init` em `Gaming/` (`0a80e41`), só `CLAUDE.md`, `.claude/`, `.gitignore` e `.gitattributes`; os projetos ficam fora; sem remoto; `flow.py --workspace` igual |
| T11 | As letras dos ids e a versão inicial das libs | | done | 2026-12-03: mantidas as recomendadas (`D/H/K/A/S`, 0.1.0); o autor criou os repos com esses nomes sobre a proposta |
| T12 | Apagar o `FLOW-SETUP.md` | T9 | done | 2026-12-03: apagado; o que era duradouro está no `CLAUDE.md` de `Gaming/` |
| T13 | O SW4RM, escrito em cima das Things da 0.18.0 | T9, T20 | todo | |
| D3 | O major das Things (escopo do autor) |  | done | 2026-12-03: a spec, a análise e as decisões do autor em `docs/SPEC-0.18.md`; desdobrada nos packs P3 e P10 a P17 |
| D4 | A D5Star acha o módulo que uma lib traz (w4v3s:R1) |  | dev | 0.17.5: o `rally` pede o `placar` da lib de teste montada em `addons/placar` e as 6 partidas guardadas ficam iguais; 3 testes de lib em `test_modules`; sem a leitura das libs o rally nem ativa |
| D15 | A cena de um módulo pedido vale para o mod que o pede | D4 | dev | 0.17.5: o `rally_turbo` joga na quadra do `rally`; com o `scene_path` olhando só o ativo, o boot do turbo e o teste da cena ficam vermelhos |
| T14 | FlagFootballManager e SugarLoaf no workspace | | todo | |
| T15 | Os jogos da LXZ no workspace | | todo | |
| T16 | O corredor de testes e as suítes de módulos, defs e mescla | T3 | dev | 0.17.3, `ccbebe7`: `tests/run.tscn` com 28 testes verdes (rally 3, módulos 9, mescla 6, defs 8, mod 2); com o `+` da lib subtraindo, 12 ficam vermelhos; com o turbo em `+2`, 2 |
| T17 | O teste das camadas: nenhuma camada chama a de cima | T16 | dev | 0.17.4: `tests/test_layers.gd`, 4 testes verdes, 37 chamadas para cima em 21 arquivos listadas em `tests/layers.json`; um `God` no `log.gd` fica vermelho, e uma chamada listada que sumiu também |
| T18 | A medida de tempo na 0.17.1, no `rally` | T3 | dev | 0.17.3, `e21350f`: 20.000 turnos, 74.230 eventos, mediana 1.961 ms guardada; a lib intacta dá 0,99 a 1,12 vez; um laço de 3.000 voltas no despacho dá 1,71, vermelho |
| T19 | O resultado de hoje do sw1 e do pf, guardado (sessões dos jogos) | | todo | |
| D5 | A classe `Channel`, o catálogo por nome e a telemetria | T17, T18 | dev | 0.17.6: `channel/channel.gd`; 6 testes em `test_channel`; com a telemetria muda, 4 ficam vermelhos; o bench conta pela telemetria os mesmos 74.230 eventos, 1,03 vez a base |
| D6 | O nome próprio de cada Thing viva | D5 | dev | 0.17.6: `bola#3`, `voo#7`, dados pelo `God` antes das mecânicas entrarem; sem o nomeador, o teste do nome fica vermelho |
| D7 | As Things falam pelo `Channel`; a `Bus` e o `Air` saem | D6 | dev | 0.17.6: a Thing pensa no canal do nome dela e manifesta no `space`; sem `Bus`, `Air` e `mind`, seis autoloads; as 6 partidas guardadas iguais; sem fechar o canal na morte, o teste fica vermelho |
| D8 | O tocador de som sai da lib | D7 | dev | 0.17.7: cinco autoloads; com o `Radio` de volta na lista do plugin, o teste fica vermelho; o tocador é o A19 da w4v3s |
| D9a | O host: uma relação só de hospedagem | D7 | dev | 8 testes em `test_host`; as 6 partidas guardadas iguais; sem subir pelos hosts, o teste da profundidade fica vermelho; o tempo de 1,03 para 1,08 a 1,15 |
| D9b | O id com a cadeia inteira, o único formato | D9a | dev | 4 testes novos em `test_defs` (a cadeia inteira, a cadeia quebrada, sem def nem ancestor, o Def do jogo na raiz); as 6 partidas iguais; aceitar cadeia quebrada ou o campo def fica vermelho |
| D9c | Tudo dentro de tudo no JSON: `inside` | D9a | dev | a caixa de um mod com uma bola e um efeito dentro (a bola na velocidade 9 dada, mais 1 do efeito; o herdeiro tira a bola); mechanics, parts e kind são erro; as 6 partidas iguais; o assembler só com mecânicas ou o campo mechanics aceito ficam vermelhos |
| D9d | As tags | D9c | dev | a nativa `tag`; a bola do rally é `rapida` e o embalo só a alcança (as 6 partidas iguais); 2 testes em `test_host`; `reaches` sempre verdadeiro ou `is_a` sem as tags ficam vermelhos; o tempo 1,13 a 1,18 |
| D16 | O tempo do host e das tags volta para perto do guardado | D9d | dev | o bench de 1,13–1,18 para 0,96–0,99 do guardado (a 0.17.7 na mesma hora: 2056–2195 ms; agora 1874–1943 ms); `is_a` 1,35 → 0,48 µs, `table()` 0,62 → 0,24 µs; 2 testes em `test_host`, e o cache sem a chave do id ou sem a época fica vermelho |
| D17 | O `InsideValidator` avisa do que não faz sentido dentro | D9c | dev | `event.ponto` e `quadra` dentro de uma caixa são avisados com o porquê, a bola e os dados não; o rally sem aviso; sem a `table` na lista, o teste fica vermelho |
| D10a | O gancho único, `_on_received` | D9d | dev | `e.channel` lido nos três caminhos (o canal da coisa, o espaço, um canal público); as 6 partidas iguais; sem o `dispatch` marcar o canal, o teste fica vermelho |
| D10b | Escutar: `listens`, uma vez, onde passa primeiro | D10a | dev | `test_listens`: uma vez, onde passa primeiro; o porteiro segura no canal da coisa e o espaço não ouve; o canal de `on`; o aviso de quem escuta sem gancho; as 6 partidas iguais; o bench 0,95 a 1,01; sem a guarda de uma vez ou sem o envio no canal do alvo, fica vermelho |
| D10c | Os dois envios: `send_to` e `send` | D10b | dev | `send_to` chega só no canal da coisa e nada pousa; o rally inteiro em `send`; as 6 partidas iguais; o bench 0,96 a 1,08; `send_to` pelo caminho público fica vermelho |
| D18 | O mind refeito: a mecânica escuta só o host, o host repassa, e o peso de cada um decide a ordem | D10c | dev | `test_listens`: a mecânica não escuta no espaço, só a coisa, e ouve uma vez; a coisa mais pesada ouve primeiro, mesmo chegando depois; `test_channel`: um ouvinte ouve uma vez com duas orelhas, e o peso por evento; as 6 partidas iguais; o bench ~1,4 da 0.17.2, guardado de novo em 0.17.11 (2727 ms) com o sim do autor; sem a regra de uma vez, sem o peso no espaço ou repassando o que já chegou, fica vermelho |
| D11a | O `Universe`, e a `Table` herdeira dele | D9a | doing | |
| D11b | O `World` e o `Game` como `Node`; o módulo nomeia o universo | D11a | doing | |
| D12a | A `Species`: o campo tipado e a combinação por espécie | D10c | doing | |
| D12b | As marcas de um evento declaradas | D12a | doing | |
| D12c | A referência quebrada para o boot | D12a | doing | |
| D13 | As Things comuns como conteúdo da lib (a desdobrar) | D12a, D4 | todo | |
| D14 | As camadas: nada chama a de cima (a desdobrar) | D7 | todo | |
| T20 | A migração: os guias, as libs e a tag, sem conversor (a desdobrar) | D8, D11b, D13, D14, T19 | todo | |
