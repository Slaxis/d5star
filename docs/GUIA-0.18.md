# Guia da 0.18: da D5Star 0.17 para a 0.18

*Para a sessão de cada jogo e de cada lib que usa a D5Star. Escrito em 2026-12-04 pela cabeça do workspace (T20a);
a árvore e a rota do evento (D27) entraram em 2026-12-05, na `rc.4`.*

A 0.18.0 não guarda nenhum jeito antigo, nem como apelido: [D] 2026-12-03 "NAO SE PREOCUPA COM COMPATIBILIDADE,
QUEBRA TUDO DEIXANDO TUDO MELHOR e depois a gente reacopla direitinho nas pontas". Também não há conversor: [D]
"os jogos vao ter q reescrever tudo depois, esquece isso". Cada projeto se reescreve por este guia. O porquê de cada
mudança está em `docs/SPEC-0.18.md`, e o como, no `README.md`.

**O exemplo inteiro é o rally**, o jogo de teste da lib. `git diff 70c6777 dev -- tests/game` mostra a mesma partida
escrita na 0.17 e na 0.18: o conteúdo em `modules/rally/content/things/quadra/` e as mecânicas ao lado dele.

## Como migrar

1. Guarde o resultado de hoje na `v0.17.1`. É o T19 da D5Star, e está no seu `handoff`.
2. Fixe o submódulo na tag de ensaio mais nova:
   `git -C addons/d5star fetch --tags && git -C addons/d5star checkout v0.18.0-rc.4`.
   Se usa a c4rd5 ou a w4v3s, fixe também a `v0.2.0-rc.1` de cada uma. Elas já estão na 0.18.
3. No `project.godot`, apague as linhas `Air` e `Radio` da seção `[autoload]`. Os arquivos delas não existem mais,
   e o plugin só registra os cinco que ficaram: `Log`, `Drive`, `God`, `The` e `I18n`.
4. Conte o que falta: `python addons/d5star/tools/old_names.py .` lista cada nome da seção 1 que o projeto ainda
   escreve, com quantas vezes e em quantos arquivos. Com `--files`, diz onde.
5. Comece pelo conteúdo. O boot da 0.18 recusa cada chave velha e cada id sem a cadeia inteira, com o arquivo e a
   Thing, e diz o que escrever: `'thing.bola' writes no type: … write 'Thing.bola'`, ou `'Raquete.esquerda' writes
   the type 'Raquete', which is the Thing 'Thing.raquete': write 'Thing.raquete.esquerda'`. Rode o jogo e siga os
   erros do boot até ele abrir.
6. Depois o código: a tabela da seção 1 e as seções 2 a 4.
7. Confira contra o T19. No pf: os mesmos MIDI, byte a byte. No sw1, a D27 muda a ordem em que as Things ouvem, e
   a prova é outra (seção 5).
8. Um defeito da lib vira um pedido `R<n>` a `d5star` no seu roadmap. A cabeça conserta e solta a `rc` seguinte.

## 1. O que não existe mais

Cada nome desta tabela saiu da lib. A suíte da lib confere a primeira coluna (`tests/test_guide.gd`): falha se a
lib ainda escrever um desses nomes, e falha se o boot recusar uma chave que não esteja aqui. O `tools/old_names.py`
lê esta mesma tabela. Entre aspas está uma chave do JSON; sem aspas, um nome do código.

