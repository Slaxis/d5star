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
| 0.17.2 A reorganização | P4, P5, P6 | o pf e o sw1 montam a D5Star e as libs como submódulos, numa tag, e cada sessão escreve só no seu projeto |
| O SW4RM | P7 | a lib de IA e enxame (antes F00LZ) existe, escrita em cima das Things da 0.18.0, e o sw1 a pede como pede as outras |
| O major das Things | P3, P8, P10, P11, P12, P13, P14, P15, P16, P17 | a 0.18.0, pela spec do autor (`docs/SPEC-0.18.md`): o `Channel`, o `host`, o gancho único, o `Universe`, a `Species` e as Things comuns, sem guardar nenhum jeito antigo; o pf e o sw1 se refatoram para ela |

## Packs

| Id | Pack | Features | Release |
|---|---|---|---|
| P1 | Soltos depois da 0.17.0 | D1, D2 | 0.17.1 |
| P2 | O nível do motor | T2 | 0.17.1 |
| P3 | A rede | T3, T16, T17, T18, T19 | O major das Things |
| P4 | O pf liberado | T4, T5 | A reorganização |
| P5 | O sw1 liberado | T6, T7, T8, T9 | A reorganização |
| P6 | O workspace arrumado | T10, T11, T12 | A reorganização |
| P7 | O SW4RM | T13 | O SW4RM |
| P8 | A spec | D3 | O major das Things |
| P9 | Fora do workspace | T14, T15 | |
| P10 | O Channel | D5, D6, D7, D8 | O major das Things |
| P11 | O host | D9a, D9b, D9c, D9d, D16, D17 | O major das Things |
| P12 | O gancho único | D10a, D10b, D10c, D18 | O major das Things |
| P13 | O Universe | D11a, D11b | O major das Things |
| P14 | A Species | D12a, D12b, D12c | O major das Things |
| P15 | As Things comuns | D4, D13a, D13b, D15 | O major das Things |
| P16 | As camadas | D14a, D14b, D14c, D14d, D14e | O major das Things |
| P17 | A migração | T20a, T20b | O major das Things |

## Backlog

