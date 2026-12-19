# D5Star

[![suite](https://github.com/Slaxis/d5star/actions/workflows/suite.yml/badge.svg?branch=dev)](https://github.com/Slaxis/d5star/actions/workflows/suite.yml)

Biblioteca data-driven de criação de jogos em Godot 4.8. Tudo que o jogo
define vive em JSON; o código da engine é genérico e nunca sabe o nome de
nada específico de um jogo.

O nome vem do dado: o **d5\***, que mostra 0..5 e **explode nos dois
sentidos** — tirou 5, rola de novo e soma; tirou 0, rola de novo e subtrai.
Média 2,5, e as explosões se cancelam exatamente, então o dado é simétrico:
foge para cima com a mesma facilidade que foge para baixo. É o que permite ao
azarão vencer sem que ninguém tenha inclinado a régua a favor dele.

```gdscript
D5.roll(rng)                    # um d5*
D5.check(base, rng)             # base + 2d5*
D5.contest(ataque, defesa, rng) # margem: > 0 significa que o ataque venceu
D5.read(rng)                    # 2d5* lido de novo: total, estrelas (os 5 que somaram) e zeros (os 0 que viraram)
D5.against(base, 5, rng)        # contra uma dificuldade: margem, graus (margem ÷ 5), estrelas e zeros
D5.versus(ataque, defesa, rng)  # a disputa com as estrelas e os zeros de cada lado; empate é de quem resiste
D5.attempt(base, 8, força, rng)  # o teste em dois passos: base contra 8 diz se conseguiu; só então força diz quanto rende
D5.attempt_versus(base, quem_resiste, força, armadura, rng)  # o mesmo, com o outro lado rolando nos dois, como um golpe
```

O teste em dois passos (D51, "é um dc roll de 'conseguir' e um roll de yield") é um golpe que acerta e
depois fere, um trabalho que sai e depois rende: o primeiro dado diz se conseguiu; só então o segundo,
a força mais 2d5\*, diz quanto, um prêmio (`prize`, 1) mais um por `step` inteiro dele (5, o grau). O
segundo tem que passar do que resiste, 0 contra ninguém, ou não rende nada; quem falha o primeiro não
rola o segundo. O `amount` nunca fica abaixo de 0, e `first` e `second` são os dois `Outcome`, com as
estrelas de cada um.

Consumida como **git submodule** em `res://addons/d5star/`.

**Vindo da 0.17?** A 0.18 quebra tudo, sem apelidos e sem conversor. Use o `docs/archive/GUIA-0.18.md`: ele traz os passos,
o que saiu e o que entrou no lugar, e quanto cada jogo e cada lib do workspace ainda tem a mudar.
`python addons/d5star/tools/old_names.py .`, rodado na raiz do jogo, conta o que falta.

---

## Instalação

```bash
git submodule add https://github.com/Slaxis/d5star.git addons/d5star
git submodule update --init --recursive
```

Abra o projeto no Godot e habilite **D5Star** em `Project Settings > Plugins`.
O plugin, em `plugin/`, registra os cinco autoloads na ordem correta — o jogo nunca escreve
essas linhas no `project.godot` à mão:

```
Log · Drive · God · The · I18n
```

Depois de habilitado uma vez, as entradas ficam gravadas no `project.godot`;
builds headless e exportadas não precisam de nada.

O `I18n` escolhe a língua do jogo, avisa a troca (`lang_changed`) e a guarda nas
configurações e no save, como uma parte dele. Ler um texto `{ "pt": ..., "en": ... }`
na língua de agora é do `Lang`, embaixo de tudo: uma coisa, um `Record` ou um módulo
o usam sem chamar o `I18n`, que fica acima deles (D14b).

Para clonar um jogo que já usa a lib:

```bash
git clone --recursive <url-do-jogo>
# ou, se já clonou sem --recursive:
git submodule update --init --recursive
```

Para atualizar a lib num jogo:

```bash
git submodule update --remote addons/d5star
git add addons/d5star && git commit -m "chore: bump d5star"
```

O jogo fica pinado no commit que você commitou. Nenhum update chega sozinho.

---

## Configuração

A lib carrega dois arquivos e faz merge, com o projeto sobrescrevendo:

**`addons/d5star/engine.json`** — layout interno da lib. Viaja com o
submodule; um jogo não mexe aqui.

**`res://d5star.json`** — layout do jogo. **Opcional**: todas as chaves têm
default, então um projeto novo boota sem criar o arquivo.

```json
{
  "game_root": "game",
  "modules": "modules",
  "defs": "defs",
  "user_modules": "user://modules",
  "libraries": "addons",
  "library_module": "module",
  "module_manifest": "module.json",
  "content": "content",
  "system": "system",
  "game_config": "game",
  "scene_dir": "scene"
}
```

`engine_root` não é configurável: o `Drive` deriva a raiz da própria
localização do script, então a lib funciona de qualquer pasta.

O `d5star.json` também guarda o que é do jogo e não de um módulo, como a chroma
do jogo, `"chroma": "two_tone"` (veja *As cores dos sprites*, abaixo). O código
lê uma chave com `Drive.setting(chave, padrão)`.

Toda coisa embaixo de `content/things/` de um módulo escreve no id a cadeia
inteira (D9b): a primeira palavra é o Def dela, depois as coisas de que ela
herda, e por último o nome, `Thing.raquete.esquerda`; a pasta onde ela está
não conta. O Def é o tipo da coisa, então se escreve no singular, `biome.x`,
como o `ref` da lib; o arquivo e a pasta, que guardam muitas, podem ficar no
plural, `things/biomes/biomes.json`.
Um Def fornecido, um script do jogo com aquele id em `game/defs/`, recebe a
coisa se for um `KindDef`, o único Def que guarda coisas; sem script, a lib
infere um `KindDef`, uma tabela, que vive enquanto o módulo está ativo.
Qualquer outra coisa é erro, com o caminho do arquivo, em `God.things.errors()`,
e o `Game` não sobe: uma coisa `rules.x`, por exemplo, já que o
`RulesDef` lê o JSON dele inteiro e não guarda coisa.

A lib não fornece Def nenhum. Os fluxos de telas são coisas do Def `flow`,
`Flow.rally_flow`, e o `Game` pega deles o fluxo que as regras nomeiam.

O que uma coisa tem é uma lista só, `"has": [...]` (D9c; `inside` até a
0.18.0-rc.5, D30): o
catálogo faz cada coisa que ela nomeia e a põe dentro de cada instância, uma
mecânica, que se pluga, ou qualquer outra coisa, `{ "id": "Thing.caixa",
"has": ["bola", "Mechanic.voo"] }`. `mechanics`, `parts`, `kind` e `inside`
não são mais campos: são erro, com o caminho e a chave a escrever. Uma coisa é o que a cadeia dela diz, e
uma mecânica é herdeira de `mechanic`. O que uma coisa é por papel é outra
lista, `"is": [...]` (D31): as Tags dela (veja "As tags").

---

## Qual módulo abre

Um jogo pode ter mais de um módulo nativo em `game/modules/`. O jogo abre o
primeiro pela `order` do `module.json`, e `-- module=<id>` na linha de comando
abre outro (v0.14.0):

```bash
godot --path . -- module=scrap_tribes
```

Um id que não existe para o boot numa tela de erro, com a lista dos módulos.
`Game.pick_module(modules, args)` faz a escolha, sem cena, para os testes.

**O módulo que uma lib traz** (D4). Uma lib montada em `res://addons/<lib>/`
que tem `module/module.json` traz um módulo, e o jogo o pede com
`"requires": ["<id>"]`, sem copiar nada: a w4v3s traz o `w4v3s` em
`addons/w4v3s/module/`. Os módulos vêm de três lugares, nesta ordem: o
`game/modules/` do jogo, as libs e o `user://modules/`. Um módulo do jogo com o
mesmo id de um de lib é o que vale, sem aviso; a pasta `user://modules/<id>`
continua sobrepondo o conteúdo dos dois. `libraries` e `library_module` no
`d5star.json` mudam onde as libs ficam e o nome da pasta do módulo.

**A ordem em que a pasta é lida** (D43). Quem percorre as pastas do módulo é o
`PathManager`, e só ele: em cada pasta, primeiro os arquivos e depois as
subpastas, os dois por nome, então o jogo lê o módulo na mesma ordem no
Windows, no Linux e num jogo exportado. Um nome que começa com ponto fica de
fora, e um arquivo que o jogo exportado converteu (`x.png.import`,
`x.gd.remap`) vem uma vez, pelo nome que o jogo abre. Quando dois arquivos
têm o mesmo nome, o `PathManager` acha o da pasta mais rasa.

**O módulo da própria lib** (D13a). A D5Star traz o módulo `d5star`, em
`addons/d5star/module/`, com as coisas comuns a todo jogo: o dado
(`Thing.dice`) e a partida (`Universe.match`). Todo módulo o carrega sem
pedir, abaixo de tudo o que pede, então o que um jogo escreve vale por cima.
Um módulo do jogo com o id `d5star` toma o lugar dele, e `core_module` no
`d5star.json` muda o id (vazio: nenhum).

**A cena de um módulo pedido** (D15). Uma cena é procurada no módulo ativo,
depois em cada módulo que ele pede, do mais perto ao mais longe, e por fim no
`scene/` do jogo: um mod que só muda números joga nas telas do jogo que pede.
O `module_changed` do `ModuleManager` diz as pastas de todos esses módulos, a
do ativo primeiro.

**O universo do módulo e o boot dele** (D11b, sw1:R6). As regras do jogo,
`content/system/game.json`, nomeiam o universo, `"universe": "quadra"`: o
`Game` o monta, o abre com a semente de `-- seed=<n>` (o relógio quando não
há) e o guarda em `The.universe`. Um nome que não é coisa nenhuma, ou que não
é herdeiro de `universe`, para o boot com o motivo; um jogo que não nomeia
nenhum sobe sem universo. Aberto, o universo envia o fato `started` sobre si
mesmo: a mecânica dentro dele que o escuta, `"listens": ["started"]`, é o boot
do módulo, e um mod que põe outra mecânica nele, ou tira uma, sobe de outro
jeito. No rally, a `Mechanic.abertura` põe a bola e as raquetes na quadra.
`Game.universe_error(id)`, `Game.open_universe(id, semente)` e
`Game.pick_seed(args)` fazem cada passo sem cena, para os testes.

O `Game` e o `World` são `Node` (D11b, "Pq game.gd é Node2D?", "E se eu quiser
um mapa 3d?"). O `World` é a cena de um universo: lê `universe`, sai do fluxo
com `go("transição")`, e o que mostra é um filho dele, um `Node2D` para um
tabuleiro ou um `Node3D` para um mapa.

---

## Mods: o modelo do Caves of Qud

A lib foi pensada para mods do jeito do Caves of Qud: "o usuario prove `<thing>.json`, `<thing>.png` e `<thing>.gd` e vc tem a injeção de nova funcionalidade", nas
palavras do autor. Para cada coisa, um módulo traz até três arquivos com o id
dela no nome, em qualquer pasta do seu `content/`:

- `<id>.json`, os dados, sozinha ou numa lista de coisas;
- `<id>.png`, a imagem;
- `<id>.gd`, o comportamento: um script que estende `Thing`, ou `Mechanic`
  para uma mecânica, sem `class_name`. Uma coisa sem script nasce do script
  do pai.

O id escreve a cadeia inteira, `<Tipo>.<...>.<nome>`, e é o único formato
(D9b): `Thing.raquete.esquerda` é a coisa `esquerda`, herdeira de `raquete`,
herdeira da nativa `Thing`. A primeira palavra é o tipo, em CamelCase, e as
outras são minúsculas (D19). O id tem uma forma só (D70): a lib guarda, compara e
diz o id como o conteúdo escreve, na memória, nas tabelas, no save e nas
mensagens, e o snake case fica só no nome dos arquivos e das pastas. A tabela de
`MapTemplate.ilha` é `MapTemplate`, e um `KindDef` de `map_template.gd` é a
dela, como o Python dá nome a uma classe no módulo dela. A maiúscula é sintaxe:
só a primeira palavra tem uma, e uma maiúscula depois dela (`Groove.Polka.light`)
para o boot, com o id a escrever. Um tipo não é uma coisa: a
declaração `Ref.interval` fala do tipo `Interval`, e `Musician.musician` é uma
coisa com o nome do próprio tipo. O tipo em minúsculas é erro de boot, com o id
a escrever. Do código, um id em snake case (`"thing.bola"`) não acha nada, e o
log diz como escrever. O `attribute()` lê um campo que escreve um id com o tipo
como ele está escrito (D21): `" MapTemplate.ilha "` lê `MapTemplate.ilha`;
qualquer outro texto, em minúsculas. Ninguém escreve `def` nem `ancestor`: os dois são
erro, com o caminho. A cadeia tem de ser a inteira, a do pai mais o nome:
`raquete.esquerda` é erro quando `raquete` é `Thing.raquete`, e o boot diz o
id a escrever. O def é a raiz: uma nativa, ou um Def do jogo, que não dá dado
nenhum às coisas dele (`Flow.rally_flow`). Uma coisa é a cadeia inteira dela
(D60): o nome, o último pedaço, é único só entre os irmãos, como o nome de um
método numa classe do Python, então `Groove.polka.light` e `Groove.baiao.light`
são duas coisas. Um id sem ponto é um nome, e numa camada de mod muda só o que
escreve (o boot recusa o nome que duas coisas terminam). As nativas
da lib estão em `"natives"` no `engine.json`, com o nome da classe delas: `Thing`,
`Mechanic`, `Event`, `Effect`, `Universe`, `Tag`, `Field`, `View`, `StarThing`,
`Driver`, `Transition` e `Dialog`. Uma coisa pode ter o nome de uma nativa: a
maiúscula separa a coisa `mechanic` do tipo `Mechanic`. Um jogo acrescenta as suas
no `res://d5star.json`. O dado e a partida são coisas do módulo da lib
(D13a), e a cadeia passa por elas: `Thing.dice.rally`, `Universe.match.quadra`.

**Os nomes na árvore** (D60, SPEC 25, o Python dos jogos). Quem a coisa é, o
motor escreve em nomes `__x__`, como o Python; o conteúdo nunca escreve um, e
um `__x__` num JSON para o boot:

| | O que é | `Groove.polka.light` |
|---|---|---|
| `__name__` | o nome, o último pedaço | `light` |
| `__qualname__` | a cadeia inteira, como o conteúdo escreve: a identidade | `Groove.polka.light` |
| `__base__` | de quem herda, a cadeia inteira | `Groove.polka` |
| `__mro__` | a cadeia que herda, ela primeiro, até a nativa | `["Groove.polka.light", "Groove.polka", "Groove"]` |
| `__module__` | o módulo que a escreveu primeiro | `w4v3s` |

Uma referência com maiúscula, `Groove.polka.light`, é absoluta: é aquela coisa,
sem busca. Uma sem maiúscula é um caminho, `light` ou `polka.light`: a primeira palavra se
acha pelo escopo de quem a escreveu (os filhos dela, os irmãos, subindo a
cadeia, depois o módulo e os que ele pede), e o resto desce pelos filhos. O
irmão ganha de uma coisa longe, e a coisa de um mod de uma do jogo base. Duas
candidatas à mesma distância param o boot, com as duas (`NamesValidator`); o
caminho só vale quando chega ao fim, então `banda.leve` não é `prato.leve`.
Quem lê um campo do conteúdo passa a coisa que o escreveu,
`God.things.create("light", perto)`; sem ela, o escopo começa no módulo. O
código de uma lib escreve o caminho absoluto, `Groove.polka.light`, que nunca
fica ambíguo.

- `God.things.family(id)` dá as cadeias inteiras, `Event.saque.reto`; um
  sorteio (`pick`) também.
- `God.things.qualname(ref)` dá a cadeia que uma referência acha;
  `God.things.mro(id)`, o `__mro__` dela.
- A tabela de um tipo (`KindDef`) guarda pelo nome; só os nomes repetidos
  ganham o fim de caminho que os separa (`tambor.leve`, `prato.leve`), e
  `qualname_of(chave)` dá a cadeia.
- Um script de nome repetido é `<caminho>.gd`, `prato.leve.gd`; sem ele, a
  coisa nasce do script do pai.
- `listens` com um caminho, `["compasso.fim"]`, ouve os eventos cuja cadeia
  termina nele; com maiúscula, `["Event.compasso.fim"]`, só aquele evento, e
  `["Event.fim"]` só o `Event.fim`; o nome, `["fim"]`, ouve todos os `fim`. `is_`
  lê um nome ou um caminho da cadeia do mesmo jeito.
- Um save guarda o `__qualname__`, que não muda quando outro módulo acrescenta
  uma coisa de mesmo nome.

**Uma mecânica** (J189) é o JSON dela e, quando faz alguma coisa, o
`<id>.gd` dela, que estende `Mechanic` e reescreve só os ganchos:
`_on_attach()`, `_on_detach()` e `_on_received(e)`, o gancho único (D10a):
todo evento que ela ouve chega ali. O dado diz o que ela ouve numa lista só
(D10b), `"listens": ["Event.tick", "Event.ponto"]`; um nome pega os
herdeiros, e `"*"` pega todo evento. Uma mecânica que diz `listens` escreve
`_on_received`, ou o boot avisa (`HookValidator`); a que não ouve nada, como
um efeito, não precisa, nem um molde (`abstract`), que nunca é feito e pode
escrever o `listens` que os herdeiros herdam: cada herdeiro é conferido por
si (D23, sw1:R12).

**A árvore e a rota** (D27, sw1:R9: "eu deveria só ouvir meu host"; "E que
resolve pra onde ele vai"). Uma coisa só ouve o que um evento endereça a ela.
Ela envia com um verbo só, `send(id, marcas, sobre)`, e o evento acha o
caminho dele: leva uma lista de endereços, a rota, e anda nela de uma vez,
dentro do `send`.

- **Onde ele começa** é o `route` da definição do evento, uma lista de
  mecânicas de `Mechanic.route` que enchem a rota, em ordem, no gancho
  `_on_sent(e)`. Sem `route`, o evento vai à definição dele, onde o efeito
  pousa, e depois à raiz da árvore de quem enviou, o universo em que ela está.
  O módulo da lib traz `Mechanic.route` (isso), `Mechanic.route.other` (o
  alvo e o que está dentro dele, o envio direto de antes) e
  `Mechanic.route.source` (quem enviou, um pensamento). Um herdeiro escreve o
  `route` inteiro, sem juntar com o do pai (`Field.swap`):
  `{ "id": "Event.golpe", "route": ["Mechanic.route.other", "Mechanic.route"] }`
  chega primeiro ao alvo, que pode mudar ou segurar, e depois desce da raiz.
  Um jeito novo de começar é uma herdeira de `Mechanic.route` com o script
  dela.
- **Como ele desce.** De cada coisa a que chega, ela ouve, quando escuta, e
  as coisas de dentro dela onde algo escuta entram na frente da rota, na
  ordem que o host deu: a `priority` (de 0, a próxima, a 100, a mais longe;
  o host a dá onde declara a coisa, `"has": { "Mechanic.mate":
  { "priority": 30 } }`), depois o lugar dela para o evento, também de 0 a
  100, depois a ordem em que foram declaradas. O lugar se escreve no
  `listens`, um mapa no lugar da lista: `"listens": { "Event.ponto": 5,
  "*": 50 }` (o nome mais perto da linhagem do evento, senão o `*`; a lista é
  lugar 0). Uma coisa fica no lugar mais próximo do que escuta o evento nela,
  ela mesma ou uma de dentro. Não há a chave `order`: ela já é campo de
  módulos e de jogos (o `module.json`, as formas da w4v3s). Uma coisa e o que
  está dentro dela ouvem antes da próxima coisa do host. Um script pode
  reescrever `order(e)` ou `priority()` para ordenar pelas marcas, nunca por
  sorteio.
- **Quem ouve** pode mudar `e.data`, mandar adiante, `e.now(coisa)` (a
  próxima) ou `e.later(coisa)` (a última), ou parar, `e.hold()`, que esvazia
  a rota. O evento chega a cada coisa uma vez só, e não entra onde nada
  escuta: cada coisa sabe o que ela e as de dentro escutam, por nome.
- **Quem saiu não ouve.** O evento chega a quem, na sua vez, ainda está na
  árvore por onde ele entrou: uma coisa tirada antes da vez dela, sozinha ou
  dentro de outra que saiu, não ouve; uma movida para outro lugar da mesma
  árvore ouve, uma vez, onde está agora. Mandada na mão, `e.now(coisa)` ou
  `e.later(coisa)`, ela ouve onde estiver.
- **A saída de uma coisa** é `coisa.self_destruct()`, em três passos. Ela se
  marca, `destructing`, e daí em diante nenhum evento em curso entra nela nem
  no que ela tem dentro: quem ainda ia ouvir não ouve. Ela avisa, com
  `Event.self_destruct` sobre si mesma: ouve o que está dentro dela, depois o
  host e o que está dentro dele, com ela ainda lá. E sai do host, inteira. O
  aviso não sobe sozinho: o host que ouve decide o que faz, a própria saída
  inclusive. Quem saiu assim fica surdo, mesmo a um evento mandado a ele, até
  um host o receber de volta com `add`. Quem calcula o fim (a morte, no
  lore do jogo) é quem chama, depois de enviar o fato e ver que ninguém o
  segurou:

  ```gdscript
  func _on_received(e: Event) -> void:           # morte.gd, de um soldado
      if e.target != host or host.attribute("hp", 1) > 0:
          return
      if not send("Event.died", {}, host).held:
          host.self_destruct()
  ```

  Quem ouve o aviso confere de quem ele é: `e.target == host` dentro de quem
  sai, `e.target.host == host` no host.
- **Quando a rota acaba,** o fato que desceu de uma raiz é contado no canal
  dela, `Channel.of(universo.proper_name)`, onde uma tela ouve o que
  aconteceu, com as marcas como ficaram; um fato segurado não é. Nada guarda
  um evento que ninguém ouviu, e a rota vazia não segura coisa nenhuma.

O que se envia é um `Event`, uma coisa. Uma mecânica envia como a coisa dela.

**O host** (D9a). Qualquer coisa entra em qualquer coisa: `host.add(coisa)`
a põe dentro, e daí `coisa.host` é quem a hospeda e o host a tem: `host.has_()`
a lista.
É uma relação só, no lugar do `big_thing` da mecânica e do `above` da coisa.
Uma mecânica dentro de uma coisa se pluga nela; uma Tag no `is` dela lhe traz
o que a Tag faz; um efeito `around` no host alcança tudo o que está dentro
dele, em qualquer profundidade (D31); o host é dono do que está
dentro, e a coisa aponta para o host de leve (`WeakRef`). `add` tira a coisa
do host em que ela estava e devolve `false` quando ela não entra (nela mesma,
ou numa coisa que está dentro dela); `remove` a tira. O `Universe` põe cada
coisa dentro dele, ou dentro de outra (`put(coisa, dentro_de)`). Uma mecânica lê os efeitos do host pelo nome dela, nunca como campos
seus: o efeito não sobe da mecânica para o host.

**Os *thing methods*** (D30, sw1:R16). Um *thing method* termina em `_` e só
pergunta o que a Thing é ou tem, pelas chaves `is` e `has`: responde e não muda
nada. A família é fechada (`is_`, `has_`) e cresce só com o sim do autor.
`coisa.is_(&"x")` diz se ela é `x` (D31, veja "As tags"), e `coisa.is_()`, sem
nome, devolve o que ela carrega no `is`: uma cópia das Tags e dos Effects dela,
na ordem em que vieram, nunca nula (D32). `coisa.has_()` é o
que ela tem no primeiro nível, contando o que as Tags dela trouxeram, e
`coisa.has_(&"x")` só o que `is_(&"x")`: uma cópia, nunca nula, vazia quando não há. Cada coisa responde só por
si ("se a pergunta é algo que eu tenho, é sempre o 1"): para descer, pergunte
ao `has_` de cada uma. A lista é privada, `_has`, e só `add` e `remove` a mudam.
Uma subclasse da Thing, do jogo ou de uma lib, não pode ter membro com o nome de
um privado da Thing (`_has`, `_is`, `_union`, `_host`): o GDScript não deixa
sombrear, e o script não carrega (D32; o sw1 trocou o `Gesture._is` e o
`migrate._has` das cartas).

**O universo** (D11a, "o Universe é o agregado e o World é uma cena daquele
Universe"). O `Universe` é a coisa que guarda um jogo: o que está numa partida
está dentro dele, em qualquer profundidade, e é a raiz de onde os fatos
delas descem (D27); ele tem o sorteio semeado, `rng`, e um canal, pelo nome
próprio dele, onde uma tela ouve os fatos dele; ele não fica dentro de nada. `start(semente)` o abre. Um jogo sem turno escreve só
`{ "id": "Universe.festa" }`. A `Match`, a partida (D13a; antes `Table`:
"eu quero mudar o nome table, acho q faz sentido pro sw1 mas nao eh um bom nome
generico"), é um universo com turno, do módulo da lib: as fases (`"phases"`),
a conta dos turnos e o dado (`"dice"`, dentro dela), `play_turn()`, e o dado
jogado com o sorteio dela, `versus(ataque, defesa)` e `against(base,
dificuldade)`, e o teste em dois passos, `attempt(base, dificuldade, força)` e
`attempt_versus(base, quem_resiste, força, armadura)`, com o `step` no grau do
dado quando não diz outro. No fim de cada turno, em cada coisa dela, cada box
que se enche sozinho se enche pelo `refill`, e cada efeito conta um turno a menos.
Um jogo escreve a sua como herdeira, `Universe.match.mesa`.
Uma mecânica acha o universo da coisa dela com `universe()`, e a partida com
`universe() as Match`.

**As tags** (D9d, D31, sw1:R15: "a distinção do que a coisa é e do que a coisa
tem"). Uma coisa se lê pelo id, o que ela é por natureza; pelo `is`, o que ela
é por papel, uma lista de Tags herdada pela cadeia como o `has`; e pelo `has`,
o que ela tem: `{ "id": "Tag.rapida" }` e a bola com `"is": ["Tag.rapida"],
"has": ["Mechanic.voo"]`. Uma Tag fica no `is`: escrita no `has`, para o boot e
diz "write it in 'is'". `coisa.is_(&"rapida")` pergunta o que a coisa é: a
cadeia do id, as Tags do `is` (e as herdeiras de uma) e um Effect enquanto ele
dura; quem carrega uma Tag não é uma Tag. (`is` é palavra reservada do
GDScript, daí o `_`; o `is_a` de antes saiu, sem apelido.)

Uma Tag traz o que faz: o `has` dela (mecânicas, cartas, qualquer coisa) se
pluga na coisa que a carrega, o `host` das partes, na ordem escrita, como se a
coisa o listasse, e o `has_` da coisa as conta; os `mods` e os `blocks` dela
valem na união da coisa (`coisa.effect()`). Tirar a Tag tira o que ela trouxe.
O `reaches` diz quem pode carregá-la: um `add` numa coisa que ela não alcança é
recusado (devolve `false`), e um `is` no JSON numa coisa que ela não alcança
para o boot. `add(tag)` a põe no `is`, `remove(tag)` a tira; não há método
novo, nem o atalho `"tags"`.

**A Tag de grupo** (D48, sw1:R18, "o comportamento do AutoTag tem q virar
nativo do Tag"; o nome de grupo, e não de família, D55, sw1:R23: "Familia me
parece um conceito por enquanto totalmente scrap tribes"). Uma Tag entra num
grupo feito na partida, uma família, um time, uma matilha, uma guilda,
`tag.join_group(&"familia_3")`: um nome dela, que nenhum módulo precisa
escrever, e que o `is_` responde, na Tag e no host dela. Uma Tag tem um host
só, então cada membro carrega uma cópia, e cada cópia entra no mesmo grupo:
`membro.is_(&"familia_3")` vale para todo membro, e a cadeia da Tag continua
valendo (`membro.is_(&"family_tag")`). Uma Tag é de um grupo enquanto vive
(entrar de novo no mesmo não muda nada, em outro é recusado), e
`tag.group()` diz qual. Tirada a cópia, o host sai do grupo. A lib não
salva coisa nenhuma: o jogo que salva os grupos os põe de novo ao carregar.

**O Effect** (D31: "um Effect é um Tag mais algo de temporalidade no
contrato"). O `Effect` é herdeiro da `Tag`, uma Tag com tempo: só ele tem
`turns` (quantos turnos dura; -1, para sempre) e `stack` (`renew`, `add` ou
`keep`, quando cai de novo numa coisa que já o carrega), e só ele tem aura,
`"around": true`, que o faz valer também para o que está dentro do host, em
qualquer profundidade (sem ela, vale só para o host). O `lends` de antes é o
`has` dele: um `lends` num Effect para o boot e diz "write 'has'"; e uma Tag
que escreve `turns`, `stack` ou `around` também para. A cada turno a `Match`
conta os efeitos das coisas dela, e o que acaba sai, levando o que trouxe.

**O canal** (D5 a D7, D27). Coisa nenhuma usa canal: o canal é de quem
está fora das coisas, uma tela, um log em disco, um teste. Um `Channel` se
pede pelo nome: `Channel.of("nome")` devolve o canal e o cria na primeira
vez, e `Channel.close("nome")` o fecha, tirando as orelhas e o nome do
catálogo. O catálogo é da própria classe, sem autoload. Uma orelha,
`subscribe(id, callback, peso)`, ouve o id e os herdeiros dele, do peso maior
para o menor (ou de quem pesa cada evento, `weigh`), e `e.hold()` para os de
depois. Um ouvinte ouve um evento uma vez, mesmo com duas orelhas que batem.
Quando o jogo termina, o `God` fecha todos os canais e solta a telemetria,
`Channel.close_all()` (D24, sw1:R13): uma orelha que é um lambda segura o que
ele usa, e uma coisa segura assim morre ali, e não na desmontagem do Godot,
onde o processo terminava num crash. Quem ouve um canal é chamado na thread
principal, mesmo quando o evento foi mandado de outra (D34, "Threads: o
conteúdo compilado").

- **O nome próprio** (D6). O `God` dá a cada coisa que monta, e a cada
  mecânica dela, o nome dela mais a conta das que já fez com esse nome:
  `bola#3`, `voo#7`. O nome não muda enquanto ela vive. O canal de um
  universo tem o nome dele e fecha quando ele morre; o `ViewHost` põe o da
  tela em `channel_name`. Não existem mais o `Bus`, o `Air`, o `mind`, o
  espaço nem o `send_to`.
- **A telemetria** (D5). `Channel.tap(callback)` vê todo evento que uma
  coisa envia, uma vez, quando ele é enviado, na ordem dos envios, mesmo os
  segurados, com o nome do canal em que ele é contado; e todo evento mandado
  num canal à mão: `callback(evento, nome_do_canal)`. `Channel.untap(callback)`
  para. Sem nenhuma, não custa nada; o `tests/bench.tscn` conta os eventos da
  partida assim. O `HookValidator` avisa no boot de um `_on_*` que não é
gancho e de um método da lib que o script reescreve, e a lib inclui as
nativas que um jogo registra no `d5star.json`: uma nativa diz na constante
`HOOKS` os ganchos que não começam com `_on_`, e um método público do script
que não é nenhum deles também é avisado; o `EffectValidator`,
de um campo em `mods` que coisa nenhuma tem. O contrato inteiro, com o
`Effect`, o `Dice` e a `Match` (a `Table` de antes), está no `docs/D5STAR.md` §2 do jogo.

**Mesclar.** Uma coisa escrita de novo, com o id e o def de uma que um módulo
abaixo já tem, muda só o que escreve: um número com operador age sobre o de
baixo, uma lista se junta, `{"-": [...]}` tira itens dela (J204), e o resto
fica como estava. Uma linha só com o nome muda a coisa daquele id,
`{ "id": "barracks", "cost": "+1" }`, põe uma coisa dentro dela,
`{ "id": "cria", "has": ["birth"] }`, muda um campo da que está dentro,
`{ "id": "cria", "has": { "birth": { "max": "+1" } } }`, ou a tira,
`{ "id": "cria", "has": { "-": ["birth"] } }`.

**O operador sempre combina** (D49, tcs:R10, "o operador sempre indica
combinar [...] a interrupção é o valor sem o operador"). Um operador sem nada
embaixo espera, escrito como está: a mescla nunca o resolve sobre nada, e
`"-5"` é `"-5"`. Um operador de número (`+`, `-`, `*` ou `/` com um número)
sobre outro que espera junta com ele, as somas somadas e os produtos
multiplicados, cada um no seu canto: `"*0.4"` e depois `"*0.3"` é `"*0.12"`, e
`"+2"` e `"*3"` é `"+2*3"`, em qualquer ordem. Sobre um número, o que espera
dá `(número + soma) × produto`, a conta que a `Tag` faz de dois efeitos no
mesmo host: os `mods` de um pai e de um filho mudam o host como duas Tags. Um
valor sem operador interrompe (0.4, `"*0.2"`, 0.5 dá 0.5), e `"=*.3"` descarta o
de cima e começa outro que espera. Um operador cujo operando não é número,
`"+1 soldado"`, sobre nada fica o texto como está, e sobre um valor age como
antes. `Merge.pending(valor)` lê o que espera, `[soma, produto]`.

**O `Field`** (D12a; era `Species` até o D64: "o nome universal pra esse pattern é field";  "Specie é o nosso Variant, é um campo que iterage com
outras instancias da 'especie' dele [...] e pode escrever comportamentos
especiais na combinação"). Todo campo de uma coisa é de um `Field`. A coisa
declara o de cada campo em `"fields"`, e os herdeiros herdam a declaração
e põem a deles por cima:

```json
{ "id": "Thing.bola", "speed": 2, "fields": { "speed": "rapidez", "x": "int" } }
{ "id": "Field.rapidez", "type": "int", "min": 0, "max": 12 }
```

- Um `Field` é uma coisa do conteúdo, herdeira da nativa `Field`: um
  arquivo de JSON é um `Field` novo. A declaração também pode nomear uma
  palavra, um `Field` só com o tipo: `any`, `int`, `float`, `text`, `bool`,
  `list`, `map`, `thing` ou `ref`. O campo que ninguém declara é do `Field` nativo,
  que mescla como sempre.
- O `Field` combina dois valores dele, `combine(base, escrito)`: o do herdeiro
  sobre o do ancestral (e os campos que uma coisa dá a outra no `has`), e o
  de um efeito sobre o cru. E assenta o que o campo lê, `settle(valor)`: o
  número do JSON vira `int` num `int`, e fica entre `min` e `max`. Um script
  ao lado do JSON reescreve os dois, os ganchos do `Field`. Com um `combine`
  próprio, um efeito passa por ele, uma operação depois da outra, no lugar da
  soma e do produto. As camadas de um mod (Mesclar) usam a mescla nativa.
- Existe um objeto por `Field`, guardado até a troca de módulo; os valores
  continuam em `data`, e `attr()` devolve o valor já assentado.
  `coisa.field_of("speed")` diz o `Field` de um campo; `Field.keep(nome,
  field)` entrega um `Field` de um mod ou de um teste.
- **Os `Field` comuns** (D13b, "Stat (um Variable) Box (Um variable com
  min, max, atual e função pra encher e esvaziar)") vêm do módulo da lib, e um
  jogo as nomeia sem escrever nenhuma. O `stat` é um número de uma coisa, um
  `int` de 0 para cima (a AGI de 10), e um `Field` do jogo herda dele:
  `{ "id": "Field.stat.rapidez", "max": 12 }`. O `box` é uma reserva,
  `{ "now": 3, "max": 5 }`: o `now` fica sempre entre o `min` (0 quando não
  diz) e o `max` (sem `max`, sem teto). Um número ou uma operação escrita sobre
  um box vai para o `now`, então um efeito de `"mods": { "vida": "+2" }` o
  enche e `"-1"` o esvazia; um mapa de um herdeiro mescla, e `{ "max": "+2" }`
  o aumenta. Uma coisa enche ou esvazia um box seu com `Box.fill(coisa,
  campo, n)` e `Box.empty(coisa, campo, n)`, que dizem quanto entrou ou saiu.
  Um box que se enche sozinho (D52, "a caça do bioma esvazia o rebanho e o
  rebanho volta") diz quanto volta a cada passo, o `refill`: `{ "now": 6,
  "max": 6, "refill": 1 }`. O passo é o fim de cada turno de uma partida, em
  cada coisa dela; um jogo sem turno dá o passo no tique dele, com
  `Box.refill_all(coisa)` (ou `Box.refill(coisa, campo)`, um só). Nunca passa do
  `max`, e um box sem `refill` não volta; um `refill` que não é número, o boot diz.
- O `FieldValidator` avisa no boot de um campo declarado de um `Field`
  que não existe, de um valor de outro tipo (`"peso": "dez"` num `int`), de
  um `Field` de um tipo que não é nenhuma das palavras, e de um campo que
  termina a cadeia num operador de número sem número embaixo (D49), que se lê
  como texto: fora dos `mods`, e de `Field` que não combina do seu jeito, como
  o `box`.
- Um campo de um `Field` `ref` guarda o id de uma coisa cuja cadeia chega
  ao `of` dela (D12c, sw1:R1): `{ "id": "Field.dado", "type": "ref",
  "of": "dice" }`, e a quadra declara `"dice": "dado"`. Um id que não é coisa
  nenhuma, ou que é coisa de outro tipo, **para o boot**, com a coisa e o campo.
- As marcas de um evento (D12b, "evento é basicamente uma thing de campos")
  se declaram do mesmo jeito, na definição dele: `{ "id": "Event.chegada",
  "fields": { "lado": "text", "y": "int", "bola": "thing" } }`. O boot avisa
  de um `{marca}` do `text` ou de um `Effect.on` que ela não declara; e a
  primeira vez que se envia uma marca que a definição não declara, ou de outra
  espécie, o `Event.make` avisa, uma vez por evento e marca a cada módulo. Um
  evento que não declara nada não é conferido.
- O formato do conteúdo (D14d) são três classes da camada da linguagem, embaixo
  das coisas, porque o `DefManager` lê as camadas das coisas com elas antes de
  existir qualquer coisa, e cada uma faz um trabalho (D65, SPEC 26):
  - o `Id` lê o id em cadeia e não guarda nada: `Id.name_of(id)` e
    `Id.parent_of(id)`, que `Thing.name_of` repete, e `Id.is_absolute(ref)`;
  - o `Merge` é a mescla, que era do `ThingVariant`: `Merge.merge(base, extra)`;
    as operações se registram com `Merge.register`, e os scripts delas moram em
    `language/operators/`. A combinação nativa de um `Field` é essa
    mescla;
  - o `Names` é o índice dos nomes e o escopo, um objeto: cada `DefManager` tem
    o seu, o do jogo é `DefManager.current().names`, e um teste com o seu
    próprio `DefManager` não toca o do jogo.
- O `DefManager` é três peças e uma casca (D66, SPEC 26), como o Python separa
  o que acha e lê o módulo (`importlib`), o MRO e o `sys.modules`:
  - o `DefReader` lê o disco e confere o formato: os scripts dos Defs do jogo,
    os `system/` dos módulos e as coisas, cada uma como foi escrita, com o
    caminho; não monta nada;
  - o `DefLayers` junta as camadas sem tocar o disco: o Def com o seu JSON e
    os overrides por cima, e cada coisa no `KindDef` da sua raiz, com o que
    herda e os patches mesclados;
  - o `DefDatabase` guarda o que ficou pronto e responde (`thing`, `layers`,
    `paths_of`, `get_def`, `errors`); é dono do `Names`. Cada módulo ativado
    faz um banco novo, e quem guardou o de antes lê o de antes;
  - o `DefManager` é o serviço da camada: configura, manda as peças
    trabalharem e repassa as portas ao banco de agora.
- A linguagem é uma camada, a 0.1, na pasta `language/` (D67, SPEC 26): sabe
  como o conteúdo é escrito e não sabe o que é uma coisa. O `Drive`, o disco,
  não nomeia nenhuma classe dela:
  - o `God` inicia a linguagem ao subir (`DefManager.start()`), e o serviço
    entra nos do `Drive` para ouvir a troca de módulo (`Drive.add_manager`);
  - as camadas abaixo do `God` leem `DefManager.current()`; o jogo e as telas
    perguntam ao `God`: `God.things.def("Flow")`, `defs()`, `errors()`,
    `paths_of(nome)`, `names()`, `content(nome)`, `data(nome)`, `layers(nome)`
    e `merge(base, extra)`;
  - os módulos têm a porta `God.modules`: `activate(id)`, `active()`, `list()`
    e `skipped()`. Por baixo é o `Drive`, que continua dono deles;
  - o `Drive` larga um mod quebrado perguntando a cada serviço o que quebrou,
    `broken_by_path()`, sem saber quem responde;
  - o `KindDef` e o `Def` são da linguagem, que é quem monta as tabelas, e um
    jogo pode nomeá-los e estendê-los.

**Dentro, por id (J204).** Uma coisa põe dentro dela cada coisa uma vez, pelo
nome: um herdeiro ou um patch que a nomeia de novo não põe outra, e `birth` e
`Mechanic.birth` são a mesma. O `has` pode ser um mapa, cada coisa com os
campos que a de fora dá a ela, mesclados por cima dos dados dela quando entra:
a fazenda põe `{ "work": { "dc": 12 } }`, a mina `{ "work": { "dc": "+4" } }`
sobre o 10 do `work`, e o `Mechanic.work` fica como estava. Um campo que a de
dentro não tem é aviso no boot (`HasValidator`), menos `listens`,
e `priority`, que a lib lê de toda coisa. O boot para numa lista `on`
de mecânica e no `weights` de eventos, chaves da 0.18 de antes que não dizem mais o que diziam
(`EarsValidator`), e avisa de uma `priority` ou de um lugar no `listens` fora de 0 a 100 e de
um `route` que não é lista de mecânicas. Também é aviso o que não faz
sentido dentro (D17): uma herdeira de `event`, que acontece e passa, ou de
`universe`, a `Match` também, que guarda um jogo e não fica dentro de nada;
um efeito chega por um evento, e uma coisa vai para o universo com
`Universe.put`.

`God.things.create(id)` monta a coisa a partir do script dela, com os dados.
A coisa nunca chama o `God`, que fica numa camada acima dela (D14a): o `God` lhe
entrega o catálogo do módulo no boot, `Thing.catalog`, onde ela acha a linhagem e
monta o que uma Tag traz. `God.things.lineage(id)` continua, pelo catálogo.
As pastas de conteúdo vêm da maior prioridade para a menor, então um mod que
pede o jogo (`"requires"`) e traz um arquivo de mesmo nome toma o lugar do
arquivo do jogo. Só o conteúdo dá script a uma coisa: um script do projeto
fora dele não é de coisa nenhuma, qualquer que seja o nome. O
`ScriptBindingValidator` avisa no boot quando um `<id>.gd` não é do tipo da
coisa.

**Sorteio pela família** (J205). Um sorteio diz o molde, não a lista:
`{ "from": "Event.weather" }` tira uma das coisas da família de `weather`,
as que herdam dele, nunca uma `abstract`, cada uma pelo seu `weight` (1
quando não diz, e a de 0 nunca sai). Um clima, uma arena ou uma carta nova
entra no sorteio só por existir, a de um mod também, sem ninguém editar
lista. `God.things.pick(sorteio, rng)` tira com o rng semeado da partida,
`God.things.family(id)` lista a família, e o `DrawValidator` avisa no boot
de um sorteio de coisa nenhuma.

Um mod de usuário mora em `user://modules/<id>/`, com `module.json` e
`content/`. O script de um mod é código, e roda na máquina de quem instala o
mod, como no Qud.

**O mod quebrado não derruba o jogo** (D29, pf:R25). Um erro do conteúdo que vem
da camada do jogador (`user_modules`, o `user://modules/`) tira só o mod de onde
veio, e o jogo abre sem ele: um mod é a primeira entrada abaixo de um tipo do
conteúdo nessa camada, uma pasta ou um arquivo,
`user://modules/<módulo>/content/things/<mod>/`, a mesma regra para um módulo só
do jogador e para a camada dele por cima de um módulo do jogo. O erro que tem
arquivo (uma coisa que nenhuma Def guarda, uma cadeia errada) leva o mod do
arquivo; o que um validador acha (`Thing '<id>': ...`) leva os mods que
escreveram alguma camada da coisa. Um mod que só quebra sem outro sai na rodada
seguinte, até não sobrar erro de mod. O log diz cada um,
`A mod of the player is left out, <pasta>: <motivo>`, e o jogo lê a lista para
mostrar ao jogador: `God.modules.skipped()`, cada um `{ "path", "reasons" }`. Um
erro no conteúdo do jogo ou de uma lib (`res://`) **ainda para o boot**, como
antes.

O `<id>.png` de um mod de usuário fica numa pasta que o Godot não importa, e o
Godot 4 não carrega imagem que não importou: o `TextureLoader` lê essa imagem
como arquivo, e `God.media.texture(id)` a devolve como devolve a do jogo.

---

## Os nós: a StarThing (StarThings)

Uma Thing é dado e roda em qualquer thread (0.18, 0.19); um nó da Godot vive na
árvore de cena, na thread principal. A **StarThing** é o contrato das coisas
que sabem se montar na prateleira de nós da Godot (D37, tcs:R4: "é papel da lib
disponibilizar as nossas classes correspondentes aos nós godot que os jogos
construidos em d5star precisem"). Como o `Render` do Caves of Qud é um Part, as
partes do nó de uma Thing são StarThings no `has` dela:

```json
{ "id": "Thing.caixote", "mass": 2, "friction": 0.3,
  "has": { "rigid_body": { "bounce": 0.4 }, "circle_shape": { "radius": 3 }, "Mechanic.batida": {} } }
```

```gdscript
var no: Node2D = Thing2D.mount(caixote)        # o nó que o corpo dela responde, com as partes postas
Thing2D.mount(moco, MocoBody.new())            # num nó do jogo, que estende um da prateleira
Thing2D.refresh(no)                            # depois que o jogo mudou um campo: os números de novo
```

**Quem monta é a parte, nunca o `God`** ("god nao pode saber como monta tudo.
ele tem q delegar pra propria StarThing como se montar"). `Thing2D.mount`
pergunta a cada StarThing da Thing, na ordem escrita: a que responde `node()`,
um corpo, dá o nó que a Thing vira (sem corpo, um `Thing2D`); depois cada
`mount(no)` põe a sua peça. Uma StarThing reescreve só os ganchos dela:

| Gancho | O que faz |
|---|---|
| `node()` | o nó que a Thing vira, novo; só um corpo responde, as outras partes `null` |
| `mount(no)` | põe a sua peça no nó: um filho, ou o que ela ajusta no próprio nó |
| `refresh(no)` | ajusta de novo os seus números, depois que um campo mudou |
| `problems()` | o que está escrito errado nela, para o boot (`StarValidator`) |

**O nó guarda a Thing** (`thing`); a Thing nunca sabe o seu nó. A prateleira:

| Nó | da Godot | Quem o dá |
|---|---|---|
| `Thing2D` | Node2D | uma Thing sem corpo; e o lugar do `mount` |
| `RigidThing2D` | RigidBody2D | `rigid_body` |
| `StaticThing2D` | StaticBody2D | `static_body` |
| `AreaThing2D` | Area2D | `area` |
| `CharacterThing2D` | CharacterBody2D | `character_body` |
| `LightThing2D` | PointLight2D | `point_light`, um filho do nó |
| `SpriteThing2D` | Sprite2D | a primeira `skin` da Thing: o desenho inteiro dela, um filho do nó |

As partes do módulo da lib:

| Parte | Campos |
|---|---|
| `StarThing.collider.rigid_body`, `.static_body`, `.area`, `.character_body` | `friction`, `bounce` (o PhysicsMaterial), `mass`, `gravity` (de um corpo rígido) |
| `StarThing.collision_shape.rectangle_shape` | `width`, `height`, `offset` |
| `StarThing.collision_shape.circle_shape` | `radius`, `offset` |
| `StarThing.collision_shape.capsule_shape` | `radius`, `height` (a altura inteira), `offset` |
| `StarThing.skin` | uma imagem, `asset` pintado pela chroma com `colors` (um mapa das chaves, cada uma `"#rrggbb"` ou Color, ou o id de uma paleta), `sheet` (`[colunas, linhas]`), `offset`; ou um desenho em caracteres, `glyph` (um caractere, ou as linhas do desenho) com `colors` e, nas linhas, a `legend` (D40), que não põe nó; e, nos dois, `layer`, `layers` (uma pele de várias camadas) e `hides` (os nomes das Things que ela esconde no desenho) (D41) |
| `StarThing.point_light` | `color` (`"#rrggbb"`), `energy`, `radius` (redonda, do centro à borda), `offset`; uma Thing tem quantas luzes quiser |

- **O número de um corpo** é o dele, escrito na parte ou no lugar que a Thing
  dá a ela no `has`; sem ele, o campo de mesmo nome da Thing, então um efeito
  nela muda a massa; sem nenhum, o nó fica como a Godot o fez. O tamanho de
  uma forma é só dela (o `width` de uma Thing costuma ser outra coisa).
- **Os toques são eventos**, `Event.body_entered` e `Event.body_exited`, que a
  Thing ouve como qualquer evento (`route` de quem enviou), com a Thing do
  outro nó como alvo (`e.target`, `null` quando o outro não guarda Thing). Um
  corpo rígido liga o `contact_monitor`; uma área diz o que entra e sai dela;
  um `StaticThing2D`, a quem a Godot não diz nada, ouve o toque também, com o
  outro como alvo, e uma plataforma sabe quem pisou nela; um
  `CharacterThing2D` se move por `slide()`, que chama o `move_and_slide` e diz
  cada colisor novo e cada um que saiu. Ninguém liga sinal à mão.
- **Uma Thing tem um corpo e quantas formas quiser.** Dois corpos, ou uma forma
  sem tamanho, o boot diz, com a Thing (`StarValidator`).
- **Um nó se monta na thread principal.** Fora dela o `mount` recusa e diz
  por quê; a Thing pode ser jogada noutra thread, e o que ela diz chega à tela
  pelo canal (D34).
- **A pele veste o personagem pela chroma** (D39: "é a logica dos chromas da
  lib recolorindo qualquer textura"). Uma pele de imagem põe um
  `SpriteThing2D`, que o jogo repinta quando as cores mudam,
  `sprite.repaint({ "main": cor })`; uma pele de caractere não põe nó, e um
  jogo que desenha em caracteres, como a grade do Pocket Festival, lê
  `pele.glyph()`: `{ "glyph": "@", "colors": { "main": Color(...) } }`. Um
  desenho de várias linhas (D40) tem uma `legend` do mesmo formato, cuja letra
  em cada célula é a chave da cor dela (um espaço é uma célula vazia), e
  `pele.cells()` dá célula a célula `{ "x", "y", "glyph", "key", "color" }`:

  ```json
  "skin": { "glyph": [" o ", "/|\\", "/ \\"], "legend": [" c ", "bab", "b b"],
            "colors": { "c": "#ffd080", "b": "#3060ff", "a": "#ff3030" } }
  ``` A
  imagem de uma pele é a de um sprite, e a chroma é a dele (veja "As cores dos
  sprites"). O rally se veste assim: a bola e as raquetes são um pixel branco,
  a chave da chroma `giz`, e a bola fica laranja enquanto acelera.
- **Uma Thing se desenha pelo que tem** (D41, sw1:R17: "a thing que desenha
  [...] tem q desenhar todas as things do host conjuntamente"; "é o
  StarThing.draw. Todo host sabe se desenhar recursivamente buscando skins").
  Ninguém media: `StarThing.drawing_of(thing)` desce a Thing, e cada parte
  que acha se desenha numa folha (`Drawing`), como cada uma se monta no nó. O
  Zé não tem nada de seu a desenhar; é desenhado pelo corpo, pelo cabelo e
  pela jaqueta que tem, cada um uma Thing com a sua `skin`, e o que eles têm
  entra do mesmo jeito, árvore abaixo. O que saiu do `has` não é desenhado.

  ```json
  { "id": "Thing.ze", "colors": { "tribo": "#aa2020", "origem": "#c08050" },
    "has": { "skin": {}, "body_male": {}, "dreads": {}, "jacket": {}, "cape": {} } },
  { "id": "Thing.wear.jacket", "has": { "skin": { "asset": "jacket", "layer": 3, "colors": { "main": "tribo" } } } },
  { "id": "Thing.wear.helmet", "has": { "skin": { "asset": "helmet", "layer": 4, "hides": ["hair"] } } },
  { "id": "Thing.wear.cape",   "has": { "skin": { "layers": [ { "asset": "cape_back", "layer": -1 },
                                                               { "asset": "cape", "layer": 5 } ] } } }
  ```

  - **`layer`** diz a ordem: a menor primeiro e, na mesma, quem foi escrito
    primeiro. **`layers`** é uma pele de várias camadas, um mapa para cada,
    com o que ela escreve de `asset`, `glyph`, `legend`, `colors`, `offset`
    e `layer`, e o da pele para o resto: a capa atrás e na frente do corpo.
  - **Uma cor sem `#` é um papel**: a cor que uma Thing acima dá por esse
    nome no `colors` dela, a mais próxima primeiro (`parte.role("tribo")`).
    A parte diz qual chave leva qual papel; quem a tem diz a cor, e um
    scrapper dentro da tribo leva a cor da tribo.
  - **`hides`** são os nomes, como o `is_` os lê, das Things cujo desenho a
    pele esconde: o capacete sabe que esconde o cabelo, e o cabelo não sabe
    de nada e continua no `has`.
  - **Uma Thing com corpo próprio**, um `collider` no `has`, é um nó próprio
    e fica fora do desenho de quem a tem: a pessoa dentro da tribo.
  - **O que a folha dá**: `drawing.texture()`, uma imagem só, guardada pelo
    que mostra, então duas Things iguais dividem a mesma; `drawing.picture()`,
    a `Image`; `drawing.center()`, onde fica o centro dela;
    `drawing.cells()`, as células de um desenho em caracteres, a camada mais
    alta por cima; `drawing.layers()`, o que cada parte pôs.
  - **No nó**, a primeira `skin` da Thing põe um `SpriteThing2D` com o
    desenho inteiro (uma `skin` vazia, `{}`, basta a quem só tem partes), e
    `Thing2D.refresh(no)` o refaz depois que uma parte entrou ou saiu.
  - **Uma parte desenha do seu jeito** pelo gancho `draw(on)`: põe na folha
    um sprite (`on.put_sprite`), uma imagem que ela mesma fez
    (`on.put_image`, com a `key` que diz o que mostra, para ser guardada) ou
    células (`on.put_glyphs`), e esconde outras (`on.hide`). O rally traz o
    `carimbo`, um pixel preto por cima da pele.
  - **Um `glyph` que começa com o símbolo de uma operação do conteúdo** (`/`,
    `+`, `-`, `*`) se escreve em linhas, `["/|\\"]`: sozinho, o conteúdo o lê
    como a operação.
- **Um módulo traz a sua parte** do jeito que a lib traz as dela, o JSON e o
  `<id>.gd`, que estende `StarThing` ou uma das partes, sem mudar a lib: o
  rally traz `segment_shape`, uma `SegmentShape2D` (`extends
  "res://addons/d5star/module/content/things/star/collision_shape.gd"`).

---

## Quem dirige: o Driver (D42)

Quem dirige uma Thing é um `Driver` que ela tem (`has`), um por Thing e nunca
um singleton, então muitas Things são dirigidas ao mesmo tempo: o jogador, os
pilotos, um enxame. Uma vez por quadro, o jogo chama
`Driver.drive(thing, delta)`. O driver monta o comando, cada ação e o seu
valor: um eixo de -1 a 1, um botão segurado ou um toque, que vale uma vez. O
`drive` envia o comando à Thing como `Event.command`, que começa nela e desce
pelo que ela tem, e o devolve. O estado da Thing ouve o evento e vê só o que
aceita: `Driver.only(e.data["actions"], accepts)`. Ninguém de fora escreve na
Thing, e quem muda o que ela faz é o estado, chamando os verbos dela.

```json
{ "id": "Thing.moco", "has": { "teclado": {}, "Mechanic.parado": {} } },
{ "id": "Driver.keys.teclado",
  "actions": { "move": { "axis": ["A", "D"] }, "jump": { "press": ["Space"] }, "sprint": { "hold": ["Shift"] } } },
{ "id": "Mechanic.parado", "listens": ["Event.command"], "accepts": ["move", "jump"] }
```

- **`Driver.keys`** lê as teclas de cada ação do dado. Na primeira vez, ele as
  põe no input map com o nome da ação (um eixo vira `<ação>:-` e `<ação>:+`).
  Se o projeto já tem uma ação com esse nome, vale a do projeto.
- **`Driver.hands`** é o driver simples: guarda o que um teste ou uma
  ferramenta aperta (`press`, `hold`, `release`).
- **Um piloto do jogo** estende `Driver` e escreve `fill(command, host, delta)`.
- **`muted`** no dado do driver: o comando sai vazio, mas o evento ainda vai,
  e o estado ouve que ninguém aperta nada.
- **Trocar quem dirige** é tirar um driver e pôr outro (`remove`, `add`).
- **O custo:** 20 µs por `drive` com um estado ouvindo e 10 µs sem ninguém;
  100 Things dirigidas custam uns 2 ms por quadro.

## A transição do Flow (D53)

Toda troca de cena passa por trás de uma **cobertura** que o `Flow` mantém na
frente de tudo, o HUD também: uma `CanvasLayer` na camada 128 com um
`TextureRect` da tela inteira, que segura o mouse enquanto cobre. A
`Transition` da troca fecha a cobertura, a cena troca num quadro do processo,
nunca dentro do passo de física que pediu (um `go()` de um `body_entered` já
derrubou um jogo exportado), e a `Transition` abre a cobertura na cena nova. O
jogo começa com a cobertura fechada, e a primeira cena abre saindo dela. O que
uma cena quer levar para a outra ela guarda sozinha, num Record do `The`
(`_on_exit`), nunca no `Flow`.

```json
{ "id": "Flow.rally_flow", "entry": "abertura", "transition": "fade",
  "steps": [
    { "id": "abertura", "scene_file": "abertura",
      "transitions": { "play": { "to": "quadra", "with": "curtain" } } },
    { "id": "quadra", "scene_file": "quadra", "transitions": { "quit": "$exit" } }
  ] }
```

- **`"transition"`** do fluxo: a de todas as trocas dele. Sem ela, o `fade`.
- **Uma saída** é `"won": "map"`, como antes, ou `{ "to": "map", "with": "eye" }`,
  que pede a sua.
- Um `go()` que chega no meio de uma troca é ignorado: a cena que pediu já está
  saindo.

**As da lib** (`module/content/things/transition/`), só dados, todas desenhadas
por um shader só, `cover.gdshader`:

| Nome | O que faz |
|---|---|
| `cut` | troca seca, sem tempo |
| `fade` | a cor entra por inteiro (0,25 s): a padrão |
| `curtain` | a cortina de palco, das duas laterais para o meio |
| `eye` | o olho que fecha e abre, uma elipse achatada |
| `iris` | o círculo que fecha no centro |
| `wipe` | a cor varre a tela de um lado |
| `clock_wipe` | o ponteiro varre a tela em volta do centro |
| `dissolve` | a tela some em células, numa ordem fixa |

**Os campos de uma `Transition`:** `mask` (`none`, `linear`, `radial`,
`split`, `angle`, `pattern`, `noise`, `image`, `slide`), `direction` (`left`,
`right`, `up`, `down`, `x`, `y` ou um ângulo em graus), `center` e `aspect` (do
`radial` e do `angle`), `color`, `texture` (uma imagem do módulo para o
desenho da cobertura), `edge` (a borda macia, de 0 a 1), `count` (as listras do
`pattern`), `cells` (as células do `noise`), `close`, `open` e `hold` (segundos
para fechar, para abrir e fechada entre os dois) e `curve` (`linear`, `in`,
`out`, `in_out`). O `TransitionValidator` avisa no boot de um campo que não é
nenhum destes, e de um fluxo que pede uma transição que não existe.

**Uma do módulo:** só dados, como as da lib. Com `"mask": "image"`, a cobertura
segue o cinza da imagem `<nome>.png` da própria Transition, o preto primeiro.
A que se move de um jeito que o dado não diz escreve `<nome>.gd`, estende
`Transition` e sobrescreve `close(cover)` e `open(cover)` (os seus
`OPEN_HOOKS`), que retornam quando o movimento termina. As ferramentas são
`dress(cover)` e `move(cover, para, segundos)`. O rally traz as duas:
`Transition.telao` com script e `Transition.degrade` com imagem.

## O diálogo (D54)

Um `Dialog` é o roteiro de uma conversa e o ponto onde ela está. Cada página
de `pages` tem as falas que diz (`says`) e, depois da última, as escolhas
(`choices`). Uma escolha vira a página (`goto`) ou devolve um ato (`do`) que
quem segura a conversa executa: a lib não sabe o que é `"shop"` ou
`"quest_start:ferro"`. Com `goto` e `do` juntos, ela faz os dois e a conversa
segue. Sem `goto`, o ato fecha a conversa, a menos que a escolha fique na
página (`"stay": true`).

```json
{ "id": "Dialog.ferreiro",
  "greeting": [ { "pt": "Bom dia!" }, { "pt": "Fala, freguês." } ],
  "first": [ { "page": "obrigado", "when": ["ferro_entregue"] },
             { "page": "lembrete", "when": ["ferro_aceito"] }, "start" ],
  "pages": {
    "start": { "says": [ { "who": "ferreiro", "text": { "pt": "Sem ferro eu não forjo." } } ],
      "choices": [
        { "text": { "pt": "Eu acho ferro" }, "do": "quest_start:ferro", "goto": "combinado" },
        { "text": { "pt": "Quem é você?" }, "goto": "quem", "once": true },
        { "text": { "pt": "Tchau" }, "do": "close" } ] },
    "lembrete": { "says": [ { "pt": "E o ferro?" } ],
      "choices": [
        { "text": { "pt": "Tá aqui" }, "when": ["tem_ferro"], "do": "quest_finish:ferro", "goto": "obrigado" },
        { "text": { "pt": "Ainda não" }, "unless": ["tem_ferro"], "do": "close" } ] } } }
```

- **`first`**: a página onde a conversa abre, ou uma lista em que vale a
  primeira entrada cujos fatos valem.
- **`when`** e **`unless`**: os fatos que precisam valer todos, e os que não
  podem valer nenhum, numa escolha ou numa entrada de `first`. Os fatos são
  palavras que quem segura a conversa passa a `use(fatos)`, montadas do estado
  do jogo (os Records, as quests). O diálogo não lê nada além delas.
- **`once`**: a escolha é oferecida até ser tomada uma vez. O diálogo guarda o
  que foi tomado no próprio dado, `used`, que se salva como o de qualquer Thing.
- **`who`**: quem diz a fala escrita `{ "who": ..., "text": ... }`. Uma fala
  simples é do próprio diálogo.
- **`greeting`**: o que ele diz com a conversa fechada. Uma lista é uma fala
  sorteada pela semente que o jogo dá: `greeting(seed)`.

**Os verbos:** `use(fatos)` abre a conversa, passa para a próxima fala ou
escolhe, e devolve o ato (`"close"` quando a conversa acaba sem mais nada; `""`
enquanto ela segue). `step(by)` move a escolha marcada, dando a volta. `close()`
fecha. **As leituras:** `says()` (a fala de agora, ainda nas suas línguas),
`who()`, `choices()` (só as oferecidas), `choosing()`, `page_name`, `open`. As
falas ficam como o jogo as escreve: ele as traduz (`Lang.text`), preenche as
marcas (`{nome}`) e desenha a conversa. O `DialogValidator` avisa no boot de
uma página de `first` ou de um `goto` que não existe, de uma página sem falas e
sem escolhas, de uma escolha sem `goto` e sem `do`, e de um `when` que não é
lista. O rally traz o `Dialog.juiz`, um menu, e o `Dialog.gandula`, uma quest.

## As cores dos sprites: chroma e paleta

A lib serve a jogos que recolorem os sprites de jeitos diferentes: um com um tom
só, outro com quatro, outro com oito para um artista dedicado, com nomes como
`main`, `mid` e `hi` num jogo e `foreground` e `background` noutro. Por isso a
lib não sabe nenhuma cor: o jogo diz quais são, como dado (J141).

- Uma **chroma** diz com que cores-chave um jogo desenha os seus sprites:
  quantas, o nome de cada uma e o RGB.
- Pintar troca cada chave pela cor do nome dela. O pixel que não é chave fica
  como foi desenhado.
- Uma **paleta** é uma lista de cores com nome.
  - Uma chroma que aponta para uma paleta só aceita as cores dela, o jeito do
    Caves of Qud. Uma cor fora dela sai como erro no log, e pinta mesmo assim.
  - Uma chroma pode tirar as suas chaves de uma paleta. Pintar com outra paleta
    troca as chaves pela posição, como o modo indexed do Aseprite.
- O sprite diz qual chroma usa num campo `chroma`, dele ou de quem ele herda.
  Sem esse campo, vale a chroma do jogo, a que o `d5star.json` nomeia. Um jogo
  sem chroma pinta a imagem como foi desenhada.

```json
{ "id": "Chroma.two_tone", "keys": { "main": "#ffffff", "second": "#808080" } }
{ "id": "Chroma.qud", "keys": { "foreground": "#000000", "detail": "#ffffff" }, "palette": "qud_colors" }
{ "id": "Chroma.nes", "keys": "nes_day" }
{ "id": "Palette.nes_day", "colors": { "sky": "#5c94fc", "brick": "#c84c0c" } }
```

```gdscript
God.media.paint("star", { "main": cor, "second": cor })   # a textura, guardada até o módulo mudar
God.media.paint("mario", "nes_night")                       # as cores de outra paleta, pela posição
God.media.painted("star", { "main": cor })                  # a imagem, nova, para montar com outras
God.media.chroma_of("star")                                 # a chroma do sprite, ou null
```

A chroma e a paleta são coisas do jogo, no tipo que ele quiser (`chroma` e
`palette` acima). Cada uma nasce da classe da lib, `Chroma` ou `Palette`, ou do
`<id>.gd` de um módulo que a estende: um mod que traz `two_tone.gd` com
`extends Chroma` pinta do jeito dele, reescrevendo `paint`. Um mod troca a chroma
do jogo trazendo uma de mesmo id. Qualquer outra chave da chroma é do jogo, como
uma cor de contorno que só ele lê.

Por ora a lib pinta na CPU, uma vez por sprite e cores, e guarda o resultado. A
API já serve para um shader, que pode vir quando um jogo recolorir a cada quadro.

---

## Referências: um id que não aponta para nada

Um jogo nomeia coisas pelo id em toda parte: o elemento de um mutante, os
biomas onde ele vive, o regime de uma origem política. A lib não sabe quais
campos de um jogo guardam ids, então o jogo diz, como dado, numa coisa do tipo
`ref` para cada tipo dele, com o id do tipo de que fala:

```json
{ "id": "Ref.mutant", "fields": {
    "element": "Element",
    "habitat[]": "Biome",
    "stats{}": "Stat",
    "res": { "def": "Element", "also": ["luxury"] } } }
{ "id": "Ref.bot", "fields": { "plays[]": "class" } }
```

- O alvo de um campo se escreve como o tipo se chama (D71): `"Biome"`,
  `"MapTemplate"`, um Def de dados pelo nome dele (`"rules"`), ou `"class"`.
  Nada converte o alvo: `"biome"` **para o boot** e diz
  `ref 'Mutant': habitat[] writes 'biome': write 'Biome' (D71)`.
- O nome da declaração é o do arquivo do tipo: `Ref.map_template` fala de
  `MapTemplate`, como `map_template.gd` é `MapTemplate` (D70). `Ref.MapTemplate`
  pararia o boot, porque tem maiúscula depois da primeira palavra.
- A declaração fica fora dos nomes das coisas (D22, sw1:R11): o nome dela é o
  do tipo de que fala, e nunca toma o de uma coisa. `Ref.hexel` vive ao lado de
  `Hexel.hexel`, o catálogo nunca faz uma declaração, e
  `God.things.create("hexel")` acha a coisa.
- Um caminho desce pelas chaves de um dicionário, `battle.hit.stat`. `[]` lê
  cada item de uma lista, `{}` cada chave de um dicionário, e `*` cada valor:
  `battle.*.stat`, `marks.*`, `start.*{}`.
- Um campo que não está lá, ou que tem `""` ou `null`, não nomeia nada.
  Qualquer outro valor tem que ser o id de uma coisa do tipo que o campo nomeia,
  um dos nomes do `also`, ou, com `class`, um `class_name` do projeto.
- A cada troca de módulo, o `RefsValidator` confere tudo. Um id que não
  aponta para nada **para o boot** (D12c, sw1:R1), como uma coisa sem Def: o
  `Game` mostra a tela de erro com a lista, e o log diz
  `[CrossRef] Thing 'metallic' (Mutant): element 'scrapp' is no Element`.
  Só avisam, sem parar, a declaração de um tipo que não existe, o campo que
  nomeia um tipo sem coisas, e o campo declarado que nenhuma coisa tem, quase
  sempre um erro na própria declaração (`unfilled(fields)`).
- Um validador diz o que para o boot em `stops(hub)`, além do que avisa em
  `validate(hub)`; `God.boot_errors()` junta isso às coisas sem Def.
- Os validadores são do `God` (D14c): um validador lê o `ThingHub`, então mora na
  camada dele, em `globals/god/validator/validators/`, e o `ThingHub` os roda a
  cada troca de módulo (`God.things.validate()`). O `Drive` só lê a pasta
  (`Drive.scripts_of("validators")`) e não sabe o que eles são.
- Um `KindDef` confere as coisas dele. Um Def que guarda dados, como as regras
  de um jogo, se confere reescrevendo `issues(fields)`: `Refs.check` sobre os
  dados, e as regras que só ele conhece.
- Um mod traz as declarações dos tipos dele, e troca a de um tipo do jogo
  trazendo uma de mesmo id, como troca qualquer coisa.

---

## Threads: o conteúdo compilado

A lib roda um jogo em mais de uma thread (D28, D33, D34, pf:R22): um compositor
que escreve a música numa thread enquanto o palco roda na principal, duas
partidas simuladas ao mesmo tempo. São três regras, como o Python guarda o
`__mro__` na classe quando ela nasce, o RimWorld resolve os Defs na carga e o
Caves of Qud conversa entre a thread do jogo e a da tela por uma fila.

**1. O conteúdo é compilado no boot e depois só se lê (D28).** Quando o módulo
ativa, depois da validação, o catálogo compila tudo o que sai do conteúdo
(`ThingCatalog.compile`): cada tipo resolvido, o molde de cada coisa, as
linhagens, a definição de cada evento, os `Field` e os nomes. Cada tabela é
uma `Kept`: fechada depois do boot, ninguém a escreve de novo, então montar uma
coisa (`God.things.create`), perguntar o que ela é (`is_`), ler um campo
(`attr`) e mandar um evento (`send`) funcionam em qualquer thread, sem tranca.
Um id que nenhum módulo escreveu (um fato antigo como `pain`, um nome
perguntado ao `is_` que não existe) é calculado uma vez e vai para uma tabela
à parte, pequena, com tranca.

- **A definição de um evento é congelada.** Ela é uma coisa só, dividida por
  todas as vezes em que o evento acontece, em todas as threads: `add` e
  `remove` nela são recusados e dizem por quê ("is the definition of an
  event"). As mecânicas dela não guardam estado de um evento.
- **Mudar o que é conhecido é da thread principal**, sem outra thread entre as
  coisas: `God.things.register_type`, `load_types` e `Field.keep` compilam
  de novo, e trocar de módulo também.
- O boot paga a conta: o molde de cada coisa nasce ali, e não na primeira vez
  em que alguém a monta. Um script de coisa cujo `_init` faz algo além de
  preparar a própria coisa passa a fazê-lo no boot.

**2. O que muda numa árvore só invalida aquela árvore (D33).** Um `add` ou um
`remove` marca "a recalcular" a coisa mexida e o que está abaixo dela: a união
das Tags (`effect()`) e o universo de uma mecânica. Não existe mais o
`Effect.epoch`, um número global que qualquer `add` movia para o jogo inteiro.
Uma árvore é uma ilha: uma partida, um universo, uma composição.

Para o cache do jogo, cada coisa conta o que entrou e saiu: `changes` soma um
na coisa que ganhou ou perdeu uma coisa, uma Tag ou um Effect, e em cada host
acima dela, até o topo. Uma conta cara que o jogo guarda (os hexels que uma
tribo serve, o preço de um kit) vale enquanto o `changes` de quem ela olha é o
mesmo: `partida.changes` para a partida inteira, `tribo.changes` para o que
está na tribo. O par `[proper_name, changes]` diz "esta coisa, nesta
composição". Ele conta **quem entrou e saiu, não o que um campo guarda**: um
`data["vida"] = 3` não soma nada (a porta única dos campos é o D35), e a conta
recomeça do zero numa partida carregada.

**3. O canal entrega na thread principal (D34).** Dentro da árvore, um evento
continua como sempre foi, em qualquer thread: na hora, em ordem, com resposta
(quem manda lê o `held` e as marcas na volta). O que sai das coisas, as orelhas
de um `Channel`, o `on_event` e a telemetria, é de uma tela, um log, um teste,
e uma tela não pode ser chamada na thread de um compositor. Então um evento
mandado numa thread à parte é postado, e a thread principal entrega o que foi
postado, na ordem em que foi mandado, em `Channel.flush()`, que o `God` chama a
cada frame; um teste ou uma ferramenta sem frames chama o `flush` quando a
thread termina. Mandado da principal, o evento é ouvido na hora, como antes.
Um canal fechado numa thread à parte (o do universo que morre lá) fecha no
`flush`. Uma thread não posta nada quando ninguém ouve. Abra o canal, assine e
ponha a telemetria na thread principal.

**O que continua do jogo:** uma mesma árvore de coisas é jogada por uma thread
de cada vez. Quem ouve um canal e lê as coisas de uma árvore que outra thread
está jogando lê por conta própria: copie o que precisa nas marcas do evento. O
`God.media`, o `God.saves` e a carga de módulos são da thread principal.

A prova é `tests/test_threads.gd`: uma partida numa thread é a partida guardada,
e seis de uma vez, com o módulo recém-lido, também (`stress` na linha de
comando joga cinquenta rodadas). Uma corrida não falha toda vez: sem a
compilação, o estresse morria com um objeto já liberado.

---

## ⚠️ Nomes reservados

GDScript **não tem namespace**. Todo `class_name` da lib ocupa o registro
global do projeto inteiro. Um jogo que declarar qualquer um destes 97 nomes
colide com a engine:

```
AddOperator             AncestorValidator       AreaThing2D             Asset
AssetManager            Box                     Channel                 CharacterThing2D
Chroma                  ClassRefValidator       Codex                   D5
D5Hub                   D5Manager               Def                     DefDatabase
DefLayers               DefManager              DefReader               Dialog
DialogValidator         Dice                    Directories             DirectoriesParser
DivideOperator          DrawValidator           Drawing                 Driver
EarsValidator           Effect                  EffectValidator         Event
Field                   FieldValidator          Flow                    Game
HasValidator            HookValidator           Id                      JsonLoader
Kept                    KindDef                 Lang                    LightThing2D
Loader                  Match                   Mechanic                MediaHub
Menu                    Merge                   ModuleHub               ModuleInfo
ModuleManager           MultiplyOperator        Names                   NamesValidator
Overlay                 Palette                 Parser                  ParserManager
PathManager             Record                  Refs                    RefsValidator
ResourceManager         RigidThing2D            RuleHub                 RulesParser
SaveHub                 SceneFlow               SceneLoader             ScriptBindingValidator
ScriptLoader            SeedRng                 ShaderLoader            SoundLoader
SpriteThing2D           StarThing               StarValidator           StaticThing2D
SubtractOperator        Tag                     TextureLoader           Thing
Thing2D                 ThingAssembler          ThingCatalog            ThingHub
ThingOperator           Transition              TransitionValidator     Type
Universe                Validator               View                    ViewHost
World
```

Os nomes `__x__` de uma coisa (`__name__`, `__qualname__`, `__base__`,
`__mro__`, `__module__`) são do motor (D60): um script de jogo os lê, nunca os
declara, e o conteúdo nunca os escreve. As três famílias não se misturam: `_x`
é da Godot e do privado, `x_` são os verbos da coisa (`is_`, `has_`), `__x__`
são os fatos que o motor escreve.

Três nomes já foram cedidos aos jogos de propósito, porque eram genéricos
demais para uma lib compartilhada:

| Era | Virou | Motivo |
|---|---|---|
| `Manager` | `D5Manager` | "manager" é substantivo central de jogos de gestão |
| `Selection` | `Record` | libera escalação / seleção. Passou por `Slate` na v0.1.0; renomeado na v0.2.0 porque "Slate" era evocativo mas não descrevia o padrão — a classe é um Memento tipado, e "snapshot" é a palavra que a própria classe usa pra se descrever |
| `Rules` | `Codex` | libera regras de liga |

---

## Invariantes de layout

A lib se auto-localiza a partir de dois arquivos. Se você mover **estes**,
ajuste o número de `get_base_dir()`:

| Arquivo | Posição esperada | Deriva |
|---|---|---|
| `globals/drive/drive.gd` | `<raiz>/globals/drive/` | raiz da engine |
| `plugin/d5star_plugin.gd` | `<raiz>/plugin/` | raiz do addon |

Uma exceção: `game/game.tscn` referencia seu script por `uid://` (autoritativo,
viaja com o addon) e, como fallback textual, pelo caminho canônico
`res://addons/d5star/`. Cenas não computam caminhos — por isso a lib precisa
ficar exatamente em `res://addons/d5star/`, que é também o que o `plugin.cfg`
exige.

Todo o resto dos caminhos internos vem do `engine.json`.

---

## A demo: a lib roda sem jogo

A D5Star Demo é um projeto Godot em volta da lib, para que ela rode e se teste sem jogo nenhum (T3). Ela é gerada,
nunca escrita à mão:

```bash
python tools/host.py                                           # monta (ou remonta) a demo
python tools/host.py --play                                    # abre com tela: a partida que joga sozinha
python tools/host.py --play rally_turbo                        # o mesmo, com o mod
python tools/host.py --run res://addons/d5star/tests/run.tscn         # as suítes da lib
python tools/host.py --run res://addons/d5star/tests/run.tscn only=merge   # só as suítes com "merge" no nome
python tools/host.py --run res://addons/d5star/tests/bench.tscn       # o tempo de uma partida, contra o guardado
```

- A pasta é `Gaming/k3n/D5StarDemo` (outra com `--dir`): um `project.godot`, um `d5star.json` e a lib montada em
  `addons/d5star` por uma junção, exatamente onde um jogo a monta. Os autoloads vêm da lista do plugin.
- O jogo da demo mora na lib, em `tests/game/`, atrás de um `.gdignore`: um jogo que monta a lib nunca o vê, nem no
  editor nem na build. Por isso nada em `tests/` declara `class_name`: a pasta ignorada não entra no registro.
- O módulo `rally` é um jogo de raquete e bola, máquina contra máquina, em turnos fixos e sem a física do Godot, que
  passa pelas nativas e pelas coisas comuns: a `Match` (a quadra, a semente, a fase `Event.tick`), as `Thing` (a bola e as
  raquetes), as `Mechanic` (o voo, a máquina, o placar), os `Event` (a chegada, a rebatida, o ponto), o `Dice` (o
  d5\* de cada rebatida; a esticada é o teste em dois passos: alcançar a bola e, depois, o quanto a `power` a entorta), o `Box`
  (os pontos e o fôlego, `stamina`, que a esticada esvazia e cada turno enche de novo pelo `refill`) e o `Effect`
  (`Effect.embalo`, a bola mais rápida depois de um ponto, que acaba sozinho). O saque sai de um sorteio pela
  família `Event.saque`.
- O mod `rally_turbo` pede o `rally` e muda os números dele por mescla (`"speed": "+1"`, `"size": "-2"`), e traz um
  saque a mais, que entra no sorteio só por existir.
- A cena da quadra fica no módulo `rally`, em `scene/quadra/`, e o `rally_turbo` joga nela sem ter uma (D15).
- O placar vem de uma lib de teste (D4): `tests/lib/` traz o módulo `placar`, a demo a monta em `addons/placar`
  com uma segunda junção, e o `rally` a pede com `"requires": ["placar"]`.
- As suítes (T16) vieram do Scrap Tribes e rodam no `tests/run.tscn`: `test_rally` (cada módulo boota como um
  jogo, a mesma semente dá o mesmo placar), `test_modules`, `test_merge`, `test_defs` (só o que a 0.18.0
  mantém), `test_mod` (o `rally_turbo` e um mod de usuário escrito em `user://`), `test_layers` (T17, D14),
  `test_save` (a língua e os arquivos do jogador, D14b e D14e) e `test_guide` (T20a: a lib não escreve nenhum nome
  que o guia da 0.18 diz que saiu, e toda chave que o boot recusa está no guia).
- **As camadas** (T17, D14, D67), da spec do autor: 0.0 o disco, `Drive` e `Log` (com `util/` e `resources/`), 0.1 a
  linguagem (`language/`), 0.2 o objeto, a Thing e o canal, 0.3 `God`, 0.4 `The` e `I18n`, e acima de todas as telas,
  o boot e o plugin; 1.5, o módulo da lib.
  Nenhum arquivo usa uma classe ou um autoload de uma camada acima da sua: o `above` de `tests/layers.json`
  ficou vazio no D14, e uma chamada nova para cima é vermelho. O que desceu ou subiu para isso:
  - a Thing acha a linhagem no catálogo que o `God` lhe entrega no boot, `Thing.catalog` (D14a);
  - o texto na língua de agora é do `Lang`, embaixo, e o `I18n` escolhe, avisa e guarda a língua (D14b);
  - os validadores são do `God`, e `God.boot_errors()` diz o que para o boot (D14c);
  - o id em cadeia, a mescla com os operadores e o índice dos nomes são o formato do conteúdo, `Id`, `Merge` e `Names`, embaixo das coisas (D14d, D65);
  - **só o `Drive` toca o disco** (D14e): os saves do `God` leem e escrevem os arquivos do jogador por
    `Drive.read_json`, `write_json`, `has_file` e `remove_file`, e um `FileAccess`, `DirAccess`,
    `ResourceLoader` ou `load(` fora do `Drive` e de `resources/` é vermelho. A parte do `The` num save é o
    quadro (`board`), sem procurar nós da árvore.
- **O rally vai na frente:** uma feature que muda o que um jogo usa muda o `rally` para usá-la, no mesmo branch.
- `tests/match.json` guarda o placar de cada módulo em cada semente; `record` na linha de comando o escreve
  de novo, quando uma mudança de regra muda a partida de propósito.
- A medida de tempo (T18), `tests/bench.tscn`: 20.000 turnos do `rally` sem tela (74.230 eventos), a mediana de
  5 rodadas contra a guardada em `tests/bench.json` (3.106 ms na 0.17.14, no PC do autor; era 1.961 na 0.17.2
  e 2.727 na 0.17.11). Mais de 1,25 vez mais
  lenta é vermelho. O tempo é da máquina: `record` guarda de novo, e uma partida que mudou de propósito também.