| Nome | O que era | No lugar |
|---|---|---|
| `Bus` | o canal de eventos, um objeto que a Thing guardava | `Channel`, achado pelo nome: `Channel.of(&"nome")` |
| `Air` | o autoload do canal público do mundo | o canal `Channel.AIR`: `Channel.of(Channel.AIR)` |
| `Radio` | o autoload do tocador de som; nenhum jogo o chamava | sai da lib; vai para a w4v3s, no A19 dela |
| `Table` | a mesa de turnos, uma classe nativa | `Match`, uma Thing do módulo `d5star`, herdeira do `Universe` |
| `ThingVariant` | a mescla das camadas e os operadores | `Content.merge(a, b)`; o campo é a `Species` |
| `ValidatorManager` | quem rodava os validadores | o `ThingHub`: `God.things.validate()` e `God.boot_errors()` |
| `PartsValidator`, `InsideValidator` | o aviso das partes; o do `inside` (até a `rc.5`) | `HasValidator` |
| `big_thing` | a Thing de uma mecânica | `host` |
| `.above` | a Thing em que uma parte estava | `host` |
| `.mind` | o canal próprio da Thing, um objeto | sai: uma Thing não tem canal, ouve o que desce a árvore (D27) |
| `has_mind` | se o canal próprio estava aberto | sai |
| `think` | pensar: um evento no próprio canal | `send(id, marcas)` de um evento com `"route": ["Mechanic.route.source"]` |
| `manifest` | o fato público | `send(id, marcas, about)` |
| `_on_event`, `_on_thought` | os dois ganchos da mecânica | `_on_received(e)`, um só |
| `add_mechanic`, `remove_mechanic` | plugar e tirar uma mecânica | `add(coisa)` e `remove(coisa)`: qualquer Thing entra em qualquer Thing |
| `"def"`, `"ancestor"` | de quem uma Thing herda | o id com a cadeia inteira: `"Thing.raquete.esquerda"` |
| `"mechanics"`, `"parts"` | o que vai dentro de uma Thing | `"has": [...]`, uma lista só |
| `is_a` | perguntar o que a Thing é (até a `rc.5`) | `is_(&"x")` (D31, sw1:R15): a cadeia do id, as Tags do `is` e um Effect enquanto dura; quem carrega uma Tag não é `tag` |
| `"inside"`, `.inside` | o que uma Thing tem: a chave e a lista (até a `rc.5`) | `"has"` (D30, sw1:R16); no código, `coisa.has_()`, uma cópia: a lista é privada, e só `add` e `remove` a mudam. O boot para num `inside` e diz "write 'has'" |
| `"kind"` | `part`, ou o tipo de uma Thing | sai: a Thing é o que a cadeia dela diz. A chave fica reservada, e um campo do jogo com esse nome muda de nome |
| `"hears"`, `"watches"` | o que a mecânica ouvia: o pensado para ela e o que acontecia no espaço | `"listens": [...]`, uma lista só |
| `send_to` | o envio direto, ao canal de outra Thing (até a `rc.3`) | `send(id, marcas, about)` de um evento com `"route": ["Mechanic.route.other"]` (D27) |
| `own_channel`, `has_own_channel` | o canal com o nome da Thing (até a `rc.3`) | sai: uma Thing ouve o que desce a árvore |
| `.space` | o canal público do grupo da Thing (até a `rc.3`) | sai: o fato desce da raiz; uma tela ouve `Channel.of(universo.proper_name)` |
| `Channel.AIR`, `Channel.SPACE`, `relay` | o canal do mundo, o sufixo do espaço, o repasse (até a `rc.3`) | saem: o canal é de quem está fora das Things |
| `weight(e)` | o peso de uma Thing para um evento, o maior ouvindo antes (até a `rc.3`) | `order(e)`, o lugar, de 0, a próxima, a 100 (D27) |
| `"weights"` | o peso por evento, `{ "Event.x": 10 }` (até a `rc.3`) | o lugar no `listens`, `"listens": { "Event.x": 0 }`, ao contrário: 0 ouve antes. O boot para num `weights` que nomeia eventos ou `*` |
| `"on"` | os canais públicos com nome que a mecânica ouvia (até a `rc.3`) | sai: o boot para numa lista `on` de mecânica. Um `on` de outra Thing é do jogo, como o `"on": "every"` das camadas da w4v3s, e o contador o conta mesmo assim |

Uma chave não saiu, mas mudou de sentido: **`"species"`** agora declara a espécie dos campos da Thing (`"species":
{ "x": "int" }`, veja "Os campos e as marcas"), e a chave fica reservada. Um campo do jogo com esse nome, como o mapa
de pesos `"species": { "elf": 6 }` da 0.17, muda de nome: um valor que não é o nome de uma espécie para o boot, com a
Thing e o campo (D20, pf:R18).

## 2. O conteúdo

### O id escreve a cadeia inteira