| Id | Item | Release |
|---|---|---|
| D1 | 2026-11-19 Outcome guarda o que os dados de cada lado somaram, `rolled` e `foe_rolled` (`afd3181`) | 0.17.1 |
| D2 | 2026-11-28 PathManager e AssetManager acham o arquivo de um jogo exportado pelo seu `.import` ou `.remap` (`d58f38e`) | 0.17.1 |
| T2 | [D] 2026-12-03 "isolar a D5star": o clone próprio em `Gaming/d5star`, o Flow e o `CLAUDE.md` do repo | 0.17.1 |
| T3 | [P] 2026-12-03 o projeto-hospedeiro, que virou a D5Star Demo ([D] 2026-12-03 "chama o hospedeiro de d5star demo", "bota aqui em gaming, k3n msm", "faz o pong ai, seila, um jogo minimo", "maquina contra maquina so pra abrir como se fosse um fundo de tela"): `tools/host.py` gera em `Gaming/k3n/D5StarDemo` um projeto com a lib numa junção em `addons/d5star`, e o jogo dela mora na lib, em `tests/game/` com `.gdignore`: o `rally`, de raquete e bola, que passa por todas as nativas, e o mod `rally_turbo` (S1, aceito: a mescla e o sorteio pela família). A smoke e a partida por semente rodam sem jogo. Medido antes: na raiz da lib o `HookValidator` não reconhece a lib, então a demo fica fora dela | O major das Things |
| T4 | [D] 2026-12-03 "liberar o pocket festival primeiro": o pf sobe `addons/d5star` para `v0.17.1` (hoje em `afd3181`). Quem: a sessão do pf, pelo `handoff/pf.md` | 0.17.2 |
| T5 | o pf troca a pasta `addons/w4v3s` pelo submódulo `Slaxis/w4v3s` em `v0.1.0`, e `game/modules/w4v3s` fica como cópia de `module/`, vigiada por um teste ([D] 2026-12-03, até o D4). Quem: a sessão do pf | 0.17.2 |
| T6 | o sw1 entra no Flow: `/flow init indie` (o `plan.json` vira `flow.json`, o `process.md` vira `flow.md`), `uses` com a D5Star, e o roadmap passa os itens do motor a pedidos. Quem: a sessão do sw1 | 0.17.2 |
| T7 | o sw1 sobe `addons/d5star` para `v0.17.1` (hoje em `d58f38e`, o mesmo código). Quem: a sessão do sw1 | 0.17.2 |
| T8 | a H3X4X e a C4RD5 no GitHub: o autor cria `Slaxis/h3x4x` e `Slaxis/c4rd5`, vazios; a cabeça envia `main`, `dev` e `v0.1.0` | 0.17.2 |
| T9 | o sw1 troca `engine/h3x4x` e `engine/c4rd5` pelos submódulos no mesmo caminho, provando com as mesmas sementes byte a byte. Quem: a sessão do sw1 | 0.17.2 |
| T10 | [P] 2026-12-03 `Gaming/` como repo git pequeno e privado, só com `CLAUDE.md` e `.claude/`, para as regras e os recados terem histórico | 0.17.2 |
| T11 | as letras dos ids (`D`, `H`, `K`, `A`, e `S` para o SW4RM) e a versão inicial 0.1.0 da H3X4X e da C4RD5: confirmar antes do T8, porque a tag enviada não muda | 0.17.2 |
| T12 | apagar `Gaming/FLOW-SETUP.md`, como ele mesmo pede, quando o sw1 estiver liberado | 0.17.2 |
| T13 | [D] 2026-12-03 o SW4RM, "o addon de IA", antes F00LZ: "as tecnicas de swarm intelligence so ficaram no brinquedo e nao foram pra lib. entao pronto, mais trabalho pra ca". `Gaming/libs/sw4rm` com o histórico do F00LZ (`engine/f00lz` do `main` do sw1), o Flow e o roadmap do J399 do sw1. Hoje o enxame vive no brinquedo (`k3n/ScrapWarriorsOne/tools/sw4rm/`) e no conteúdo do sw1 (`mechanic/*_brain`, `thing/ai/`, `mechanic/swarm/`) | |
| T16 | o corredor de testes (o `run.gd` e o `test_helper.gd` que hoje moram no sw1) e as suítes do que não muda na 0.18.0: os módulos, os defs e a mescla de um mod, sobre o `rally` da demo (T3). [D] 2026-12-03: dos defs, só o que a 0.18.0 mantém; a smoke e a partida do T3 viram a suíte `test_rally`; sem dividir, "aqui no indie oq importa é a feature e nao o tamanho" | O major das Things |
| T17 | o teste das camadas: nenhuma camada chama a de cima, pela lista do autor (0.0 a 0.3), com as chamadas de hoje listadas em `tests/layers.json` para o D14 tirar. [D] 2026-12-03 "o rally eh o nosso mock game": o sorteio e o Flow ficam com o rally, que passa a usar cada coisa nova da 0.18 (regra no `flow.md`); o T17 fica só com as camadas | O major das Things |
| T18 | a medida: o tempo de N eventos na 0.17.1, numa partida do `rally` sem tela, para comparar depois do `Channel`. O mini-jogo com o resultado por semente guardado veio no T3 ([D] 2026-12-03) | O major das Things |
| T19 | o resultado de hoje dos jogos, guardado antes da quebra ([D] 2026-12-03 "depois a gente reacopla direitinho nas pontas"): o sw1 grava as partidas de algumas sementes na 0.17.1 e o pf os MIDI dos estilos, para conferir depois da migração. Quem: as sessões do sw1 e do pf | O major das Things |
| D5 | [D] 2026-12-03 "Channel": a classe `Channel` no lugar da `Bus`, com o catálogo por nome na própria classe (`Channel.of(nome)`, que cria o canal quando alguém o pede), ouvir por id e pelos herdeiros, com prioridade, segurar, fechar, e a telemetria, "garantir que todos os eventos passando no barramento são visiveis, tipo uma telemetria global de eventos de things": um ponto que vê todo evento de todo canal [D] 2026-12-03 "ja resolve o channel full": D5 a D7 num lote só, --dont-ask; a telemetria recebe `(evento, nome do canal)` antes das orelhas, e vê também o envio num canal que ninguém abriu | O major das Things |
| D6 | [D] 2026-12-03 o nome próprio de cada Thing viva, "god cria e nomeia concatenando": `scrapper#12`, dado pelo `God` ao montar, que não muda enquanto ela vive; o canal dela fecha quando ela morre [P] o campo é `proper_name` (o `name` de um módulo e o texto `name` do JSON já existem); uma coisa que não veio do `God` ganha `bola@<número do objeto>` na primeira leitura | O major das Things |
| D7 | [D] 2026-12-03 "Tem Air, tem Radio. só fica um certo?": as Things falam pelo `Channel`, o `mind` e o `channel` deixam de ser objetos da Thing, e a `Bus` e o `Air` saem; os autoloads caem para seis; a medida do T18 de novo, sem ficar mais lenta [P] o espaço de um grupo é `<nome próprio>/space`, separado do canal próprio, para que um pensamento da mesa não chegue a quem vigia a mesa; o 1º passo do fato (`hears`) continua um laço direto sobre as mecânicas do alvo até o D10, que junta os ganchos | O major das Things |
| D8 | o tocador de som que hoje se chama `Radio` sai da lib (nenhum jogo o chama) e os autoloads caem para cinco; a w4v3s o recebe como item do roadmap dela [D] 2026-12-03 --dont-ask: o tocador vira o A19 da w4v3s, com o código citado pelo commit; a Def `audio` fica, porque é conteúdo do jogo | O major das Things |
| D9a | sw1:R2 · [D] 2026-12-03 desdobrado do D9 ("go no dont ask"): o host, uma relação só: `coisa.host` (fraca) e `coisa.inside`, o que está dentro; uma mecânica é uma coisa dentro da outra; saem `big_thing` e `above`; um efeito no host alcança quem está dentro, em qualquer profundidade; a `Table` põe as coisas dentro dela | O major das Things |
| D9b | sw1:R4 · [D] 2026-12-03 desdobrado do D9: o id escreve a cadeia inteira, `thing.raquete.esquerda`, o único formato; saem os campos `def` e `ancestor`; o nome, o último pedaço, continua único ("nada sera feito em sw1 e pf agora": a lib lê só o formato novo) | O major das Things |
| D9c | sw1:R2 · [D] 2026-12-03 desdobrado do D9: tudo dentro de tudo no JSON, uma lista só, `"inside": [...]`, no lugar de `mechanics` e `parts`; o `kind` sai | O major das Things |
| D9d | sw1:R3 · [D] 2026-12-03 desdobrado do D9: a tag é uma coisa sem gancho e sem dado dentro de outra, `"inside": ["tag.metal"]`, com a nativa `tag`; `coisa.is(&"metal")` pergunta, e um efeito mira quem tem a tag; sem o atalho `"tags"` | O major das Things |
| D16 | [P] 2026-12-03 (S1 do D9a/D9d, aceito) o tempo subiu com o host e as tags, de 0,96–1,12 para 1,13–1,18 do bench guardado: guardar a lista de efeitos que alcançam cada coisa, para não perguntar `reaches`/`is_a` de novo a cada época, se o perfil mostrar que é ali | O major das Things |
| D17 | [P] 2026-12-03 (S2 do D9c, aceito) o `InsideValidator` aceita qualquer coisa no `inside`: avisar do que não faz sentido dentro, como uma `table` ou um `event` | O major das Things |
| D10a | sw1:R5 · [D] 2026-12-03 desdobrado do D10 ("um _on_received(Event :e) em todas as things [...] e quem deveria obrigatoriamente sobreescrever? Mechanic"): o gancho único, `_on_received(e)`, declarado em toda Thing e ligado só nas mecânicas neste major; saem `_on_thought` e `_on_event`; `e.channel` diz por onde veio. [D] 2026-12-04 "como q existem mecanicas so de dados? [...] um effect so de dado serviria p que?": obrigatório para a mecânica que escuta alguma coisa; um efeito age pela nativa e não escuta | O major das Things |
| D10b | sw1:R5 · [D] 2026-12-04 "sugere como a thing cadastra os eventos da maneira mais facil e clara pros modders": uma lista só, `"listens": [ids]`, no lugar de `hears` e `watches`; a mecânica recebe cada evento uma vez, onde ele passa primeiro: pelo canal do host o que é endereçado a ele (antes, podendo mudar ou segurar), senão pelo espaço; `"on": [canais]` escuta também em canais públicos com nome. O 1º passo do fato vira um envio no canal do alvo | O major das Things |
| D10c | sw1:R5 · [D] 2026-12-04 "propoe": os dois envios, `send_to(coisa, id, marcas)`, direto no canal de alguém (o Cmd), e `send(id, marcas, about)`, público (o canal de `about`, a definição, o espaço); saem `think` e `manifest` | O major das Things |
| D18 | [D] 2026-12-04 (S1 do D10b) "as things do host só escutam msgs do host. isso é o mind refeito": a mecânica escuta só o canal do host; o host ouve o espaço e os canais de `on` pelo que as mecânicas dele escutam, e repassa cada evento uma vez no próprio canal (o que é sobre ele já chegou lá, no 1º passo); o canal chama um ouvinte uma vez por evento, mesmo com duas orelhas da família (`saque` e `saque.reto`), e a guarda por id de instância sai. `e.channel` continua dizendo a origem, e a telemetria não conta o repasse. [D] 2026-12-04 "toda thing tem q implementar um metodo que retorna um peso pra um determinado evento. ele retorna 0 por default [...] isso permite que o host decida quem recebe primeiro": `weight(e)` em toda Thing, maior ouve primeiro, empate pela chegada; o padrão lê `"weights": { "event.x": n }` do JSON (o herdeiro pesa igual), e o de um host é o maior do que está dentro dele; o espaço pergunta aos hosts, o host às partes; o `priority` sai. [D] 2026-12-04 "esquece o cache por enquanto. vamo deixar o custo msm": a ordem é decidida a cada evento, sem cache; o peso não depende de sorteio, para a mesma semente dar a mesma partida. [P] 2026-12-04 Medido: as 6 partidas iguais; o bench sobe de ~1,0 para ~1,4 da mediana guardada, pelo repasse (cerca de 200 mil por partida, para 74 mil eventos), não pelo peso (cerca de 0,05) | O major das Things |
| D11a | sw1:R6 · [D] 2026-12-04 desdobrado do D11 ("ok com tudo"), do pedido "o Universe é o agregado e o World é uma cena daquele Universe": a Thing `Universe` hospeda, o espaço dela é o canal público de quem está dentro, tem o sorteio semeado e não fica dentro de nada; a `Table` herda dela, com as fases, o turno e o dado; `Mechanic.universe()` acha o primeiro universo pelos hosts | O major das Things |
| D11b | sw1:R6 · [D] 2026-12-04 desdobrado do D11: o `World` (a cena) vira `Node`, para o mapa 3D ("E se eu quiser um mapa 3d?"), e o `Game` também ("Pq game.gd é Node2D?"); o módulo nomeia o universo dele no `game.json`, e o `Game` o monta, semeado, em `The.universe`; o universo envia o fato `started` sobre si mesmo, e uma mecânica dentro dele que o escuta é o boot do módulo ("hook no game.gd pra script opcional de boot que o modulo pode definir (e ai os mods podem ter boots diferentes)"). Do R6 fica de fora o arquivo em `user://` que escolhe o mod do boot | O major das Things |
| D12a | sw1:R1 · [D] 2026-12-04 "Specie -> Species", desdobrado do D12 ("ok com tudo"), do pedido "Specie é o nosso Variant, é um campo que iterage com outras instancias da 'especie' dele [...] e pode escrever comportamentos especiais na combinação": todo campo é de uma `Species`; a Thing declara as dos seus campos em `"species"`, e as herdeiras herdam; a espécie é uma Thing do conteúdo (`type`, `min`, `max`, e um script que sobrescreve `combine`), um objeto por espécie, `data` continua guardando os valores; ela combina o herdeiro sobre o ancestral e o efeito sobre o cru, e assenta o resultado; o `ThingVariant` sai e a `Species` herda o merge dele | O major das Things |
| D12b | sw1:R1 · [D] 2026-12-04 desdobrado do D12: as marcas de um evento declaradas ("evento é basicamente uma thing de campos"), em `"species"` como os campos de qualquer Thing; no boot, um `{marca}` do texto ou um `effect.on` não declarado avisa; no primeiro envio, uma marca não declarada ou fora da espécie avisa, uma vez | O major das Things |
| D12c | sw1:R1 · [D] 2026-12-04 desdobrado do D12: a referência a uma Thing que não existe para o boot; um campo da espécie `ref` nomeia uma Thing que chega ao `of` dela, e o `Refs` de hoje (o def `ref`) também passa a parar o boot: "um id que não aponta para nada para o boot" | O major das Things |
| D13a | [D] 2026-12-04 desdobrado do D13: o módulo da própria lib, `d5star`, que todo módulo carrega sem pedir; o `Dice` e a `Table`, que passa a se chamar `Match` ("eu quero mudar o nome table, acho q faz sentido pro sw1 mas nao eh um bom nome generico"), saem dos nativos e são Things dele; o `versus` e o `against` vão da `Mechanic` para a `Match`. O `Effect` fica nativo: a Thing o lê em todo `attr()` | O major das Things |
| D13b | [D] 2026-12-04 desdobrado do D13: "Stat (um Variable) Box (Um variable com min, max, atual e função pra encher e esvaziar)": o `stat`, uma espécie de JSON (um inteiro de 0 para cima), e o `box`, uma espécie com script, `{ now, min, max }`, que um número escrito por cima enche e um mapa aumenta; `Box.fill` e `Box.empty` | O major das Things |
| D14a | [D] 2026-12-04 desdobrado do D14 (`--dont-ask`): a Thing não chama o `God`: a linhagem e a definição de um evento passam ao `ThingCatalog`, que lê o script e as camadas pelo `Drive`, e o `God` entrega o catálogo à Thing no boot (`Thing.catalog`), como já entrega o `Species.maker` | O major das Things |
| D14b | [D] 2026-12-04 desdobrado do D14: a língua embaixo: o texto de um valor na língua de agora é do `Lang` (0.0), que a Thing, o `ThingType`, o `Record` e o módulo leem; o `I18n` (0.3) escolhe a língua, avisa e a guarda no save; o `SaveHub` deixa de chamar o `I18n` | O major das Things |
| D14c | [D] 2026-12-04 desdobrado do D14: a validação das Things é do `God`: os validadores saem do `Drive` para `globals/god/validator/`, o `ThingHub` os roda na troca de módulo, e `God.boot_errors()` junta o que para o boot | O major das Things |
| D14d | [D] 2026-12-04 desdobrado do D14: o formato do conteúdo é do `Drive`: o id em cadeia e a mescla das camadas, com os operadores, são do `Content` (0.0), que o `DefManager` usa para ler as Things; a `Species` combina por cima dela | O major das Things |
| D14e | [D] 2026-12-04 desdobrado do D14: o save: o disco só pelo `Drive` (o `SaveHub` lê e escreve os arquivos do jogador por ele) e o `The.snapshot()` sem o resto de Node; o teste das camadas confere que só o `Drive` toca o disco | O major das Things |
| T20a | [D] 2026-12-04 desdobrado do T20 ("1 sim 2 sim 3 sim 4 sim 5 sim"): o guia da 0.18, um arquivo só, `docs/GUIA-0.18.md`: o que saiu e o que entra no lugar, e uma seção por jogo e por lib com quanto cada um usa hoje; um teste confere que nada que o guia diz que saiu ficou na lib; os recados nos `handoff` do pf e do sw1; a tag de ensaio `v0.18.0-rc.1` em `dev`, que os dois fixam para se refatorar em paralelo, e a `v0.18.0` depois do teste do autor no pf | O major das Things |
| T20b | [D] 2026-12-04 desdobrado do T20: a c4rd5 e a w4v3s numa versão em cima da 0.18 (os pedidos R1 e R2), cada uma com a tag de ensaio `-rc.1`; a h3x4x fica como está (só usa `God.media.script`); a prova é a dos jogos: a w4v3s pelo MIDI do T19 do pf, a c4rd5 na migração do sw1 | O major das Things |
| D3 | [D] 2026-12-03 "um release major no framework base da lib, as things. mas eu te instruo pra frente": o escopo vem do autor, e se desdobra com `/roadmap unfold`. A spec chegou em 2026-12-03 e está, com a análise e as decisões em aberto, em `docs/SPEC-0.18.md` | O major das Things |
| D4 | w4v3s:R1 · [P] 2026-12-03 achar o módulo que uma lib traz: hoje o `ModuleManager` só olha `res://game/modules` e `user://modules`, então o `module/` daqui tem que ser copiado para dentro do jogo. Adotado para o major das Things, porque mexe no `ModuleManager` ([D] 2026-12-03); é também o que deixa a própria lib trazer as Things comuns (D13) [D] 2026-12-03 --dont-ask: as libs são achadas sozinhas em `addons/*/module`; o módulo do jogo de mesmo id vence, sem aviso; o rally pede o `placar` de uma lib de teste | O major das Things |
| D15 | [P] 2026-12-03 (S2 do T3, aceito) a cena de um módulo pedido vale para quem o pede: hoje o `PathManager.scene_path` só olha o módulo ativo e o `scene/` do jogo, então um mod que pede o jogo (`requires`) e só muda números perde as telas dele. Junto com o D4, que também ensina o `ModuleManager` a achar o que outro módulo traz [D] 2026-12-03 --dont-ask: junto com o D4; a quadra volta para dentro do `rally` | O major das Things |
| T14 | o FlagFootballManager (parado, na D5Star 0.4.x) e a SugarLoaf entram no workspace; conferir se `sugar-loaf/engine/` é uma cópia antiga da D5Star | |
| T15 | os jogos da LXZ entram no workspace quando o autor disser quais | |

## Pedidos

| Id | Para | Pedido | Espera | Estado |
|---|---|---|---|---|
| R1 | c4rd5 | [D] 2026-12-04 "a h3x4x, a c4rd5 e a w4v3s numa versão em cima da 0.18.0" (T20): a carta na 0.18, `host` no lugar de `big_thing` e `send` no lugar de `manifest` | T20b | |
| R2 | w4v3s | [D] 2026-12-04 "a h3x4x, a c4rd5 e a w4v3s numa versão em cima da 0.18.0" (T20): a composição na 0.18, o universo no lugar da `table`, as mecânicas no gancho único, o `Content` no lugar do `ThingVariant`; o mesmo MIDI, byte a byte | T20b | |
