# Guia da 0.18: da D5Star 0.17 para a 0.18

*Para a sessão de cada jogo e de cada lib que usa a D5Star. Escrito em 2026-12-04 pela cabeça do workspace (T20a).*

A 0.18.0 não guarda nenhum jeito antigo, nem como apelido: [D] 2026-12-03 "NAO SE PREOCUPA COM COMPATIBILIDADE,
QUEBRA TUDO DEIXANDO TUDO MELHOR e depois a gente reacopla direitinho nas pontas". Também não há conversor: [D]
"os jogos vao ter q reescrever tudo depois, esquece isso". Cada projeto se reescreve por este guia. O porquê de cada
mudança está em `docs/SPEC-0.18.md`, e o como, no `README.md`.

**O exemplo inteiro é o rally**, o jogo de teste da lib. `git diff 70c6777 dev -- tests/game` mostra a mesma partida
escrita na 0.17 e na 0.18: o conteúdo em `modules/rally/content/things/quadra/` e as mecânicas ao lado dele.

## Como migrar

1. Guarde o resultado de hoje na `v0.17.1`. É o T19 da D5Star, e está no seu `handoff`.
2. Fixe o submódulo na tag de ensaio mais nova:
   `git -C addons/d5star fetch --tags && git -C addons/d5star checkout v0.18.0-rc.3`.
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
7. Confira contra o T19. No sw1: as mesmas sementes dão a mesma partida. No pf: os mesmos MIDI, byte a byte.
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
| `PartsValidator` | o aviso das partes | `InsideValidator` |
| `big_thing` | a Thing de uma mecânica | `host` |
| `.above` | a Thing em que uma parte estava | `host` |
| `.mind` | o canal próprio da Thing, um objeto | `own_channel()`: o canal com o nome dela |
| `has_mind` | se o canal próprio estava aberto | `has_own_channel()` |
| `think` | pensar: um evento no próprio canal | `send_to(self, id, marcas)` |
| `manifest` | o fato público | `send(id, marcas, about)` |
| `_on_event`, `_on_thought` | os dois ganchos da mecânica | `_on_received(e)`, um só |
| `add_mechanic`, `remove_mechanic` | plugar e tirar uma mecânica | `add(coisa)` e `remove(coisa)`: qualquer Thing entra em qualquer Thing |
| `"def"`, `"ancestor"` | de quem uma Thing herda | o id com a cadeia inteira: `"Thing.raquete.esquerda"` |
| `"mechanics"`, `"parts"` | o que vai dentro de uma Thing | `"inside": [...]`, uma lista só |
| `"kind"` | `part`, ou o tipo de uma Thing | sai: a Thing é o que a cadeia dela diz. A chave fica reservada, e um campo do jogo com esse nome muda de nome |
| `"hears"`, `"watches"` | o que a mecânica ouvia: o pensado para ela e o que acontecia no espaço | `"listens": [...]`, uma lista só |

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
  "species": { "dice": "dado" }, "inside": ["Mechanic.placar", "Mechanic.abertura"] },
{ "id": "Thing.dice.rally", "count": 2 },
{ "id": "Species.dado", "type": "ref", "of": "dice" },
{ "id": "Thing.raquete", "abstract": true, "inside": ["Mechanic.maquina"] },
{ "id": "Thing.raquete.esquerda", "side": "esquerda", "x": 2 },
{ "id": "Mechanic.voo", "listens": ["Event.inicio", "Event.rebatida", "Event.ponto", "Event.tick"] },
{ "id": "Event.saque.reto", "vy": 0, "weight": 2 }
```

### O que vai dentro: `inside`

Uma lista só substitui `mechanics` e `parts`, e o `kind` sai. Qualquer Thing entra em qualquer Thing:
- uma mecânica dentro de uma Thing se pluga nela;
- uma tag a marca;
- qualquer outra Thing é uma parte.

O `InsideValidator` avisa do que não faz sentido dentro, como um `universe` ou um `event`.

### As tags

Escreva `{ "id": "Tag.rapida" }` e `"inside": ["Tag.rapida"]`. Para perguntar se uma Thing tem a tag, use
`coisa.is_a(&"rapida")`. Um efeito mira quem tem a tag com `"reaches": ["rapida"]`.

### Escutar: `listens`, `weights` e `on`

- **`"listens": [ids]`** substitui `hears` e `watches`.
  - Um nome pega os herdeiros: `Event.saque` ouve `Event.saque.reto`.
  - A mecânica recebe cada evento uma vez, onde ele passa primeiro. O que é enviado à Thing dela, ou é sobre ela,
    chega pelo canal da Thing, antes do fato, e a mecânica ainda pode mudar `e.data` ou segurar com `e.hold()`. O
    resto chega pelo espaço.
- **`"weights": { "Event.x": 10 }`** substitui o `"priority"` da mecânica, **com o sentido invertido**.
  - Na 0.17, a `priority` menor ouvia antes. Na 0.18, o peso maior ouve antes, e quem não diz pesa 0.
  - Um peso abaixo de 0 ouve depois de quem não diz nada, como a `priority` alta da 0.17. Uma Thing pesa, para um
    evento, o maior peso entre as mecânicas dela que escutam esse evento (D26); até a `rc.2` ela nunca pesava menos
    que 0, e o "ouvir depois" se perdia entre as Things de um espaço.
  - `"*"` é o peso de todo evento que as outras chaves não nomeiam (D25, sw1:R14): quem escuta tudo e precisa
    ouvir primeiro escreve `"listens": ["*"], "weights": { "*": 100 }`. Uma chave da linhagem do evento ganha do
    `*`: com `{ "*": 100, "Event.phase": 0 }`, as fases pesam 0. A chave `"Event"` pesa todo evento do conteúdo;
    o `*` pesa também o fato que não é um Event do conteúdo.
  - Para pesar pelo evento ou pelo estado da Thing, sobrescreva `weight(e)`, nunca com sorteio.
  - O `"priority"` de um efeito continua, para a ordem dos efeitos.
- **`"on": ["nome.do.canal"]`** escuta também num canal público com nome.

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

### O gancho único e os dois envios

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

- **O gancho.** Uma mecânica que escuta alguma coisa escreve `_on_received`, ou o boot avisa. `e.channel` diz por
  onde o evento veio: o nome próprio da Thing (o canal dela), o espaço, ou um canal de `on`. Um molde (`abstract`)
  pode escrever o `listens` dos herdeiros sem escrever o gancho: o aviso fala de cada herdeiro, nunca do molde (D23).
- **`send_to(coisa, id, marcas)`:** vai direto ao canal de `coisa`. É o comando. `send_to(self, ...)` é o pensamento
  de antes.
- **`send(id, marcas, about)`:** é o fato público. Primeiro `about` ouve, depois a definição do evento cai, depois o
  espaço recebe.
- A mecânica age direto só no próprio host. Para mexer em outra Thing, ela envia. Ler outra Thing é livre.

### O host

- `host` substitui `big_thing` (a Thing de uma mecânica) e `above` (a Thing de uma parte). `inside` é o que está
  dentro.
- `coisa.add(outra)` e `coisa.remove(outra)` substituem `add_mechanic` e `remove_mechanic`.
- Um efeito no host alcança quem está dentro, em qualquer profundidade.
- Cada Thing viva tem um nome próprio, `proper_name` (`scrapper#12`), que o `God` dá ao montá-la.