O id vai do tipo até o nome, e `def` e `ancestor` saem. A primeira palavra é o tipo, e se escreve em CamelCase;
as outras, em minúsculas (D19). Os tipos são as nativas da lib (`Thing`, `Mechanic`, `Event`, `Effect`,
`Universe`, `Tag`, `Species`, `View`), as que o jogo declara em `"natives"` no `d5star.json` (no sw1, `Card`) e os
Defs do jogo, escritos ou inferidos (`Flow.rally_flow`, `Interval.perfect_fourth`). A lib guarda o tipo em snake
case, como sempre: `MapTemplate.ilha` é do Def `map_template`, e `get_def("map_template")` o acha. O nome, o último
pedaço, continua único entre as Things: `God.things.create("esquerda")` acha a Thing pelo nome.

**Um tipo não é uma Thing**, então os dois nunca disputam um nome:
- uma declaração `Ref` tem o nome do tipo de que fala, como antes: `{ "id": "Ref.interval", "fields": {...} }`,
  e de uma nativa também: `Ref.thing`, `Ref.card`. A declaração fica fora dos nomes das Things (D22): `Ref.hexel`
  vive ao lado de `Hexel.hexel`, e `God.things.create("hexel")` acha a Thing;
- uma Thing pode ter o nome do próprio tipo: `Musician.musician`.

Um id com o tipo em minúsculas é um erro de boot, e o contador o mostra numa linha própria. Um texto que escreve um
id inteiro segue a mesma regra (`"phases": ["Event.tick"]`, `send("Event.posicao")`); o nome sozinho não tem tipo e
não muda (`send("posicao")`). O `attribute()` lê um campo que é um id assim, com o tipo como está escrito e o resto
em minúsculas (D21): o `"acts": "Event.phase.act"` lido por ele é igual ao mesmo id lido cru. Qualquer outro texto
continua em minúsculas.

A quadra do rally na 0.17:

```json
{ "id": "table.quadra", "phases": ["event.tick"], "dice": "dice.rally", "mechanics": ["mechanic.placar"] },
{ "id": "dice.rally", "count": 2 },
{ "id": "thing.raquete", "abstract": true, "mechanics": ["mechanic.maquina"] },
{ "id": "raquete.esquerda", "side": "esquerda", "x": 2 },
{ "id": "mechanic.voo", "hears": ["event.inicio", "event.rebatida", "event.ponto"], "watches": ["event.tick"] },
{ "id": "saque.reto", "vy": 0, "weight": 2 }
```

E na 0.18:

```json
{ "id": "Universe.match.quadra", "phases": ["Event.tick"], "dice": "Thing.dice.rally",
  "species": { "dice": "dado" }, "has": ["Mechanic.placar", "Mechanic.abertura"] },
{ "id": "Thing.dice.rally", "count": 2 },
{ "id": "Species.dado", "type": "ref", "of": "dice" },
{ "id": "Thing.raquete", "abstract": true, "has": ["Mechanic.maquina"] },
{ "id": "Thing.raquete.esquerda", "side": "esquerda", "x": 2 },
{ "id": "Mechanic.voo", "listens": ["Event.inicio", "Event.rebatida", "Event.ponto", "Event.tick"] },
{ "id": "Event.saque.reto", "vy": 0, "weight": 2 }
```

### O que ela tem: `has`

Uma lista só substitui `mechanics` e `parts`, e o `kind` sai. Até a `rc.5` ela se chamava `inside`; agora é `has`
(D30, sw1:R16: "acho ate que \"has\" é melhor que inside pra clareza"), e um `inside` para o boot e diz "write 'has'".
Qualquer Thing entra em qualquer Thing:
- uma mecânica dentro de uma Thing se pluga nela;
- uma tag não vai no `has`, vai no `is` (D31, abaixo);
- qualquer outra Thing é uma parte.

O `HasValidator` avisa do que não faz sentido no `has`, como um `universe` ou um `event`.

### O que ela é: `is`, as Tags e o Effect (D31, sw1:R15)

Uma Thing se lê pelo id (o que ela é por natureza), pelo `is` (o que ela é por papel: uma lista de Tags, herdada pela
cadeia como o `has`) e pelo `has` (o que ela tem). Na `rc.5` uma Tag ia no `inside`; agora vai no `is`, e uma Tag no
`has` para o boot e diz "write it in 'is'":