### Os canais

| 0.17 | 0.18 |
|---|---|
| `Thing.mind` | `Thing.own_channel()` |
| `Thing.has_mind()` | `Thing.has_own_channel()` |
| `Thing.channel`, o `Bus` do grupo | `Thing.space`, o nome do canal público: `Channel.of(thing.space)` |
| `Bus.new()` | `Channel.of(&"nome")`: o canal nasce quando alguém o pede, e `Channel.close(&"nome")` o fecha |
| `Air.subscribe(id, cb, priority)` | `Channel.of(Channel.AIR).subscribe(id, cb, weight)`: o peso maior ouve antes |
| `Air.dispatch(e)` | `Channel.send(Channel.AIR, e)` |
| ouvir tudo | `Channel.tap(func(e: Event, canal: StringName) -> void: ...)`: a telemetria, todo evento de todo canal |

Quando o jogo termina, a lib fecha todos os canais e solta a telemetria (D24, sw1:R13). Uma orelha que é um
lambda segura a Thing que ele usa até o canal fechar; antes disso, uma Thing segura assim fazia o processo terminar
num crash (saída 139, `Nonexistent function 'close' in base 'GDScript'`), depois de o jogo ou a suíte já terem dito o
resultado. O que um autoload do jogo listado antes do `God` enviar ao sair da árvore não chega a ninguém.

### O universo e a partida

- **`Match`.** A `Table` vira a `Match` (`Universe.match.<nome>` no JSON), uma Thing do módulo `d5star`, que todo
  módulo carrega sem pedir. A mesa do sw1 pode ser herdeira dela: `Universe.match.mesa`.
- **`Universe`.** A `Match` herda do `Universe`. O `Universe` hospeda, tem o espaço e o sorteio semeado (`rng`),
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
- `Lang.text(valor)` lê um texto na língua de agora, abaixo do `I18n`. Para o jogo, o `I18n` continua igual.
- O save passa à versão 3, e a língua vira uma parte dele (`lang`).
- O módulo de uma lib é achado sozinho em `addons/<lib>/module`. Não copie mais o módulo de uma lib para
  `game/modules`: o módulo do jogo com o mesmo id vence, sem aviso.

## 4. Os nomes reservados

A lib declara 73 `class_name` (a lista está no `README.md`, em "Nomes reservados"). Os dez novos são `Box`,
`Channel`, `Content`, `InsideValidator`, `Lang`, `Match`, `Species`, `SpeciesValidator`, `Tag` e `Universe`. Um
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
- **A prova** são as partidas do T19: as mesmas sementes dão a mesma partida.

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