```json
{ "id": "Tag.wild", "has": ["Mechanic.roam"], "mods": { "fear": "+1" }, "reaches": ["animal"] },
{ "id": "Thing.animal.jaguar", "is": ["Tag.wild"], "has": { "Thing.health_box": {} } }
```

- **A Tag traz o que faz.** O `has` dela (mecânicas, cartas, qualquer Thing) se pluga na Thing que a carrega, o
  `host` das partes, na ordem escrita, como se a Thing o listasse; os `mods` e os `blocks` dela valem na união da Thing
  (`coisa.effect()`, que agora devolve uma `Tag`). Tirar a Tag tira o que ela trouxe. `coisa.has_()` conta o que as
  Tags trouxeram.
- **Perguntar.** `coisa.is_(&"wild")` substitui `coisa.is_a(&"wild")`, sem apelido; o `Event` também: `e.is_("Event.x")`.
- **Listar.** `coisa.is_()`, sem nome, devolve o que ela carrega no `is`: uma cópia das Tags e dos Effects, na ordem
  em que vieram, vazia e nunca nula (D32). É o jeito público de um inspetor ou de um decreto ler os efeitos de uma
  Thing, no lugar do `_is` privado. A lista é `Array[Tag]`: um helper que pede `Array[Thing]` não a aceita.
  `has_(&"x")` filtra pelo `is_`.
- **Quem pode carregar.** `reaches` vale para a Tag e para o Effect: um `add` numa Thing que ela não alcança é recusado
  (devolve `false`), e um `is` no JSON numa Thing que ela não alcança para o boot ("does not reach it").
- **Pôr e tirar.** `add(tag)` põe no `is`, `add(outra)` no `has`, e `remove` igual. Não há método novo.
- **O Effect é uma Tag com tempo.** Ele herda de `Tag` (antes, de `Mechanic`), e só ele tem `turns` e `stack`. O `lends`
  dele vira `has`: um `lends` num Effect para o boot e diz "write 'has'" (o `lends` de uma mecânica do jogo, como a
  `vacancy` do sw1, é do jogo e fica). A `Match` conta os turnos dele como antes.
- **A aura é opcional.** Até a `rc.5`, um efeito no host valia para tudo dentro dele. Agora só com `"around": true` no
  Effect (o padrão é `false`): sem ele, vale só para quem o carrega. Uma Tag não tem aura, e uma Tag que escreve
  `turns`, `stack` ou `around` para o boot. Um efeito que um jogo põe na tribo para valer nos membros ganha `"around":
  true`.
- O `HasValidator` confere o `is` também; não há `class_name` novo.

### Escutar e mandar adiante: `listens`, `priority` e `route` (D27, sw1:R9)

A regra: uma Thing só ouve o que um evento endereça a ela ([D] "eu deveria só ouvir meu host"), e o evento acha o
caminho dele ([D] "E que resolve pra onde ele vai"). Não há mais canal da Thing nem espaço do grupo.

- **`"listens": [ids]`** substitui `hears` e `watches`. Um nome pega os herdeiros: `Event.saque` ouve
  `Event.saque.reto`. `"*"` pega todo evento.
- **Por onde o fato passa.** Sem `route`, o evento vai à definição dele (o efeito pousa) e depois desce da raiz, o
  universo de quem enviou: de cada Thing às de dentro dela que escutam, uma Thing e o que está dentro dela antes da
  próxima. Chega a cada Thing uma vez e não entra onde nada escuta.
- **A ordem entre irmãs** é a `priority`, depois o lugar para o evento, depois a ordem em que foram declaradas. Os
  dois vão de 0 (a próxima) a 100 (a mais longe), ao contrário do peso de antes ([D] "order é bom, 0 é o proximo,
  100 é la longe").
  - **`"priority"`** é dada pelo host, onde ele declara a Thing: `"has": { "Mechanic.fase.pre": { "priority": 0 },
    "Mechanic.fase.acao": { "priority": 10 } }`. É como o host põe as fases em sequência.
  - **O lugar** se escreve no `listens`, um mapa no lugar da lista: `"listens": { "Event.x": 5, "*": 50 }`. Vale o
    nome mais perto da linhagem do evento, senão o `*`; a lista continua valendo, com tudo no lugar 0. Uma Thing fica
    no lugar mais próximo do que escuta o evento nela, ela mesma ou uma de dentro. Não há chave `order`: ela já é
    campo do `module.json` e das formas da w4v3s, e seria de mods também ([D] 2026-12-05 "tomar o nome order pra nós é
    fogo"). Para ordenar pelo estado, sobrescreva `order(e)`, nunca com sorteio.
  - Um herdeiro que muda um lugar escreve o mapa: um mapa sobre a lista do pai a troca inteira.
  - Um `"weights"` de eventos da `rc.3` vira o lugar no `listens`, invertido: o peso mais alto vira o número mais
    baixo. O boot para no `weights` velho, com a Thing.
  - O `"priority"` de um efeito continua, para a ordem dos efeitos.
- **`"route"`**, numa definição de evento, diz onde ele começa: uma lista de mecânicas de `Mechanic.route`. A lib traz
  `Mechanic.route` (a definição, depois a raiz), `Mechanic.route.other` (o alvo e o que está dentro dele, o envio
  direto de antes) e `Mechanic.route.source` (quem enviou, o pensamento). Um herdeiro troca o `route` inteiro. Um
  jeito novo de começar é uma herdeira de `Mechanic.route` que escreve `_on_sent(e)`.
- **Quem ouve** pode mudar `e.data`, mandar adiante (`e.now(thing)`, a próxima; `e.later(thing)`, a última) ou
  parar (`e.hold()`, que esvazia a rota).
- **`"on"`** sai. Uma tela ouve um universo em `Channel.of(universo.proper_name)`, onde cada fato que desceu dele é
  contado quando a rota acaba, com as marcas como ficaram; o segurado não.

### Os campos e as marcas: `species`

- **Os campos.** Uma Thing declara a espécie de cada campo, `"species": { "x": "int", "skill": "stat" }`, e as
  herdeiras herdam a declaração. Os tipos são `any`, `int`, `float`, `text`, `bool`, `list`, `map`, `thing` e `ref`.
  Uma espécie própria é uma Thing: `{ "id": "Species.rapidez", "type": "int", "min": 0, "max": 6 }`.
- **As marcas de um evento.** Um evento declara as marcas que leva: `{ "id": "Event.ponto", "species": { "lado": "text" } }`.
  - Uma marca não declarada, ou fora da espécie, avisa no primeiro envio, uma vez.
  - Um `{marca}` do texto, ou do `Effect.on`, que não foi declarado avisa no boot.
- **As espécies que a lib traz:**
  - `stat`: um inteiro de 0 para cima. `Species.stat.<nome>` pode dar um `max`.
  - `box`: `{ "now": 0, "min": 0, "max": 99 }`. Um número escrito por cima enche a caixa, e um mapa por cima a
    aumenta. O código usa `Box.fill` e `Box.empty`.
  - `ref`: o campo nomeia uma Thing cuja cadeia chega ao `of`, como `{ "id": "Species.dado", "type": "ref", "of": "dice" }`.
    Um nome que não existe para o boot.

### O universo do módulo

O `game.json` nomeia o universo do módulo: `"universe": "quadra"`.
1. O `Game` monta esse universo, semeado, em `The.universe`.
2. Ao abrir, o universo envia `started` sobre si mesmo.
3. Uma mecânica dentro dele que escuta `started` é o boot do módulo. No rally é a `Mechanic.abertura`, que põe a bola
   e as raquetes na quadra. Um mod que troca a abertura abre a partida de outro jeito.

## 3. O código

### O gancho único e o envio

Na 0.17:

```gdscript
func _on_event(e: Event) -> void:
	var ball: Thing = big_thing
	var court: Table = table()
	manifest("Event.posicao", { "x": x, "y": y })
```

Na 0.18:

```gdscript
func _on_received(e: Event) -> void:
	var ball: Thing = host
	var court: Match = universe() as Match
	send("Event.posicao", { "x": x, "y": y })
```

- **O gancho.** Uma mecânica que escuta alguma coisa escreve `_on_received`, ou o boot avisa. Um molde (`abstract`)
  pode escrever o `listens` dos herdeiros sem escrever o gancho: o aviso fala de cada herdeiro, nunca do molde (D23).
- **`send(id, marcas, about)`** é o envio, um só (D27). Por onde o evento vai, o `route` da definição dele diz (seção
  2). Um comando a outra Thing é um evento com `"route": ["Mechanic.route.other"]`, mandado com ela em `about`; um
  pensamento, com `"route": ["Mechanic.route.source"]`; o golpe que o alvo pode mudar antes de todos ouvirem,
  `["Mechanic.route.other", "Mechanic.route"]`.
- A mecânica age direto só no próprio host. Para mexer em outra Thing, ela envia. Ler outra Thing é livre.

### O host

- `host` substitui `big_thing` (a Thing de uma mecânica) e `above` (a Thing de uma parte). `has` é o que ela
  tem.
- **Os *thing methods*** (D30, sw1:R16). Um *thing method* termina em `_` e só pergunta o que a Thing é ou tem, pelas
  chaves `is` e `has`: responde e não muda nada. `coisa.has_()` é o que ela tem, no primeiro nível; `coisa.has_(&"x")`,
  só o que é `x`. É uma cópia, nunca nula (vazia quando não há), e cada Thing responde só por si: para descer, pergunte
  ao `has_` de cada uma. A lista é privada (`_has`): só `add` e `remove` a mudam. A família é fechada e cresce só com o
  sim do autor.
- `coisa.add(outra)` e `coisa.remove(outra)` substituem `add_mechanic` e `remove_mechanic`.
- Um efeito `around` no host alcança quem está dentro, em qualquer profundidade (D31); sem `around`, só o host.
- Cada Thing viva tem um nome próprio, `proper_name` (`scrapper#12`), que o `God` dá ao montá-la.

### Os canais

Na 0.18 o canal é de quem está fora das Things: uma tela, um log, um teste (D27). Nenhuma Thing ouve num canal.

| 0.17 | 0.18 |
|---|---|
| `Thing.mind`, `Thing.has_mind()` | saem: a Thing ouve o que desce a árvore |
| `Thing.channel`, o `Bus` do grupo | sai. Uma tela ouve o universo em `Channel.of(universo.proper_name)` |
| `Bus.new()` | `Channel.of(&"nome")`: o canal nasce quando alguém o pede, e `Channel.close(&"nome")` o fecha |
| `Air.subscribe(id, cb, priority)` | `Channel.of(universo.proper_name).subscribe(id, cb, peso)`: o peso maior ouve antes |
| `Air.dispatch(e)` | `coisa.send(id, marcas)`; à mão, só de fora das Things: `Channel.send(&"nome", e)` |
| ouvir tudo | `Channel.tap(func(e: Event, canal: StringName) -> void: ...)`: a telemetria, cada evento uma vez, quando é enviado |

`ViewHost.mount(tela)` não recebe mais o espaço, e a tela tem `channel_name`, o canal dela.

Quando o jogo termina, a lib fecha todos os canais e solta a telemetria (D24, sw1:R13). Uma orelha que é um
lambda segura a Thing que ele usa até o canal fechar; antes disso, uma Thing segura assim fazia o processo terminar
num crash (saída 139, `Nonexistent function 'close' in base 'GDScript'`), depois de o jogo ou a suíte já terem dito o
resultado. O que um autoload do jogo listado antes do `God` enviar ao sair da árvore não chega a ninguém.

### O universo e a partida

- **`Match`.** A `Table` vira a `Match` (`Universe.match.<nome>` no JSON), uma Thing do módulo `d5star`, que todo
  módulo carrega sem pedir. A mesa do sw1 pode ser herdeira dela: `Universe.match.mesa`.
- **`Universe`.** A `Match` herda do `Universe`. O `Universe` hospeda, é a raiz de onde os fatos descem, tem um canal pelo nome dele e o sorteio semeado (`rng`),
  `start(semente)` e `put(coisa, under)`. A `Match` acrescenta as fases, o turno (`play_turn()`) e o dado.
- **`universe()`.** O `table()` da mecânica vira `universe()`, o primeiro universo subindo pelos hosts.
- **`versus` e `against`** saem da `Mechanic` e vão para a `Match`: `(universe() as Match).versus(a, b)`.
- **`The.universe`** é o universo do módulo.

### As cenas

`World`, a base das telas de jogo, e `Game` passam de `Node2D` a `Node`, para caber um mapa 3D. Uma tela que usava
`position`, `scale` ou o desenho do próprio `World` ganha um `Node2D` filho para isso.

### O resto

- `ThingVariant.merge(a, b)` vira `Content.merge(a, b)`. Um operador próprio entra com
  `Content.register_operator(op)`.
- `Drive.boot_errors()` vira `God.boot_errors()`. Os validadores passam a ser do `God` (`globals/god/validator/`),
  e o `ThingHub` os roda: `God.things.validate()`.
- O mod quebrado do jogador não para mais o boot (D29, pf:R25): sai só ele, e `Drive.skipped_mods()` diz qual e por
  quê, para o jogo mostrar. Um erro no conteúdo do próprio jogo ainda para. Uma linha de `stops(hub)` sobre uma coisa
  começa com `Thing '<id>'`: é por ela que o `God` acha o mod.
- `Lang.text(valor)` lê um texto na língua de agora, abaixo do `I18n`. Para o jogo, o `I18n` continua igual.
- O save passa à versão 3, e a língua vira uma parte dele (`lang`).
- O módulo de uma lib é achado sozinho em `addons/<lib>/module`. Não copie mais o módulo de uma lib para
  `game/modules`: o módulo do jogo com o mesmo id vence, sem aviso.

## 4. Os nomes reservados

A lib declara 74 `class_name` (a lista está no `README.md`, em "Nomes reservados"). Os onze novos são `Box`,
`Channel`, `Content`, `EarsValidator`, `HasValidator`, `Lang`, `Match`, `Species`, `SpeciesValidator`, `Tag` e
`Universe`. A lib também tem as Things `route`, `about`, `source` e `swap`, e o nome é único: o jogo não usa esses
nomes nas suas. Um
projeto que declare um deles não abre. Hoje isso acontece só com o sw1, que declara `class_name Box`.

## 5. Por projeto

Medido em 2026-12-04 com `tools/old_names.py`, na `v0.17.1` de cada projeto. São linhas de código (sem os
comentários e os textos) e chaves de JSON.

Os números abaixo não contam o tipo em CamelCase (D19), que veio depois. O contador o mostra na linha "id com o tipo
em minúsculas": 339 no pf (com a cópia da w4v3s, que ele apaga), 988 no sw1 e nenhum na c4rd5. A w4v3s já está
convertida.

### pf, o Pocket Festival

| Nome | Quantas | Onde |
|---|--:|---|
| `"def"` | 210 | o conteúdo do jogo, em `game/modules/pocket_festival/` |
| `Table` | 1 | `tests/test_w4_compose.gd`, que pergunta se o compositor tem uma `Table` |

- **Apague a cópia** `game/modules/w4v3s/` e o teste que a vigia. Na 0.18, a lib acha sozinha o módulo da w4v3s em
  `addons/w4v3s/module` (D4), e a cópia venceria sem aviso. Ela tem os outros 345 nomes que o contador acha no pf.
- **Suba a w4v3s** para a `v0.2.0-rc.1`. O compositor dela passa a montar um `Universe` no lugar da `Table`, e o campo
  `kind` dos gestos vira `role`.
- **A prova** são os MIDI do T19: os mesmos, byte a byte.
- **A D27** não pede nada ao pf: ele só usa `put` e `listens`, sem peso. Suba para a `rc.4` e confira os MIDI.

### sw1, o Scrap Tribes

O grosso da migração.

| Nome | Quantas | Arquivos |
|---|--:|--:|
| `Table` | 1391 | 221 |
| `"def"` | 652 | 22 |
| `big_thing` | 414 | 140 |
| `.above` | 394 | 104 |
| `manifest` | 302 | 114 |
| `_on_event` | 112 | 111 |
| `"ancestor"` | 105 | 8 |
| `add_mechanic` | 88 | 13 |
| `"watches"` | 64 | 63 |
| `"mechanics"` | 55 | 55 |
| `ThingVariant` | 35 | 1 |
| `remove_mechanic` | 31 | 15 |
| `Bus` | 29 | 8 |
| `think` | 28 | 13 |
| `"hears"` | 24 | 24 |
| `_on_thought` | 16 | 15 |
| `Air` | 7 | 2 |
| `has_mind` | 5 | 1 |
| `"kind"` | 4 | 1 |
| `"parts"` | 2 | 1 |
| `ValidatorManager`, `PartsValidator`, `.mind` | 1 cada | 1 cada |

São 3761 no total.

- **O `Box`.** O `class_name Box` de `game/modules/scrap_tribes/content/things/mechanic/box/box.gd` colide com o `Box`
  da lib, e o projeto não abre enquanto os dois existirem. Use o `box` da lib (seção 2) e apague o seu, ou dê outro
  nome ao seu.
- **A mesa.** Vira uma herdeira da `Match`, `Universe.match.mesa`, e no código `Table` vira `Match` e `table()` vira
  `universe() as Match`.
- **A carta.** Continua nativa pelo `"natives"` do `d5star.json` (`card`), e a c4rd5 sobe para a `v0.2.0-rc.1`.
- **A D27** (o R9) troca a coordenação dos eventos. Contado na `rc.3`, no ramo `d518`:
  - 134 `weights` de eventos viram o lugar no `listens` (invertido) ou, para as fases, a `priority` que a mesa dá a
    cada uma;
  - 5 `send_to` viram `send` de um evento com `route` (`Mechanic.route.other` para o comando);
  - 4 orelhas em `Channel.of(bus)` e os 2 `.space` (`mesa.gd:170`, `play.gd:79`) saem: a tela ouve
    `Channel.of(mesa.proper_name)`, e `views.mount(tela, bus)` perde o segundo argumento.
- **A prova** muda: a ordem de quem ouve é outra, então as sementes do T19 não dão mais as mesmas partidas. A prova é
  a mesma semente dar a mesma partida, duas vezes, e os testes do R9 passarem.
- **O D30 e o D31** (o R16 e o R15). Medido em 2026-12-11 numa cópia, sobre a `rc.5` em que a suíte dá 771/0:
  - à máquina, em 159 arquivos: 54 `"inside"` do conteúdo e 9 do JSON escrito nos testes viram `"has"`; 131 `is_a(`
    viram `is_(`; 56 Effects ganham `"around": true`, para valerem como antes para quem está dentro da tribo ou do
    prédio; `InsideValidator` vira `HasValidator`, e `type_of(x).inside` vira `.has`. O sw1 não escreve Tag nenhuma,
    e os 15 `lends` dele são da `vacancy`, que ficam;
  - à mão, porque o GDScript não deixa uma herdeira repetir um nome da `Thing`: o `_is(e, papel)` da `Gesture` e o
    `_has(...)` da carta `migrate` mudam de nome, e a `mesa.gd` lê `_has` no lugar do `inside`;
  - o que lia um Effect entre as `mechanics` (as leis do `decree`, o inspetor, os tiers, as cartas que um efeito
    empresta) passa a lê-lo no `is` da Thing, com `is_(&"lei")`; os testes que escrevem um Effect com `lends` passam a
    `has`. Depois do que a máquina e a mão fazem, a suíte dá 740/31, e esses 31 são esse trabalho.

### c4rd5

Um nome só: o `big_thing` de `Card.gd` vira `host`. É o K1 dela (o pedido `d5star:R1`), que sai na `v0.2.0-rc.1`.

### w4v3s

| Nome | Quantas | Arquivos |
|---|--:|--:|
| `"def"` | 258 | 45 |
| `"ancestor"` | 44 | 16 |
| `"kind"` | 33 | 2 |
| `_on_event` | 4 | 4 |
| `"watches"` | 4 | 1 |
| `manifest` | 3 | 1 |
| `Table` | 2 | 1 |
| `ThingVariant`, `big_thing`, `"mechanics"` | 1 cada | 1 cada |

É o A20 dela (o pedido `d5star:R2`), que sai na `v0.2.0-rc.1`. O `kind` dos gestos é um campo da própria lib, mas a
chave ficou reservada, então ele vira `role`.

### h3x4x

Nada a migrar. Ela só usa `God.media.script`, `Log` e `SeedRng`, que continuam.
