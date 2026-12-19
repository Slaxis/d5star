# D5Star · a spec do autor e as decisões

*O doc de decisões da lib (T22, 2026-12-13: o nome deixou de levar a versão). Começou como a spec da 0.18.0; cada
release seguinte acrescenta a sua seção, e os números das seções não mudam, porque o roadmap os cita.*

*2026-12-03. A seção 1 é do autor, palavra por palavra. As seções 2 a 6 são a leitura da cabeça do workspace
sobre o código da 0.17.1 (`57d0103`) e sobre os dois jogos; nada delas foi construído. [P] marca proposta.*

## 1. A spec [D]

> Eu cheguei a seguinte visão de arquitetura. Primeiro nossas camadas:
>
>     (-2) Sistema Operacional
>     (-1) Godot Engine 4.*
>     ( 0) D5Star Core
>         (0.0) Drive | Log
>         (0.1) Radio <- Thing
>         (0.2) God
>         (0.3) The | i18n
>     ( 1) D5Star Framework
>         (1.*) ABC Things: Thing, Specie, Mechanic, Event
>         (1.inf) Common Shared Things: World (Table), etc.
>     ( 2) D5 Star Addons - Niche Things
>         (2.*) H3x4x, Sw4rm, etc.
>     ( 3) D5 Star Games + Modules
>         (3.*) Pocket Festival, Scrap Tribes, Sugar Loaf, etc.
>
> o nosso recursos mais low level são o Drive e seus serviços e o log. isolam o sistema operacional log global. Ai
> aqui eu tenho uma dúvida de como ta a implementação e da melhor pratica. Radio é o sistema de criar canais de
> comunicação universal. Thing é quem vai comunicar. Então vou deixar elas no mesmo nível mas entendo que Thing
> depende de Radio pra comunicar.
>
> ai nessa parte eu já começo a divergir da implementação de 0.17. as things hoje tem a comunicação local com suas
> things e a comunicação global. mas ai elas tem um comunicador dentro delas. isso é completamente desnecessário. o
> canal "privado" pode ser um canal no radio cujo nome é thing.something. é o próprio nome da thing o canal privado
> da thing, então falar com o ancestor é falar pelo canal dele. então o ancestor manda msg pro seu canal e suas
> subthings monitoram o canal dele. o framework cria o canal dinamicamente quando monta os caras (God). Então isso
> ai já vai reduzir um peso das things e todo mundo vai ter um canal no radio. E isso muda um segundo fato
> importante.
>
> ninguém acopla direto, ninguém conhece ninguém. todo comportamento é um envio de evento no radio e uma resposta a
> evento no radio. radio publico ou radio privado. como as things conhecem seu ancestor, elas conseguem se acoplar
> nesse radio ao entrarem no jogo e ler / enviar ai. as things "principais" vao se comunicar com as outras things
> pelos canais públicos, que podem ser tantos o quanto necessários pro jogo.
>
> ai isso me da a ideia de uma abstração. um _on_received(Event :e) em todas as things, que loga os eventos
> recebidos por aquela thing e um outro método genérico que é oq a thing faz. e quem deveria obrigatoriamente
> sobreescrever? Mechanic, que é a thing que faz algo.
>
> Ai essa linha de raciocínio me levou para. Eu to programando uma espécie de "python". os meus .py na verdade são
> jsons, eu escreveo esse json de um jeito que eu crio "objetos de primeira classe" - things. Só que as minhas
> things tem comportamentos prototípicos que nem objetos python, que vc pode passar por ex funções como parâmetro
> de outras funções, então tudo é "passável".
>
> Então a Thing garante essa universalidade de comportamentos pro nosso bloco básico. Dai do bloco básico eu vejo
> emergir 3 espécies principais.
> (1) "Specie" (que é um nome temporário ate a gente bater o martelo) que é o ThingVariant. O ThingVariant é nosso
> Variant que é nosso "atributo genérico". pode ser um thing.specie.stat, que é um objeto representando AGI=10 de
> um boneco num jogo. e stat pode ter operadores definidos pra decidir comportamentos. Será que é necessário ter um
> atributo de thing que não seja um Specie? eu acho melhor que todos sejam Specie (nosso Variant). Entao esse cara é
> o "atributo" das nossas classes "thing". é quando a thing tem q ter memoria de estado de um campo (outro nome que
> eu pensei foi "Field", mas achei thing.Field muito sem graça. Variable, Specie, Symbol, Field foram nomes que eu
> cogitei.
> dai como tudo é comunicação em radio, o Event é nosso pack de data. imagino que um Event seja composto de algumas
> Species, já que são os campos q serão transitados.
> e Mechanic é o análogo a Função do python. E ai temos todos os elementos de construção de classe - atributos
> (Species) Classes (Things ou Events) funções (Mechanics). e ai esses caras formam o lego pra construir tudo.
> Acima dessa camada eu chamei de Common Shared Things, que são things escritas usando as base things que serviriam
> para vários jogos. Ex Stat (um Variable) Box (Um variable com min, max, atual e função pra encher e esvaziar).
> Enfim, things que constroem outras things comuns pra todos os games.
> Acima dessa camada os add-ons seriam things especializadas pra tipos de game. Não seriam universais como do
> framework mas poderiam produzir múltiplos games.
> E ai na ultima camada os jogos modularizáveis e completamente moddaveis com os usuários podendo criar things e etc
> na pasta pessoal deles e o conteúdo ser acrescentado de maneira natural ao game - cada jogo construído com D5Star
> é um sandbox pro player que pagou pelo jogo.

## 2. O que existe hoje, ao lado da spec

### 2.1 As camadas

| Spec | Hoje (0.17.1) | Diferença |
|---|---|---|
| 0.0 Drive, Log | `Log` não chama ninguém. `Drive` chama só o `Log` (4 vezes). | Já é assim. **A dúvida do autor:** o `Drive` não é o único que toca o sistema: o `SaveHub` (do `God`) abre arquivo direto em 11 pontos (save, hall, settings), o `Radio` de hoje faz `load()` de som, e o `game.gd` lê a linha de comando. A prática é o `Log` embaixo de tudo, sem depender de nada, e o disco só pelo `Drive`: falta levar a escrita em `user://` para um serviço do `Drive`. |
| 0.1 Radio ← Thing | **`Radio` hoje é o tocador de música e efeitos** (`globals/radio.gd`, 118 linhas). Nenhum dos dois jogos o chama. O sistema de canais são três peças: a classe `Bus`, o autoload `Air` (o canal do mundo) e o `mind` de cada Thing. | O nome `Radio` está ocupado por outra coisa, que ninguém usa. E a Thing hoje depende **de cima**: `thing.gd` chama `God.things` (linhagem, bloqueio) e `I18n`; `event.gd` chama `God`, `I18n` e `Air`; `effect.gd` e `table.gd` chamam `God.things.create`. |
| 0.2 God | `God` monta as Things: `ThingHub` → `ThingCatalog` → `ThingAssembler`. | Já é quem monta; passa a criar o canal. |
| 0.3 The, i18n | `The` chama `God`. `I18n` não chama ninguém. | Já é assim. O `The.snapshot()` ainda lê nós do grupo `things`, de quando uma Thing era um Node: é resto. |
| 1.* Thing, Species, Mechanic, Event | Nativas: `thing`, `mechanic`, `event`, `effect`, `dice`, `table`, `view`. | **A Species não existe.** O nome `ThingVariant` existe e é outra coisa: a mescla de dados com operadores (`"+1"` sobre 2 é 3). |
| 1.inf Common Shared Things | `Table`, `Dice` e `Effect` são classes da lib, registradas por caminho no `engine.json`. `Stat` e `Box` vivem no Scrap Tribes. | A lib não tem conteúdo próprio (JSON): só scripts. Para trazer Things comuns ela precisa de um módulo dela, o que é o pedido `w4v3s:R1` (D4). |
| fora da lista | `scene/` (Flow, View, Menu, Overlay, World, ViewHost), `media/` (Chroma, Palette), `resources/` (Def, KindDef, Codex, Record), `D5`. | A spec não diz em que camada ficam. |

### 2.2 A comunicação

Hoje uma Thing fala por quatro caminhos, com dois verbos:

| Caminho | Verbo | Quem ouve | Onde mora |
|---|---|---|---|
| o pensamento | `think(id, marks)` | toda mecânica da Thing, em `_on_thought`, por prioridade | o `mind`, um `Bus` dentro da Thing, criado na primeira leitura (toda Thing com mecânica tem um) |
| o fato sobre alguém | `manifest(id, marks, about)`, 1º passo | as mecânicas do alvo que dizem `hears`, em `_on_event`; podem mudar as marcas ou segurar (`e.hold()`) | um laço direto sobre `about.mechanics`, sem canal |
| a definição do evento | 2º passo | o `effect` e as `mechanics` da Thing `event.<id>` do conteúdo | `Event._land` |
| o fato no espaço | 3º passo | as mecânicas que dizem `watches`, e quem assinou | `thing.channel`, um `Bus` que a `Table` dá a quem está nela; sem canal, o `Air` |

Isso cabe no desenho da spec sem perder nada:

- o `mind` vira **o canal privado da Thing no Radio**, pelo nome dela;
- o `hears` vira **ouvir o canal privado do hospedeiro** (o 1º passo passa a ser um envio nesse canal);
- o `watches` vira **ouvir um canal público pelo nome**, e deixa de ser um só por Thing;
- a ordem (alvo → definição → espaço), a prioridade e o `hold()` ficam como estão. É o que mantém as partidas iguais.

### 2.3 Os atributos

Hoje o estado de uma Thing é `data`, um dicionário com o JSON mesclado. Lê-se de dois jeitos: `attribute(key)`,
que passa os efeitos por cima, ou `data[key]` cru. Três peças separadas fazem o que a Species faria numa só:

1. **`ThingVariant` + `ThingOperator`:** os operadores na carga (`"+1"`, `"*3"`, `{"-": [...]}`), por tipo do Godot.
2. **`Effect.Change`:** os operadores na leitura (soma, produto, valor fixo), enquanto um efeito dura.
3. **`Stat`, `Box` e afins:** os tipos de valor com regra (mínimo, máximo, encher, esvaziar), escritos em cada jogo.

E os campos de um evento (as marcas) são um dicionário sem declaração: `e.data["damage"]` com erro de digitação
não avisa ninguém.

### 2.4 Quanto os jogos usam (medido em 2026-12-03)

| | Scrap Tribes | Pocket Festival | h3x4x | c4rd5 | w4v3s |
|---|:-:|:-:|:-:|:-:|:-:|
| scripts `.gd` do jogo | 367 | 115 | | | |
| `extends Mechanic` (e `Card`) | 114 (+31) | 4 | 0 | 1 | 4 |
| `manifest(` / `think(` | 302 / 28 | 0 / 0 | 0 | 1 | 3 |
| `_on_event` / `_on_thought` | 120 / 17 | 4 / 0 | 0 | 0 | 4 |
| `big_thing` / `.above` / `.channel` | 376 / 346 / 118 | 1 / 0 / 2 | 0 | 5 | 1 |
| `attr(` / `data[` cru | 621 / 2673 | 0 / 361 | 0 / 17 | 5 / 0 | 1 / 9 |
| chamada direta com cast, `(x as Classe).metodo(` | 750 | | | | |
| `"hears"` / `"watches"` nos JSON | 23 / 61 | | | | |
| `Radio.` (o de som) | 0 | 0 | 0 | 0 | 0 |

O Pocket Festival quase não usa a Thing viva: ele lê o conteúdo pelas tabelas (`KindDef`). **Quem paga a mudança
é o Scrap Tribes.** A lib não tem suíte: os testes do motor moram no sw1 (`test_thing`, `test_merge`,
`test_natives`, `test_globals`, `test_modules`, `test_defs`, `test_mod`, `test_draw`).

## 3. Onde a spec bate no código

1. **Uma Thing viva não tem nome próprio.** `thing_id` é o nome do tipo: duzentos scrappers são todos `scrapper`.
   "É o próprio nome da thing o canal privado" pede um nome por instância, dado pelo `God` ao montar.
2. **"Ancestor" já é outra coisa.** Na lib, `ancestor` é a herança (`card` em `card.loot`), escrita em centenas de
   JSON. Na spec, é a Thing que hospeda. Hoje a hospedagem tem dois nomes: `big_thing` (a mecânica → a Thing dela)
   e `above` (a Thing → a de cima, por onde os efeitos descem: scrapper → tribo → mesa).
3. **O ponto já é a herança.** `<pai>.<nome>`, com um ponto só, desde a 0.15. A spec escreve `thing.specie.stat`
   (a cadeia inteira) e também `thing.something` para o canal. O nome de instância precisa de outro sinal.
4. **A vida do canal.** Hoje a Thing é `RefCounted`: some quando ninguém a segura, e o `Bus` dela some junto. Um
   canal guardado no Radio pelo nome não some sozinho.
5. **"Ninguém conhece ninguém" e a leitura.** A regra de hoje: a mecânica age só na Thing dela, alcança as outras
   por um fato, e **ler outra Thing é livre**. O sw1 tem 750 chamadas diretas com cast e 2673 leituras cruas.
6. **Um gancho só.** `_on_thought` e `_on_event` viram `_on_received`. A mecânica precisa saber por qual canal o
   evento veio. E há mecânicas sem gancho nenhum, só com dados ou sem nada (`founder`, `pillar`, `shrine`).
7. **O log de todo evento recebido.** O torneio genético do sw1 roda partidas sem tela, e é o caminho quente.
8. **"Todos os atributos são Species."** Um objeto por campo, por instância, custa memória e tempo na criação, e
   as 2673 leituras cruas leem o dicionário.
9. **A Thing depende de cima** (2.1): para ficar em 0.1, a linhagem tem de chegar à Thing pronta, sem ela chamar
   o `God`.

## 4. Os pedidos dos jogos que a spec já responde

| Pedido | O quê | Na spec |
|---|---|---|
| `sw1:R2` | Things dentro de Things, "sem me preocupar se é thing ou thingpart" | o hospedeiro e o canal dele; `kind: part` e `parts` saem |
| `sw1:R5` | Cmd, Event e Effect | o Cmd é o envio no canal privado do alvo; o Event, num canal público; o Effect já existe |
| `sw1:R3` | as tags voltam | uma mecânica sem gancho e sem dado é uma tag |
| `sw1:R4` | o ponto reservado para a cadeia de defs | o id com a cadeia inteira, `thing.specie.stat` |
| `sw1:R1` | a referência a uma Thing que não existe para o boot | um campo declarado como Species de referência se confere sozinho |
| `w4v3s:R1` (D4) | achar o módulo que uma lib traz | é o que deixa a lib e os addons trazerem Things comuns |
| `sw1:R6` | o boot do módulo | fora da spec; cabe à parte |
| `sw1:R7` | o som de um lugar | vai para a w4v3s, com o tocador de som que hoje se chama `Radio` |
| `sw1:R8` (h3x4x) | a peça do tabuleiro | depois do major, em cima dele |

## 5. O plano [P]

**O princípio:** cada passo sai com o jeito antigo ainda valendo, com aviso no boot, e a prova é a do sw1: as
mesmas sementes dão a mesma partida, byte a byte, antes e depois. Foi assim que a 0.15 trocou `ThingData` por
`Thing`. O jeito antigo sai numa versão posterior, quando os jogos tiverem migrado.

| Pack | O quê | Quebra o jogo? | Tamanho |
|---|---|:-:|:-:|
| **A. A rede** | A suíte da lib num projeto-hospedeiro (o T3): os testes do motor que hoje moram no sw1, trazidos para cá. Mais a medida de tempo de uma partida sem tela, para o Radio não poder deixar mais lento. | não | médio |
| **B. O Radio** | O `Radio` vira o sistema de canais por nome (a classe `Bus` continua sendo o canal; o `Air` vira um canal público dele). O tocador de som sai da lib. O `God` dá nome a cada Thing que monta e abre o canal dela quando alguém ouve. `mind` e `channel` deixam de ser objetos da Thing e passam a ser nomes no Radio. A Thing para de chamar o `God`. | não | grande |
| **C. A Thing dentro da Thing** | Uma relação só de hospedagem no lugar de `big_thing` e `above`. Qualquer Thing entra em qualquer Thing. `kind: part` e `parts` saem. As tags. O id com a cadeia inteira. | não, com os nomes antigos como apelido | grande |
| **D. O gancho único** | `_on_received(e)` em toda Thing, com o log, e o método que a `Mechanic` é obrigada a escrever. Os verbos de enviar: no canal de alguém, num canal público. O `HookValidator` avisa dos ganchos antigos. | não | médio |
| **E. A Species** | O atributo como objeto: o tipo declarado por campo, os operadores por tipo de Species, os efeitos por cima, as marcas de um evento declaradas. `attr()` continua devolvendo o valor; o objeto vem quando alguém o pede. A referência quebrada para o boot. | não, se `data` continuar sendo o depósito | muito grande |
| **F. As Things comuns** | O módulo da própria lib e o de um addon (D4). `Stat` e `Box` sobem do sw1 para cá. `Table`, `Dice` e `Effect` passam a ser conteúdo da lib. | não | médio |
| **G. O fecho** | O README, a lista de nomes reservados, o guia de migração para cada jogo e cada lib. | não | pequeno |

A ordem é a da tabela: B depende de A, C e D de B, E de C, F de E.

**Duas versões, e não uma [P]:** a **0.18.0** fecha A a D (a comunicação, que a spec descreve inteira) e a
**0.19.0** fecha E e F (a Species, que ainda tem o nome e a escrita no JSON em aberto, e que toca 2673 leituras).
Assim o sw1 ganha uma tag para migrar no meio do caminho, em vez de esperar tudo.

## 6. O que o autor decide

1. **O nome de cada Thing viva.** [P] `<nome>#<n>`, dado pelo `God` ao montar: `scrapper#12`. O ponto fica só
   para a herança.
2. **A palavra para quem hospeda.** [P] `ancestor` continua sendo a herança, como está nos JSON, e a hospedagem
   ganha uma palavra só no lugar de `big_thing` e `above`. Qual?
3. **Ler outra Thing continua livre?** [P] Sim: a referência viaja dentro do evento ("tudo é passável"), ler é
   livre, mudar é só em si mesma, e todo o resto é evento. A lib avisa, não proíbe: o sw1 migra as 750 chamadas
   diretas no ritmo dele.
4. **O log de `_on_received`.** [P] Desligado por padrão, ligado por nível de log, para o torneio não pagar.
5. **A Species.** [P] Todo atributo é uma Species no modelo, mas o objeto só nasce quando alguém o pede; `data`
   continua guardando os valores. O nome: `Specie`, `Field`, `Variable`, `Symbol`, ou `Attribute` (o verbo
   `attribute()` já é do autor). E o `ThingVariant` de hoje vira a base dela ou muda de nome.
6. **Uma versão ou duas** (seção 5).
7. **O tocador de som que hoje é o `Radio`.** [P] Vai para a w4v3s, com o `sw1:R7`. Ninguém o chama hoje.
8. **"World (Table)".** `World` hoje é a cena de jogo (`scene/world.gd`) e `Table` é a mesa da partida. A `Table`
   passa a se chamar `World`, ou são duas coisas?
9. **Dentro ou fora deste major:** o `sw1:R6` (o boot do módulo) e a escrita em disco do `SaveHub` indo para o
   `Drive`.

## 7. As respostas do autor (2026-12-03)

| # | Resposta [D] | O que fica |
|---|---|---|
| 1 | "boa [...] god cria e nomeia concatenando, por mim ok" | Decidido: o `God` dá a cada Thing viva um nome próprio, o nome do tipo mais um número (`scrapper#12`), que não muda enquanto ela vive. |
| 2 | "me da opcoes" | Aberto: a palavra para quem hospeda. |
| 4 | "sera que é necessario esse acoplamento ou a gente deixa p logar quando precisar? minha questao aqui era garantir que todos os eventos passando no barramento são visiveis, tipo uma telemetria global de eventos de things" | Decidido: a Thing não loga. O Radio mostra todo evento de todo canal a quem quiser ouvir (a telemetria); `_on_received(e)` fica só como o gancho único. |
| 5 | "Specie é o nosso Variant, é um campo que iterage com outras instancias da 'especie' dele (dai a sugestao de nome) e pode escrever comportamentos especiais na combinação. a thing é o ABC compositor que garante prototipagem e acoplamento via evento global, dai especie eh um campo de dados nessa thing, evento é basicamente uma thing de campos, e mechanic seria analogo a função, e classe seria uma thing com specie e mechanic" | Decidido: o nome é `Specie` (2026-12-04: `Species`, seção 12), e o que a define é a combinação com outras da mesma espécie. |
| 6 | "nao entendi" | Aberto: uma tag ou duas. |
| 8 | "o PF pegou 'Table' Do SW1 pra fazer o composer. Table é um nome dado especifico do SW1 pq é uma mesa de tabuleiro. Qual é o nome pra uma classe que represente o 'mundo' generico criado pra encher de things? esse mundo também é uma thing que pode ter coisas especiais (ex, ser transitado por Flows) e que é onde o player constroi o 'mundo' do game. certamente SW1 e PF fazem isso diferente, entao vai ser parte do trabalho refatora-los pra 0.18.0 que sai com essas definições" | Aberto: o nome. Decidido: existe uma Thing genérica de mundo abaixo da `Table`, e os dois jogos se refatoram para ela na 0.18.0. |
| 9 | "tudo que vc achar necessario pra deixar consistente nossa arquitetura" | Decidido: entra o que a consistência das camadas pedir, a critério da cabeça. |
| 3, 7 | sem resposta | Valem as propostas, até o autor dizer outra coisa: ler outra Thing é livre; o tocador de som vai para a w4v3s. |

## 8. A segunda rodada de respostas (2026-12-03)

| # | Resposta [D] | O que fica |
|---|---|---|
| 2 | "host perfeito" | Decidido: `host` é a palavra para quem hospeda, no lugar de `big_thing` e `above`. `ancestor` continua sendo a herança. |
| 8 | "vamo de world" | Decidido: a Thing genérica de mundo se chama `World`. A classe-base das telas de jogo, que hoje tem esse nome (`scene/world.gd`), muda de nome ([P] `Stage`). A `Table` fica como herdeira do `World`, com o que é de tabuleiro. |
| Flow | "o Flow é a maneira nativa do D5Star de conectar as cenas. [...] eu acho que ainda nao temos um 'UI' D5Star, um control node nativo nosso. Mas eu sei que a gente tem uma classe pra representar as escolhas em memoria durante o jogo que transitam de um menu para um WORLD, ja pensando agora no nome novo. então The e essa classe de armazenamento servem como estado do jogo, o Flow transita as cenas entre menus e worlds" | Decidido: o `Flow`, o `The` e o `Record` ficam como estão. O `Flow` leva de um menu a um mundo, e o `Record`, no `The.board`, carrega as escolhas. O `The.board` não vira estado de uma Thing. |
| 6 | sem objeção à leitura da cabeça | Uma tag só, `v0.18.0`, com tudo; construída em packs dentro de `dev`. |

## 9. A terceira rodada (2026-12-03)

| Assunto | Resposta [D] | O que fica |
|---|---|---|
| A compatibilidade | "big_thing, above kind, etc, tudo some e vira thing nativa. nao tem problema se pf e sw1 tiverm que 'refatorar tudo' pra nova api. NAO SE PREOCUPA COM COMPATIBILIDADE, QUEBRA TUDO DEIXANDO TUDO MELHOR e depois a gente reacopla direitinho nas pontas" | Decidido: a 0.18.0 não guarda nenhum jeito antigo, nem como apelido. O princípio da seção 5 (cada passo com o antigo valendo) cai. Os jogos se refatoram depois, contra a API nova. |
| Air e Radio | "Tem Air, tem Radio. só fica um certo? Agora pensando em Thing, Event, Mechanic, World, acho que nem Air e nem Radio combinam com esses nomes de abstraçao, parecem off" | Decidido: fica um só. Aberto: o nome, na família de Thing, Event, Mechanic e World. |
| A tela de jogo | "como assim a tela de jogo, Stage? Ese nome ainda nao me convenceu muito" | Aberto: o nome da classe-base de cena que hoje se chama `World`. |
| O dado | "no P15 eu acho ate a parte de dice roll é um addon. ou todo jogo tem aleatoriedade? hmmm talvez seja thing comum msm" | Aberto, com tendência a Thing comum. |

## 10. A quarta rodada (2026-12-03)

| Assunto | Resposta [D] | O que fica |
|---|---|---|
| O mundo | "eu acho melhor voltar pra Universe -> World. o Universe é o agregado e o World é uma cena daquele Universe. Fica o nome atual do World e muda pra Universe o macro" | Decidido, e troca a linha 8 da seção 8: a Thing genérica que hospeda as outras se chama **`Universe`**. `World` continua sendo a classe-base da cena de jogo (`scene/world.gd`), sem mudar de nome: é uma cena de um `Universe`. A `Table` herda do `Universe`. |
| O canal | "Channel. Nao precisa mais ser um autoload? Pq o God vai instanciar nele? como é isso?" | Decidido: o nome é **`Channel`**, no lugar de `Bus`, `Air` e `Radio`. Aberto: o catálogo de canais na própria classe ou num autoload. |

## 11. O plano que vale (2026-12-03)

Troca a seção 5, depois das decisões das seções 7 a 10. O autor aprovou a lista ("bele go") e o `World` como
`Node` ("E se eu quiser um mapa 3d?").

**O que mudou no princípio:** não há jeito antigo guardado. A prova de cada pack é a suíte da própria lib, com um
mini-jogo dentro. Os jogos guardam o resultado de hoje (T19) e o conferem depois de refatorados.

| Pack | O que entrega | Pronto quando |
|---|---|---|
| P3 A rede | A lib abre como projeto Godot e roda a suíte dela; o mini-jogo; a medida de tempo | A suíte roda sem nenhum jogo; existe o número de tempo da 0.17.1 |
| P10 O Channel | `Channel.of(nome)`, um método estático sobre um catálogo da própria classe (sem autoload: o canal fica abaixo do `God`); o nome próprio de cada Thing viva; a telemetria; saem `Bus`, `Air` e o `Radio` de som | Nenhuma Thing guarda um canal; um ouvinte vê todo evento de uma partida; a medida não piorou |
| P11 O host | Uma relação só de hospedagem; qualquer Thing dentro de qualquer Thing; as tags; o id com a cadeia inteira como único formato | Um efeito no host alcança quem está dentro, em qualquer profundidade |
| P12 O gancho único | `_on_received(e)`, obrigatório na `Mechanic`; enviar no canal de alguém ou num canal público | Uma mecânica se escreve com um gancho só |
| P13 O Universe | A Thing `Universe`; a `Table` herda dela; o `World` (a cena) é um `Node`; o `Game` é um `Node` e o módulo nomeia o universo | Um jogo sem turno monta um `Universe` sem `Table`; um `World` mostra um mapa 3D sem raiz 2D |
| P14 A Species | O campo tipado, a combinação por espécie, os efeitos por cima, as marcas declaradas, a referência quebrada para o boot | Uma espécie nova se escreve num arquivo só; uma marca digitada errado avisa no boot |
| P15 As Things comuns | O módulo da própria lib e o de um addon (D4); `Stat`, `Box`, `Dice`, `Table` e `Effect` como conteúdo | Um jogo novo usa `Stat` e `Box` sem escrever nenhum; o pf apaga a cópia do módulo da w4v3s |
| P16 As camadas | A Thing não chama o `God`; o disco só pelo `Drive`; o `The` sem resto de Node | O teste das camadas passa com a lista do autor |
| P17 A migração | O conversor dos JSON, os guias, os recados, as três libs em cima da 0.18.0, o README, a tag | O pf e o sw1 rodam na `v0.18.0`, com o resultado guardado igual, e o autor testou os dois |

Fora deste major: o kit de UI (janela, lista, botão como Things da lib), o arquivo em `user://` que escolhe o mod
do boot (resto do `sw1:R6`), o som de um lugar (`sw1:R7`, da w4v3s), a peça do tabuleiro (`sw1:R8`, da h3x4x) e o
SW4RM, que vem depois, em cima disso.

## 12. A quinta rodada (2026-12-04)

| Assunto | Resposta [D] | O que fica |
|---|---|---|
| O nome | "Specie -> Species" | Decidido: a classe e a nativa se chamam **`Species`** (`species` no JSON). A seção 1 fica como o autor a escreveu. |
| O desdobramento do P13 e do P14 | "ok com tudo" | D11a (o `Universe` e a `Table` herdeira), D11b (o `World` e o `Game` como `Node`, o universo do módulo e o fato `started` como o boot do módulo), D12a (a `Species`, que herda o merge do `ThingVariant`, que sai), D12b (as marcas declaradas; a marca errada num script avisa no primeiro envio) e D12c (a referência quebrada para o boot, a do `Refs` também). |

## 13. A sexta rodada (2026-12-04)

| Assunto | Resposta [D] | O que fica |
|---|---|---|
| A `Table` | "eu quero mudar o nome table, acho q faz sentido pro sw1 mas nao eh um bom nome generico"; escolheu `Match` | Decidido: o universo de turnos, dado e efeitos que contam turnos se chama **`Match`** (`match` no JSON). O sw1 pode ter a sua mesa como herdeira (`match.mesa`). |
| O `Effect` | perguntou o contrato ("oq ele tem de especial em relacao a mechanic e ao event?"), depois "ok" | Decidido: o `Effect` fica nativo. É a única das três mensagens que a própria Thing chama, em todo `attr()`. |
| O desdobramento do P15 | "ok" | D13a (o módulo `d5star`, que todo módulo carrega sem pedir; o `Dice` e a `Match` como Things dele; o `versus` e o `against` na `Match`) e D13b (o `stat` e o `box`, espécies do módulo; o `box` com `now`, `min` e `max`). |

## 14. O desdobramento do P16 (2026-12-04, `--dont-ask`)

O autor pediu o D14 sem perguntas: as respostas abaixo são as recomendadas pela cabeça, e cada uma está no relatório.
O D14 fica pronto quando `above` de `tests/layers.json` estiver vazio; as 43 chamadas de hoje são três grupos, e o
disco e o `The` são o quarto.

| Feature | Chamadas | O que fica [P] |
|---|:-:|---|
| D14a A Thing não chama o `God` | 4 | A linhagem e a definição de um evento são do `ThingCatalog` (0.1), que lê o script e as camadas pelo `Drive`; o `God` entrega o catálogo à Thing no boot, `Thing.catalog`, como já entrega o `Species.maker`. `God.things.lineage()` continua, passando ao catálogo. |
| D14b A língua embaixo | 6 | O texto de um valor na língua de agora é do `Lang` (0.0), que guarda a língua; a Thing, o `ThingType`, o `Record` e o módulo o leem. O `I18n` (0.3) continua sendo quem escolhe a língua, avisa (`lang_changed`) e a guarda no save, como uma parte dele, a do `The`. O `SaveHub` não chama o `I18n`: aplica as configurações, guarda e avisa (`settings_applied`). |
| D14c A validação das Things é do `God` | 29 | Um validador lê o `ThingHub`, então é da camada do `God`: `globals/god/validator/`. O `ThingHub` os roda na troca de módulo, e `God.boot_errors()` junta os erros dos Defs, que são do `Drive`, e as referências quebradas. Sai `Drive.boot_errors()`. |
| D14d O formato do conteúdo é do `Drive` | 4 | O `DefManager` lê as Things dos arquivos: o id em cadeia e a mescla das camadas com os operadores (`"+1"`) são o formato desses arquivos, e passam ao `Content` (0.0), com o `ThingOperator` e os operadores. A `Species` continua sendo o campo: `combine` e `settle` são dela, e a combinação nativa é a mescla do `Content`. |
| D14e O save | 0 | O `SaveHub` lê e escreve os arquivos do jogador pelo `Drive`; o `The.snapshot()` guarda o quadro, sem procurar nós do grupo `things`, que não existem desde que a Thing deixou de ser Node. Um teste novo das camadas: só o `Drive` toca o disco. |

## 15. O desdobramento do P17 (2026-12-04)

O autor respondeu "1 sim 2 sim 3 sim 4 sim 5 sim" ao plano do T20, e perguntou antes se agora era "preparar o terreno
pro refactory nos dois clis em paralelo".

| # | Resposta [D] | O que fica |
|---|---|---|
| 1 | sim | O T20 vira o T20a (o guia, os recados, a tag de ensaio) e o T20b (a c4rd5 e a w4v3s na 0.18, os pedidos R1 e R2). A h3x4x fica como está: só usa `God.media.script`. A `v0.18.0` é o `/release --close`. |
| 2 | sim | Um guia só, `docs/GUIA-0.18.md`, com uma seção por projeto, e um teste que segura os nomes que ele diz que saíram. |
| 3 | sim | As libs passam a `ship: direct`, como a D5Star: a feature entra em `dev` por merge, e enviar o branch e o `dev` é a palavra do autor. |
| 4 | sim | A prova das libs é a dos jogos: a w4v3s pelo MIDI do T19 do pf, a c4rd5 na migração do sw1. |
| 5 | sim | A tag de ensaio `v0.18.0-rc.1` em `dev`, e as libs em `v0.2.0-rc.1`; o pf e o sw1 se refatoram **em paralelo** sobre elas, cada um conferindo contra o próprio T19. Um defeito da lib que um jogo achar vira uma `rc.2` para os dois. A `v0.18.0` sai depois do teste do autor no pf. Isto muda a ordem do T20 ("o pf religa primeiro [...] e depois o sw1"): o teste do autor continua sendo no pf primeiro. |

## 16. O tipo em CamelCase (D19, 2026-12-04)

A A20 da w4v3s achou o furo: com o nome único, uma declaração `ref` (`ref.interval`, que fala do tipo `interval`)
e uma Thing com o nome do próprio tipo (`musician.musician`) não tinham como se escrever. O autor propôs "camel case
num caso e lower case no outro" e respondeu "ok p tudo":

| # | Decisão |
|---|---|
| 1 | A primeira palavra do id é o tipo, em CamelCase e obrigatória; as outras, minúsculas. O boot recusa a minúscula e diz como escrever. |
| 2 | As nativas são `Thing`, `Mechanic`, `Event`, `Effect`, `Universe`, `Tag`, `Species` e `View`, e as do jogo também (`Card`). A `Match` e o `Dice` do módulo `d5star` são Things: `Universe.match`, `Thing.dice`. |
| 3 | Entra como D19, antes da `rc.1`; o rally ganha uma `ref` e o guia, a regra. |

A lib guarda o tipo em snake case, como as nativas e os Defs sempre se chamaram: `MapTemplate.ilha` é do Def
`map_template` (`Content.key`, `Content.written`). Um tipo não é uma Thing: a raiz de um id de duas palavras é
sempre o tipo, mesmo que uma Thing tenha aquele nome (`Ref.interval`, `Musician.musician`); `Birth.twins`, quando
`birth` é `Mechanic.birth`, é uma cadeia cortada, e o boot diz a inteira.

## 17. O que a coisa é e o que ela tem (sw1:R15, sw1:R16, 2026-12-11)

O sw1 pediu "a distinção do que a coisa é e do que a coisa tem" ("jaguar is: [\"wild\"], has ({\"health_box\" ...})") e
que `inside` se chame `has` ("acho ate que \"has\" é melhor que inside pra clareza"). Na conversa com a cabeça o autor
foi além: "Effect entao é um Tag temporario? is \"burning\" [...] um Effect é um Tag mais algo de temporalidade no
contrato"; "eu gosto do is_ e do has_ como \"things methods\" analogo a \"magic methods\" eles assinam os metodos
principais das things"; e, sobre descer a árvore, "se a pergunta é algo que eu tenho, é sempre o 1 [...] senao eu acho
que a thing com um has > 1 ta expondo conteudo privado das suas subthings por fora do contrato". Ele respondeu "go":

| # | Decisão |
|---|---|
| 1 | Uma Thing se lê pelo id (o que ela é por natureza), `is` (o que ela é por papel: uma lista de Tags, herdada pela cadeia) e `has` (o que ela tem; antes `inside`). Sem apelido: `inside` para o boot e diz "write 'has'" (a regra da 0.18, seção 7). |
| 2 | Uma Tag traz o que ela faz: o `has` dela (mecânicas, cartas) se pluga na Thing que a lista, o `host`, na ordem escrita, e os `mods` e `blocks` dela valem lá. Tirar a Tag tira o que ela trouxe. Uma Tag fica no `is`: uma Tag no `has` para o boot e diz "write it in 'is'". |
| 3 | Um Effect é uma Tag com tempo: herda de `Tag`, e só ele tem `turns` e `stack`. O `lends` dele vira `has` (nenhum jogo usava o `lends` do Effect; os 8 `lends` do sw1 são da mecânica `vacancy`, dele). `reaches` (em quem pega), a aura (`around`, o que vale para quem está dentro do host) e o `stack` são perguntas do contrato da Tag e do Effect, decididas no D31. |
| 4 | Os *thing methods* terminam em `_` e só perguntam o que a Thing é ou tem; respondem e não mudam nada. A família é fechada e cresce só com o sim do autor: `is_(&"x") -> bool` (a cadeia do id, as Tags e um Effect enquanto dura; substitui `is_a`, sem apelido) e `has_(&"x" = tudo) -> Array[Thing]` (o que eu tenho e que `is_(x)`, contando o que as minhas Tags trouxeram; nunca nulo, vazia quando não há; uma cópia). `is` é palavra reservada do GDScript, daí o `_`. |
| 5 | `has_` fala só do primeiro nível: cada Thing responde por si, e quem quer descer pergunta ao `has_` de cada uma. A lista é `_has`, privada: só `add` e `remove` a mudam. |
| 6 | Entra na 0.18.0, antes do T1, para os jogos migrarem uma vez só: D30 (o `has`), depois D31 (o `is`, a Tag e o Effect). A w4v3s segue com o A29. |

## 18. As threads: o conteúdo compilado (pf:R22, 2026-12-11)

Depois da 0.18.0. O D28 nasceu como "pôr tranca nos caches" que a lib enche na primeira pergunta. Na conversa com a
cabeça o autor perguntou o que eram os caches ("me explica pra que cada cache serve"), onde eles moram na arquitetura
("hoje na arquitetura temos drive, god, the, etc. os singletons [...] como esse pattern se conecta na arquitetura?") e
como quem já resolveu isso resolve: "de certa forma a gente cria \"classes\" em json, da mesma forma que eu escrevo um
\".py\" [...] como uma linguagem como python organiza isso? Com oque o Qud organiza isso? Como o Rimworld organiza isso?
No sentido de, como esses jogos resolvem a content db reflexiva que estamos fazendo". Os três compilam o conteúdo na
carga e depois só leem (o `__mro__` do Python, o `DefDatabase` e o `ResolveReferences` do RimWorld, os blueprints
assados do Qud). E sobre os eventos: "concorda que nosso sistema de eventos tem q ser analogo a um sistema de
comunicação assincrono?"; a cabeça respondeu que o contrato é de mensagem, mas a entrega dentro de uma partida tem que
ser na hora (o evento é pergunta, o `held`, o determinismo), e que o assíncrono fica na fronteira; "vc ta certo. faz o
plano", e, ao plano, "tudo recomendado":

| # | Decisão |
|---|---|
| 1 | [P] O conteúdo é compilado no boot, depois da validação, e depois só se lê (D28): tipos, moldes, linhagens, definições dos eventos, espécies e nomes. As tabelas fecham; qualquer thread as lê sem tranca. |
| 2 | [P] Um id que nenhum módulo escreveu vai para uma tabela à parte, com tranca (e não é recalculado toda vez). |
| 3 | [P] A definição de um evento, que todo envio divide, é congelada: `add` e `remove` nela recusam e dizem por quê. |
| 4 | [P] `register_type`, `load_types` e `Species.keep` são da thread principal e compilam de novo. |
| 5 | [P] O que muda numa árvore só invalida aquela árvore (D33): sai o `Effect.epoch` global. Uma árvore é uma ilha, e uma ilha é jogada por uma thread de cada vez (isso é do jogo). |
| 6 | [D] Dentro da árvore o evento é síncrono; [P] o que sai das coisas, o `Channel`, entrega na thread principal (D34): mandado de outra thread, é postado e entregue no próximo frame (`Channel.flush()`, pelo `God`), na ordem mandada. |
| 7 | [P] O "já avisei" das marcas, a ordem de chegada das Tags e a conta dos nomes próprios passam cada um por uma tranca: são pequenos e fora do caminho quente. |
| 8 | [P] Sai como `0.19.0`, com a w4v3s (A30, várias músicas ao mesmo tempo) em `0.2.1`. |
| 9 | [P] Cada Thing conta o que entrou e saiu dela e do que está dentro dela, `changes` (D33, 2026-12-12): o sinal para o cache do jogo, no lugar do `Effect.epoch`, que o sw1 lia. O autor: "se eu fizer nome completo da thing + contagem isso é pra mim um \"id temporal\" da thing no jogo"; é o id temporal da composição, não do estado: um campo escrito não conta. |
| 10 | [D] 2026-12-12: "o contrato da thing tem q cobrir todas as situações plausiveis e restringir comportamentos que furem isso"; "a gente faz .data -> ._data (acesso direto eh privado) e cria um setter getter". Vira o D35, item próprio: o Python, o RimWorld e o Qud passam os campos que importam por uma porta, e nenhum mantém um contador do estado inteiro (o Python pôs um em cada dicionário, PEP 509, e tirou, PEP 699). |
| 11 | [D] 2026-12-12: um release leva aos jogos um plano de ação, e a lib não se prova rodando os jogos antigos: "a D5star pode quebrar os games pq nao tem problema, eu quero ela enxuta e nao um contrato versatil entre versões de games". |

## 19. StarThings: a prateleira de nós (tcs:R4, 2026-12-12)

Depois da 0.19.0. O tcs escreveu o `MocoBody`, um `RigidBody2D` que guarda a Thing do Mocó e copia à mão os números
dela, e pediu: "eu tinha um Adapter da Thing pra todos os nós Godot. KinematicBody. SolidBody. Shapes. etc. Eu
precisava dos adapters pra poder acoplar things a coisas". O autor, à cabeça: "é papel da lib disponibilizar as nossas
classes correspondentes aos nós godot que os jogos construidos em d5star precisem", e antes do plano: "Onde esses
caras entram na hierarquia de things basicas? [...] como a prateleira de nós da D5Star muda com esse refactory".

| # | Decisão |
|---|---|
| 1 | [D] O nó guarda a Thing; o nó não é a Thing (ela é dado desde a 0.18 e roda em qualquer thread). É o `ViewHost` generalizado para os nós do mundo. |
| 2 | [D] Os nomes: o nome da Godot com "Thing", `RigidThing2D`, `StaticThing2D`, `AreaThing2D`, `CharacterThing2D`, `LightThing2D`, `SpriteThing2D`, e `Thing2D` para o que só tem posição ("genio"). |
| 3 | [D] As partes são Things base no `has`, como o `Render` do Qud é um Part ("perfeito, exatamente isso"). [D] Quem monta é a parte: "god nao pode saber como monta tudo. ele tem q delegar pra propria StarThing como se montar"; "StarThing é o contrato das coisas que tem q se montar da prateleira do godot". A `StarThing` (nativa `star_thing`) tem os ganchos `node()`, `mount(no)`, `refresh(no)` e `problems()`; `Thing2D.mount(thing)` só pergunta a cada parte, e um jogo estende a classe quando precisa de comportamento próprio (`MocoBody extends RigidThing2D`). [P] Os ids espelham a Godot, porque `body` já é uma Thing do sw1 (`Thing.figure.body`): `StarThing.collider.rigid_body`, `.static_body`, `.area`, `.character_body`; `StarThing.collision_shape.rectangle_shape`, `.circle_shape`, `.capsule_shape`; `StarThing.point_light`; `StarThing.skin`. |
| 4 | [P] Os fatos da física são eventos base, mandados à Thing: `Event.body_entered` e `Event.body_exited`, os nomes da Godot (`touched` e `entered` colidiam com o sw1, que tem `Event.entered`), com a Thing do outro nó como alvo (`e.target`). Um `StaticThing2D`, a quem a Godot não diz nada, ouve também. Uma mecânica no JSON reage; ninguém liga sinal à mão. |
| 5 | [D] A pele: "o pf tem q passar a desenhar com algo analogo ao \"ThingSkin\" (e todos os outros) pq é a logica dos chromas da lib recolorindo qualquer textura. então nesse release da D5star todos eles já tem q voltar a \"vestir\" os personagens da maneira certa". Ela cobre textura com chroma e caractere com cores; a `Grade` ASCII fica no pf ("isso"). |
| 6 | [D] Só 2D por ora; o 3D entra quando um jogo pedir ("de acordo"). |
| 7 | [D] A release se chama StarThings (P24 Os nós: D37, D38; P25 A pele: D39) e vem antes do D35. |
| 8 | [D] 2026-12-12: a pele cobre também a arte de caracteres em várias linhas, com a chave da chroma de cada letra, antes de a StarThings fechar (D40, "de acordo"): o boneco do pf se veste por ela. |
| 9 | [D] 2026-12-12: a pele composta é parte da StarThings (sw1:R17, D41: "considera isso como parte da starthings q ficou faltando"): a pele que aglomera as peles do que o host tem é da lib, e o host nunca sabe como é desenhado. |
| 10 | [D] 2026-12-12: não há pele mediadora; toda Thing se desenha pelo que tem (D41). O autor: "pq nao pode ser o componente nativo de qualquer 'skin' quando acoplado a um host Thing fazer o composite das child things desse host?" e, depois: "isso é analogo ao StarThing.mount. é o StarThing.draw. Todo host sabe se desenhar recursivamente buscando skins". O gancho `draw(on)` é da `StarThing`; `StarThing.drawing_of(thing)` desce a árvore e cada parte põe as suas camadas na folha (`Drawing`). |
| 11 | [D] 2026-12-12: uma coisa pode ter várias camadas ("deixa mais aberto, uma coisa pode ser multilayer"): `layers` na pele, e quantas peles a Thing quiser. |
| 12 | [D] 2026-12-12: quem esconde sabe quem esconde ("eu conheço quem eu escondo e quem é escondido nao precisa esconder"): `hides` na pele, pelos nomes das Things. |
| 13 | [P] Uma cor sem `#` é um papel, lido no `colors` da Thing acima, a mais próxima primeiro, como o ST escreveu (`colors: { main: "tribo" }`). |
| 14 | [P] Uma Thing com corpo próprio (um `collider`) fica fora do desenho de quem a tem: é um nó próprio. |
| 15 | [P] O desenho inteiro é uma imagem só, guardada pelo que mostra; o `offset` de uma pele passa a ser o lugar da camada no desenho, e o `SpriteThing2D` o mostra pelo `offset` do sprite, não pela `position`. |
| 16 | [P] A folha é dado, em `thing/data`; quem pinta e guarda é o `painter` que o God entrega no boot (o `MediaHub`), como o catálogo (D14a). O sombreamento, a pose e o sorteio do que a pessoa veste continuam no jogo: uma parte dele desenha do seu jeito pelo `draw`. |

## 20. Uma só varredura de pasta (D43, 2026-12-13)

Do `/canon` de 2026-12-13: a lib percorria pastas em seis lugares, cada um com as suas regras e na ordem que o disco
dava, que muda do Windows para o Linux. O primeiro plano pôs a varredura numa classe `Folder`, em `util/`; o autor:
"quem diabo é 'Folder' [...] Drive ter um _scan_files me parece um ponto de entrada pra camada acima, e ele delega
pros Managers especializados cada coisa. oq me parece é que com um command genérico o Drive só deveria rotear um
pedido pro Manager e o Manager devolver".

| # | Decisão |
|---|---|
| 1 | [D] 2026-12-13: o `Drive` roteia, o manager especializado faz. Quem percorre pastas é o `PathManager` (`files`, `entries`); o `Drive` pede a ele e devolve, e entrega a varredura aos outros managers no boot, como entrega o `left_out` do `ModuleManager`. Nenhum manager conhece outro. |
| 2 | [P] Em cada pasta, primeiro os arquivos e depois as subpastas, os dois por nome: a ordem em que o `DefManager` já lia as Things, agora a de todos. |
| 3 | [P] Um arquivo que o jogo exportado converteu vem uma vez, pelo nome que o jogo abre (`x.png.import` e `x.gd.remap` dão `x.png` e `x.gd`). |
| 4 | [P] O `AssetManager` passa a pular o que o jogo deixou de fora, como os outros: ele só lê as pastas da própria lib. |

## 21. Quem dirige (D42, tcs:R5, 2026-12-13)

O tcs fez no jogo um driver por Mocó (J70) e pediu à cabeça. O autor: "abre o pedido pra cabeça pq isso é claramente
algo pra ter em mais de um game, Thing.controls e etc"; "pelo formalismo da maquina de estado o objeto controlado
(player) nao deveria ser acessivel. Só os estados deveriam oferecer controles, e a transição de estados limitaria os
controles"; "Control.drive emite eventos que são capturados pelo estado do palhaço, e o estado acessa a interface do
palhaço".

| # | Decisão |
|---|---|
| 1 | [D] 2026-12-13: o objeto dirigido não é acessível; só os estados oferecem controles, e o comando chega a eles por um evento. |
| 2 | [D] 2026-12-14: o `drive` envia o comando como `Event.command` a cada quadro e também o devolve, para o jogo cujos estados ainda não são partes da Thing. |
| 3 | [D] 2026-12-14: cada ação diz no dado o seu tipo (`axis`, `hold`, `press`) e as suas teclas. |
| 4 | [D] 2026-12-14: o estado lê o que aceita pelo `Driver.only`; a lib não filtra o envio. |
| 5 | [P] O driver é uma parte da Thing (`has`), o primeiro `Driver` que ela tem; trocar quem dirige é composição. |
| 6 | [P] Um toque vale no quadro em que a tecla desce, contado pelo próprio driver, e não pelo quadro da Godot: dois `drive` no mesmo quadro não o contam duas vezes. |
| 7 | [P] Um driver mudo ainda envia o comando, vazio. |
| 8 | [P] O driver das teclas se chama `Driver.keys`, e não `input`: na lib, um nome é uma Thing só, e o sw1 já tem o `Event.ui.input`. |
| 9 | [P] 2026-12-15 (D47, tcs:R6): o `fill` é o gancho do piloto, nomeado em `Driver.OPEN_HOOKS`, uma lista aberta: o validador não avisa quem o escreve, e o piloto segue livre para ter os métodos que o seu jogo chama (o `seat`, o `restart` do Mocó). Uma lista fechada, `HOOKS`, como a da `StarThing`, cobraria `_` em cada um deles. Sobrescrever outro método do `Driver` (`press`, `hold`) continua um aviso. |

## 22. Os números e os avisos (D48 a D52, 2026-12-16)

Os pedidos do tcs e do sw1, planejados com o autor ("planeja o release pra atender todos os repos"). Os operadores
(tcs:R10): o filho `*0.3` de um pai `*0.4` dava o texto `"0.3"`, e a `Tag` o lia como "defina 0,3". O autor: "o
operador sempre indica combinar, entao *0.4 *0.3 pra mim deveria dar 0.12. a interrupção é o valor sem o operador";
"os aditivos se adicionam e os multiplicativos se multilicam e combinam no final"; "se eu quero zerar e inciar um novo
multiplicativo, eh =*.3".

| # | Decisão |
|---|---|
| 1 | [D] 2026-12-16 (D49): um operador de número (`+ - * /` com um número) sempre combina com o que está embaixo, e um valor sem operador interrompe: `0.4`, `*0.2`, `0.5` dão 0,08 e depois 0,5. |
| 2 | [D] 2026-12-16 (D49): as somas se somam e os produtos se multiplicam, separados, e juntam no fim: `(base + soma) × produto`, a conta que a `Tag` já fazia com dois efeitos no mesmo host. A ordem escrita não muda nada: `+2` e `*3` sobre 1 dão 9, e `*3` e `+2` também. |
| 3 | [D] 2026-12-16 (D49): `=*.3` descarta o que veio de cima e começa outro operador, com que os filhos voltam a combinar. `.3` vale 0,3. |
| 4 | [D] 2026-12-16 (D49): o merge nunca resolve um operador sem número embaixo; ele fica pendente, escrito como um texto (`"*0.12"`, `"+2*3"`), e a `Tag` o lê como uma mudança só. Sobre nada, toda operação fica como foi escrita, também a de texto e a de sim ou não: `"-5"` e `"+true"` sobre nada são texto (eram 5 e `true`). |
| 5 | [P] (D49) O boot avisa (`SpeciesValidator`) um campo de primeiro nível de uma Thing que não é molde e termina a cadeia num operador pendente, fora dos `mods` e das species que combinam sozinhas (o `Box`). Medido nos três jogos em 2026-12-16: nenhum campo assim. Um mod de número sobre um campo que o host não tem, lido sem padrão, lê o texto pendente: passe um padrão ao `attr`. |
| 6 | [P] (D48, sw1:R18; o nome, D55, sw1:R23) A Tag de grupo: `Tag.join_group(name)` põe a Tag num grupo feito na partida (uma família, um time, uma matilha), uma vez, com um nome que nenhum conteúdo escreve; o `is_(&"<família>")` vale para a Tag e o seu host, e a cadeia do conteúdo segue valendo. `Tag.group()` diz qual. [D] 2026-12-16 (D55, "ok"): `join_group` e `group`, e não `join` e `joined` como o sw1 sugeria: `join` sozinho lê como entrar numa partida, e `family` já é, no `God.things.family(id)`, os herdeiros de um molde. A lib não a salva, e o `clone()` não a leva. |
| 7 | [P] (D50, tcs:R8) Um script sem fonte, como os de um jogo exportado (`script_export_mode=2`), tem os métodos lidos do script compilado: os que ele mesmo declara, de `get_script_method_list()` menos os do script base, sem os `@<prop>_setter` e `_getter`. Com fonte, a leitura segue pela fonte, e as respostas são as mesmas. |
| 8 | [D] 2026-12-16 (D51, sw1:R20) O teste em dois passos é da D5Star: base + 2d5* contra a dificuldade diz se conseguiu; só então força + 2d5* diz quanto rende, o prêmio mais um por `step` inteiro (o grau do dado quando não diz), nunca abaixo de 0 e só se passar do que resiste (0, ou o outro lado, que rola em `attempt_versus`). Quem falha o primeiro não rola o segundo. `D5.attempt`, `D5.attempt_versus`, e os mesmos no `Dice` e na `Match`. |
| 9 | [D] 2026-12-16 (D52, sw1:R21) O estoque que volta sozinho é da D5Star, não da H3X4X: um `Box` com `refill` enche por ele a cada passo, nunca além do `max`; o passo é o fim de cada turno da `Match`, em cada Thing dela, antes dos efeitos contarem, ou `Box.refill_all(thing)` no tique de um jogo sem turno. Sem `refill`, nada muda; um `refill` que não é número o boot diz. |
| 10 | [P] O rally prova os dois (D49, D51, D52): o embalo herda metade de um impulso, o fôlego da raquete é um `Box` com `refill`, e o esticão é o teste em dois passos. A partida e o bench foram gravados de novo (76488 eventos; o tempo por evento da lib é o mesmo, 46 µs na base e no D49; o rally faz mais trabalho). |

## 23. A transição do Flow (D53, tcs:R9, 2026-12-16)

O tcs caiu na build exportada ao trocar de cena dentro do `body_entered` da porta da escola (J108). Para não cair, fez
uma cortina sua e pediu à cabeça. O autor: "eu acho a cortina uma transição pcs. então o flow generico tem q ter uma
transição default e permitir injetar transições"; "ja que o flow controla pros jogos / modulos, ele tb fica com essa
responsa e os modulos so injetam comportamento eventualmente".

| # | Decisão |
|---|---|
| 1 | [D] 2026-12-16: a transição é do `Flow`: uma padrão, e as que um módulo injeta. A cobertura fica na frente de tudo, o HUD também, e a cena guarda o próprio estado nos Records do `The`. |
| 2 | [D] 2026-12-16 ("1 ok 2 ok"): três peças cobrem quase tudo: a cor que entra, uma máscara num shader só e a cobertura que desliza. As oito da lib são só dados, e a padrão é o `fade` de 0,25 s. |
| 3 | [D] 2026-12-16 ("ok pros 3"): a cortina da lib se chama `curtain`, e o tcs apaga o seu `Thing.curtain` ao tomar a tag. O relógio se chama `clock_wipe`, porque o `clock` é um sentido do tcs. A primeira cena também abre saindo da cobertura. A versão é 0.23.0. |
| 4 | [P] A troca acontece num quadro do processo, depois do fechamento, nunca no passo de física do `go()`. Um `go()` no meio de uma troca é ignorado, como antes. |
| 5 | [P] A `Transition` é uma Thing nativa, como o `Driver`. Ela é a padrão que lê os dados, e `close` e `open` são os seus `OPEN_HOOKS`, para a do módulo com script. |
| 6 | [P] O shader é `cover.gdshader` do módulo da lib, achado pelo `Drive` como qualquer conteúdo: um módulo pode trazer o seu com o mesmo nome. A `Transition` não chama o `God`, que está numa camada acima. |
| 7 | [P] Uma saída é um texto, como antes, ou `{ "to", "with" }`. O fluxo nomeia a sua em `"transition"`. O `TransitionValidator` avisa no boot de um campo errado e de um nome que não é Transition. |
| 8 | [P] O `Flow` troca a cena por `_swap(packed)`, um método só; o teste o troca para pôr a cena debaixo de si, sem derrubar o runner, que é a cena corrente. A suíte agora espera um teste que leva quadros. |
| 9 | [P] O rally ganha a abertura, o nome por 1,2 s, e entra na quadra pela cortina. Ele também traz duas Transitions de módulo: o `telao`, com script, e o `degrade`, com imagem. |

## 24. O diálogo (D54, tcs:R7, 2026-12-16)

O tcs fez o seu diálogo no J97, o robô da cabine da Super Calculadora, e pediu à cabeça. O autor: "a gente ja faz
minimamente uma thing dialogo. Vamos propor a thing dialogo aqui e depois eu subo pra d5star pq dialogo certamente é
intra games".

| # | Decisão |
|---|---|
| 1 | [D] 2026-12-16 ("1k 2k 3k 4k 5k 6k"): a Thing se chama `Dialog`, e o tcs apaga a sua. A lib não desenha a conversa: a caixa é do jogo. A fala fica no dado como o jogo a escreve, e o jogo a traduz (`Lang.text`) e preenche as marcas. O D54 entra na 0.23.0 com o D53. |
| 2 | [D] 2026-12-16: os fatos chegam pelo `use(fatos)`, uma lista de palavras; o diálogo não lê os Records do `The`, que está numa camada acima. |
| 3 | [D] 2026-12-16: os tipos que cobrem quase tudo entram já: o bordão sorteado (`greeting`), o linear, o menu, o ato (`do`, `stay`), o que depende do estado (`when`, `unless`, `first` como lista), a memória (`once`) e quem fala (`who`). O teste de perícia (`try`) fica para depois. |
| 4 | [D] 2026-12-16, a pergunta do autor: com esta release, o tcs põe o palhaço da escola pedindo trinkets aleatórios em troca de canjica e rapadura. A conversa é do `Dialog`; o sorteio do trinket (o sorteio de família da lib), o Record do pedido, os fatos e a recompensa são do jogo. |
| 5 | [P] `goto` e `do` juntos devolvem o ato e viram a página, e a conversa segue. Sem `goto`, o ato fecha, a menos que a escolha fique (`stay`). Uma página sem escolhas termina em `"close"`. |
| 6 | [P] O `once` guarda a escolha tomada pela página e pelo lugar dela entre as escritas, no dado do diálogo (`used`): ela se salva com ele, e cada diálogo criado guarda a sua. |
| 7 | [P] O `Dialog` é uma Thing nativa, como o `Driver` e a `Transition`, e muda só o próprio estado, pelos verbos `use`, `step` e `close`. |

## 25. O postulado: o Python dos jogos em Godot (2026-12-17)

A seção 1 já dizia "eu to programando uma espécie de \"python\". os meus .py na verdade são jsons". No plano do D60 (o id
de uma Thing é a cadeia inteira), depois de ver como o Python, o RimWorld e o Qud dão nome às coisas, o autor fez disso
o postulado da lib: "eu quero ser pro gaming creation em godot oq o python é pra o software creation. o meu .py é um
.json. entao isso precisa ser registrado como postulado da d5star. entao a gente tem q usar as mesmas teorias que o
python usa". E o porquê: "pensa que vem alguem do \"mundo\" criar jogos com a d5star. A chance que esse cara conheça
python é grande. A chance que, se a lib tiver uma sintaxe parecida com python, ele vai ter mais chance de ter sucesso e
os agentes codando a lib vao entender mais facil, ja que existe uma analogia direta com o python".

| # | Decisão |
|---|---|
| 1 | [D] O postulado: a D5Star quer ser, para a criação de jogos em Godot, o que o Python é para a criação de software. O `.py` da D5Star é um `.json`. |
| 2 | [D] O Python é a principal referência de como lidar com as Things de primeira classe (o nome, a identidade, a herança, o espaço de nomes, os nomes especiais), "mas no contexto arquitetural oferecido pelo godot, com a comunicação desacoplada baseada em evento". Onde a lib precisa decidir como uma Thing se chama, se acha ou se descreve, a primeira pergunta é como o Python faz. |
| 3 | [D] O que a lib acrescenta ao Python: "o nosso \"python\" tem alguns atributos que permitem a construção rapida dos modulos (jogos), e os jogos já saem de fábrica com seus objetos nativos se \"comunicando\" e fazendo outras coisas por debaixo dos panos (framework things / species)". |
| 4 | [D] A direção dos nomes especiais: "a gente pode ter um __name__ e __qualname__, no sentido de usar \"dundies\" (double undies) da mesma maneira que o python usa". [P] A forma exata (quais nomes, e onde eles valem) se decide no plano do D60. |
| 5 | [D] A analogia: "o object e o type do python são de certa forma o nosso Thing/Specie (pelo menos parece pra mim)". Conferida na linha 10. |
| 6 | [P] O RimWorld e o Qud seguem como referência do que é próprio de jogo (os mods, o save, o conteúdo compilado na carga, seção 18); quando eles e o Python discordam sobre uma Thing de primeira classe, vale o Python. |
| 7 | [D] 2026-12-17 ("1k"): os dunders são fatos que o motor escreve, e nunca se escrevem no conteúdo: um `__x__` num JSON para o boot. Os verbos (`is_`, `has_`) ficam como são. São três famílias que não se misturam: `_x` é da Godot e do privado, `x_` são os thing methods (seção 17), `__x__` são os fatos do motor. Conferido na Godot 4.8: o GDScript aceita os nomes sem erro nem aviso, e o motor só usa um (`PackedDataContainer.__data__`). |
| 8 | [D] 2026-12-17 ("2k", "6 sim"): `thing_id` vira `__name__`, e ao lado dele entra `__qualname__`, a cadeia inteira, que é a identidade; `ancestor` vira `__base__` e `lineage()` vira `__mro__`, os dois com a cadeia inteira. O `proper_name` segue como a identidade de uma Thing criada. [P] Sem apelido para os nomes antigos, pela regra da seção 7. |
| 9 | [D] 2026-12-17 ("3k", "8k"): uma referência é um caminho, como no Python: a primeira palavra se acha por escopo, do mais perto para o mais longe, e o resto desce pelos filhos. O caminho inteiro tem de apontar para uma Thing só; duas candidatas à mesma distância são erro, com as candidatas. O código das libs escreve o caminho absoluto, que nunca fica ambíguo. [P] A ordem do escopo: a própria Thing, o que ela herda, o módulo dela, os que ele requer, a lib. |
| 10 | [D] 2026-12-17 ("4k"): o mapa é `object`/`type` = `Thing`/`ThingType`; a Species é o atributo (o valor tipado) e a Mechanic é a função, como na seção 1. |
| 11 | [D] 2026-12-17 ("5k"): o que mais se importa do Python vira um pack depois do D60 (P40): a `doc` e a inspeção de uma Thing, o "você quis dizer", o tutorial e o Zen. |
| 12 | [D] 2026-12-17 ("7k"): `family()` segue com o nome, por ser verbo, e passa a devolver as cadeias inteiras. |
| 13 | [D] 2026-12-17 ("/f", o plano refeito do D60): a chave da tabela de um tipo (`KindDef`) é o nome curto; só as Things que repetem o nome dentro do tipo ganham o caminho mais curto que as separa (`polka.light`, `baiao.light`). |
| 14 | [D] 2026-12-17: quem lê do conteúdo uma referência passa a Thing que a escreveu, `God.things.create("light", perto)`, para o escopo valer também no código dos jogos, não só nos campos que a lib conhece. Sem `perto`, o escopo começa no módulo. |
| 15 | [D] 2026-12-17: o D60 é um release que quebra e sai como 0.24.0, depois de "A cortina" (0.23.0) e da w4v3s 0.6.0 fecharem com as notas do autor. O D56 vai junto, em cima do D60, e a w4v3s mantém a mescla do molde dela até a 0.7.0. |
| 16 | [D] 2026-12-17: o save grava a cadeia inteira (`__qualname__`), como no RimWorld o save grava o `defName`; é aviso no plano de ação dos jogos, porque quem grava são eles. |

## 26. As camadas e as peças: o mapa-alvo (2026-12-17)

O autor releu o código depois do D60: "Achei a thing muito cheia, com muitas responsabilidades novas [...] chegou num
ponto que da pra modularizar ainda mais a thing básica [...] A minha sensação foi que eu perdi um pouco a noção e o
controle das camadas. Drive, God, The, Things. Apareceram muitos caras novos, e como eu nao estou modularizando
manualmente vendo tudo, sinto que perdi o controle. Então já que estamos fazendo esse refactory pra D5Star ser pro godot
oq o Python é pra o C, vamos com muita calma e nivel de detalhe, sem pressa." Os jogos ficam na última versão publicada
da D5Star e da w4v3s até o refactor acabar. Nada desta seção está construído: é o mapa que o código vai seguir, uma peça
por vez, com a suíte verde entre elas.

O que a leitura mediu (na branch do D60): `thing.gd` 798 linhas e cinco trabalhos (ouvidos e rota 209, árvore 137, nome
91, dados 89, papéis 50); `DefManager` 752; `ThingCatalog` 644; `Drive` 519, com 48 funções; `Content` 439, com três
trabalhos (o formato do id, a mescla, e desde o D60 o índice dos nomes, como estado `static`). O teste de camadas só
mede a direção, e ela está respeitada; ele não vê uma camada engordar.

| # | Decisão |
|---|---|
| 1 | [D] `ThingType` vira `Type`: "python é object e type, o nosso é thing e thingtype. Nao poderia ser so Type?". O par é `Thing` e `Type`, como `object` e `type`. Cada elo da cadeia de um id é um `Type`; a primeira palavra é o **root type** ("\"root type\" é legal"). |
| 2 | [D] `Species` vira `Field`: "Eu tinha feito essa escolha la atras e pra mim parecia inteligente pelo contexto q tava (acho que do scrap tribes). mas o nome universal pra esse pattern é field." O `Type` é o tipo de uma Thing inteira; o `Field` é o tipo de um campo dela (no Python, o descritor do atributo). |
| 3 | [D] O que é igual para todas as instâncias de um tipo mora no `Type`: os dunders, a cadeia, o `has`, o `is`, os ouvidos escritos no `listens`. A `Thing` fica com a instância: os dados, a árvore, enviar e receber. |
| 4 | [D] Entra a camada da **linguagem**, entre o disco e o objeto: "camada linguagem é oq permite a camada objeto acima. perfeito." Ela sabe como o conteúdo é escrito e não sabe o que é uma Thing. O `Type` fica no andar da `Thing` (a herança combina cada campo pelo `Field` dele, que é uma Thing), como `object` e `type` nascem juntos no Python. |
| 5 | [D] As camadas, renumeradas ("renumera como achar melhor"): 0.0 disco, 0.1 linguagem, 0.2 objeto, 0.3 God, 0.4 The e I18n, 1.0 as telas, 1.5 o módulo da lib. |
| 6 | [D] Um jogo é construído da camada do objeto para cima, nunca abaixo: "tudo é acessado por God e a camada de objeto, nunca abaixo disso." As ferramentas são livres, como os builtins do Python: `Log`, `D5`, `Kept`, `SeedRng`, `Lang`. |
| 7 | [D] Uma pergunta, uma porta: as perguntas de conteúdo saem do `Drive` e ficam em `God.things`; os módulos ganham a porta `God.modules`. |
| 8 | [D] Oito peças no lugar de quatro: `Content` vira `Id`, `Merge` e `Names`; `DefManager` vira `DefReader`, `DefLayers` e `DefDatabase`; `ThingCatalog` e `ThingAssembler` viram `TypeTable` e `ThingFactory`. |
| 9 | [D] A skill `/d5` (`Gaming/.claude/skills/d5`), só leitura, confere o código contra este mapa: os arquivos da lib acima do teto de linhas e, nos jogos e nas libs, toda chamada abaixo da camada do objeto, com a porta certa. O Flow a chama pela seção de validação do `.claude/flow.md`, sem mudar as skills do Flow. |
| 10 | [P] O teto é 4k tokens por arquivo da lib (caracteres ÷ 4), a mesma régua do canon (`files_over_4k_tokens`), para o workspace ter uma medida só. O autor perguntou de onde vinham as 500 linhas da primeira proposta: eram um número redondo da cabeça, sem estatística. Hoje cinco arquivos passam: `manager/def.gd`, `thing.gd`, `catalog.gd`, `drive.gd`, `content.gd`. |
| 11 | [D] A chave `"species"` de uma Thing vira `"fields"`, e os ids `Species.<nome>` viram `Field.<nome>` ("1k"). |
| 12 | [D] O `KindDef` sobe para a camada do objeto ("2k"): os jogos já o estendem para dar mais a um root type. **Mudou no D67 (linha 37):** o `KindDef` fica na linguagem e é livre para o jogo. |
| 13 | [D] A ordem de construção ("vai oq vc achar melhor"), uma peça por vez, cada uma numa branch em cima da anterior, com a suíte e o bench verdes entre elas: D64 os nomes, D65 o `Content`, D66 o `DefManager`, D67 a camada e as portas, D68 o catálogo, D69 a `Thing` e o `Type`, T26 o teto na suíte (P42). |
| 14 | [D] 2026-12-18 Uma forma só para o id (D70): "uma epoca o id era full snake case. dai chegou um momento [...] que foi necessario começar a ter o CamelCase pra significar essas classes raizes [...] Então eu sou a favor agora de ficar só com uma forma. Qual o ponto de hibrido?" O id na memória, nas tabelas, no save e nas mensagens é o mesmo do conteúdo, `Thing.raquete.esquerda`, `MapTemplate.ilha`; o snake case fica só nos nomes de arquivo e de pasta, como no Python (`map_template.py` guarda a classe `MapTemplate`). Somem a conversão `key`/`written` e a memória das duas grafias. Os nativos se chamam como as classes: `Thing`, `Mechanic`, `Event`, `Field`. |
| 15 | [D] 2026-12-18 A maiúscula é sintaxe (D70): "a presença do inicio como Maiuscula pode ter significado sintatico na nossa lib". Uma palavra com maiúscula é um root type, e só a primeira palavra de um id pode ter uma (no Haskell o tipo é maiúsculo por regra; no Python, por convenção; o JSON não tem `class`, e a maiúscula faz esse papel). A maiúscula prende o caminho na raiz: numa referência (`has`, `is`, `create`), `Groove.polka.light` é absoluto, sem busca, e `polka.light` ou `light` são achados pelo escopo (linha 3 da SPEC 25); num ouvido (`listens`, `is_`), `Event.compasso.fim` é só aquela Thing, e `compasso.fim` ou `fim` toda cadeia que termina assim. Isso desfaz a diferença entre `listens` e `is_` que o D60 deixou (SPEC 25, linha 20, na branch do D60). |
| 16 | [D] 2026-12-18 As tabelas de Things têm o nome do root type, `MapTemplate`; as tabelas de dados, que não são tipos (`rules`, `directories`), continuam em minúscula, como um dicionário no nível do módulo no Python. |
| 17 | [D] 2026-12-18 O molde de um root type é o próprio root type (D56): `{ "id": "Genre", "tempo": 120 }` dá os dados a toda `Genre.<...>`, como `class Genre: tempo = 120`; a convenção `Genre.genre` sai. |
| 18 | [D] 2026-12-18 O D70 vem antes do D65, em cima do D64, para o `Id` nascer sem `key` e `written`. |
| 19 | [D] 2026-12-18 O plano do D70 ("/f"): um `KindDef` toma o nome do arquivo, `map_template.gd` é `MapTemplate`, porque o guia de estilo da Godot pede arquivo em snake case, como o Python; uma maiúscula depois da primeira palavra para o boot, em vez de ser corrigida em silêncio; a dica do snake case vindo do código entra já; o `format_attr`, que põe em minúscula o texto de um valor, fica para depois (S1). |
| 20 | [P] Como funciona (D70, `feature/D70-uma-forma-so`): `Content.key`, `written`, `type_key` e `typed` saíram; `is_absolute` (a primeira letra é maiúscula) e `matches` fazem o trabalho. As nativas e as tabelas guardam o nome exato. O único lugar da conversão é o disco: o nome de um arquivo vira o root type por `Content.type_of_file` (`map_template` → `MapTemplate`). |
| 21 | [P] Desvio: saiu a regra "uma Thing com o nome de uma nativa é erro". `Thing.mechanic` mora ao lado do root type `Mechanic`, separados pela maiúscula, como no Python uma variável `list` não é a classe `list`. |
| 22 | [P] Desvio: uma declaração de `Ref` continua escrevendo o alvo em minúsculas (`"biome"`, no `refs.json` do sw1); `Refs.def_of` o lê como o root type (`Biome`). Não muda nada nos jogos; a forma única nas declarações fica para o D71 (era o D66; SPEC 26, linha 29), que mexe nos Defs. |
| 23 | [P] O `is_` com ponto (`e.is_("Event.tick")`, em todo evento do rally) guarda a resposta por caminho e cadeia até o próximo boot. O bench do D70 ficou igual ao do D64, medidos lado a lado (4.707 contra 4.733 ms); a máquina dá hoje 1,19× a mediana guardada nos dois, então a mediana não foi regravada. |
| 24 | [P] Medido: as 1.024 referências do conteúdo dos quatro projetos (d5star, w4v3s, sw1, pf, tcs) acham a mesma Thing pela regra nova, e nenhum id deles tem maiúscula no meio. |
| 25 | [P] Como funciona (D65, `feature/D65-id-merge-names`): o `Content` saiu, e entraram três classes em `resources/content/`, cada uma com um trabalho. O `Id` lê o id e não guarda nada (`DOT`, `name_of`, `parent_of`, `matches`, `is_absolute`, `capital_inside`, `type_of_file`, `with_capital`). O `Merge` é a mescla e os operadores, que continuam `static` porque são a gramática do conteúdo, registrada no boot. O `Names` é o índice dos nomes e o escopo, um objeto, sem nada `static`. |
| 26 | [P] Quem tem um `Names`: cada `DefManager` tem o seu, e o `Drive.names()` dá o do jogo, porta provisória até o D67. A cada troca de módulo, o hub entrega esse índice ao catálogo antes da validação, e o `NamesValidator` lê pela mesma porta. Um catálogo feito à parte tem o seu, então um tipo que ele aprende em runtime não chega ao do jogo. Saíram `Content.use`, `index_of` e a flag `publishes`. |
| 27 | [P] Desvio do plano: o teste `test_an_id_reads_the_same_warm_or_cold` não entrou, porque depois do D70 o `Id` não tem memória. No lugar dele entrou `test_a_catalog_apart_learns_its_own_names`. |
| 28 | [P] Medido: suíte 283/0; bench 1,09× a mediana guardada; a `/d5` tem quatro arquivos grandes, um a menos que no D70, porque o `content.gd` saiu e as três classes novas ficam abaixo do teto (`id.gd` 71 linhas, `merge.gd` 194, `names.gd` 110). |
| 29 | [D] 2026-12-18 O plano do D66 ("/f"): o `DefManager` fica como o serviço fino do `Drive`, com as portas e as constantes de hoje, e o destino dele se decide no D67; a forma única nas declarações de `Ref` não entra no D66, que é refactor puro, e vai para o D71; a medição lê o conteúdo dos jogos pelo caminho absoluto, sem escrever neles. |
| 30 | [P] Como funciona (D66, `feature/D66-def-em-tres`): três peças em `resources/manager/`, cada uma com um trabalho. O `DefReader` lê o disco e confere o formato (os scripts dos Defs com o JSON ao lado, os `system/` dos módulos, as coisas com caminho, rank, módulo e cadeia) e não monta nada; é dono das `KEY_*` e do `GONE`. O `DefLayers` junta as camadas sem tocar o disco: `provide` e `layered_def` fazem o Def com os overrides, e `place(read, db)` põe cada coisa no `KindDef` da sua raiz. O `DefDatabase` guarda e responde (`thing`, `layers`, `thing_names`, `paths_of`, `get_def`, `list_ids`, `errors`, `error_paths`) e é dono do `Names`. Como no Python: o finder e o loader do `importlib`, o MRO, o `sys.modules`. |
| 31 | [P] O `DefManager` ficou com 120 linhas: configura, e no `scan` e a cada módulo cria um `DefDatabase` novo, lê, monta, e só então troca. As portas repassam ao banco de agora, e `database()` o entrega; as `KEY_*` e o `GONE` continuam com o nome de hoje, porque o sw1 e o `test_guide` os leem. Os erros juntam os do reader antes dos das camadas, a mesma ordem de antes; o `push_error` de cada linha diz a peça (`[DefReader]`, `[DefLayers]`). |
| 32 | [P] Desvio: o `def_layers.gd` tem 4.794 tokens (418 linhas) e entrou na lista dos arquivos acima do teto, no lugar do `def.gd` (8.284); o plano dizia que nenhuma peça nova entraria. São 3.328 tokens de código e 1.466 de comentário. Fica para o autor decidir (o relatório do D66). |
| 33 | [P] Medido: suíte 287/0 (quatro testes novos); o bench do D66 é igual ao do D65, lado a lado (0,95× a mediana guardada, duas vezes cada); a saída do `DefManager` sobre o conteúdo do rally, do rally_turbo, do sw1, do pf, do tcs e da w4v3s, 19.570 linhas com 3.866 coisas, os Defs, os erros e os nomes, é a mesma do D65 byte a byte. A demo não tem Defs providos, então essa parte ficou com os testes (`test_defs`, `test_modules`). |
| 34 | [D] 2026-12-18 O plano do D71 ("/f"): um alvo em snake case **para o boot** e diz como escrever, como o id sem tipo do D19; o nome da declaração continua o do arquivo do tipo (`Ref.map_template`), e as anotações morando no próprio tipo (`{ "id": "Biome", "refs": {...} }`, o `__annotations__` do Python) ficam como sugestão para o D56; o `refs.json` da w4v3s vira item no roadmap dela, e o do sw1 entra no plano de ação da 0.24.0. E a pergunta aberta do D66: o corte do `def_layers.gd` fica para o D69 e o T26. |
| 35 | [P] Como funciona (D71, `feature/D71-alvo-do-ref`): o `Refs.target` toma o alvo como está escrito; o `def_of` serve só para o nome da declaração. `Refs.written_as("biome")` dá `"Biome"` quando esse é uma tabela de coisas, e `""` para um alvo certo, para `class`, para um Def de dados e para uma palavra que não é tabela. O `RefsValidator` põe o alvo em snake case no que para o boot: `ref 'Lado': oposto writes 'lado': write 'Lado' (D71)`, sem o aviso de "holds no Things", que tiraria a conferência do campo em silêncio. |
| 36 | [P] Medido: suíte 290/0 (três testes novos); bench 1,05× a mediana guardada, contra 1,10× do D66 rodado logo depois; os 58 alvos do rally (2), do sw1 (47) e da w4v3s (9) acham o mesmo Def pela regra antiga e pela nova, todos tabelas de coisas, e os 56 em snake case recebem a dica certa. A suíte caiu três vezes dentro do `test_threads` (o Godot fecha sem mensagem), no D71 e no D66; sozinho o arquivo passou quatro vezes, e a quarta rodada inteira passou. |
| 37 | [D] 2026-12-18 O plano do D67 ("1k 2k 3k 4k"): o `KindDef` e o `Def` ficam na camada da linguagem, porque quem monta as tabelas (`DefLayers`) é dela, e entram na lista do que um jogo pode nomear e estender (muda a linha 12); o `God` inicia a linguagem (`DefManager.start()`), sem autoload novo; os testes da lib continuam trocando de módulo pelo `Drive`, porque testam a lib por dentro, e o `God.modules` é a porta dos jogos; a pasta é `language/`, na raiz, ao lado de `thing/`. |
| 38 | [P] Como funciona (D67, `feature/D67-camada-da-linguagem`): treze arquivos saíram de `resources/` para `language/` (`id`, `merge`, `names`, `operator` e `operators/`, `def`, `kind_def`, `refs`, `def_manager`, `def_reader`, `def_layers`, `def_database`), e o `tests/layers.json` tem 0.0 disco, 0.1 linguagem, 0.2 objeto, 0.3 God, 0.4 The e I18n. O `Drive` não cria o `DefManager`: `DefManager.start()`, chamado pelo `God` ao subir, configura o serviço pelo `Drive.settings()`, registra os operadores da mescla, entra nos serviços do `Drive` (`Drive.add_manager`, que o liga à troca de módulo antes do próprio `Drive`) e lê os Defs do jogo. As camadas abaixo do `God` leem `DefManager.current()`, que nunca é nulo. |
| 39 | [P] As portas: saíram do `Drive` `def`, `defs`, `def_errors`, `paths_of`, `thing`, `layers`, `thing_names` e `names`; `God.things` ganhou `def`, `defs`, `errors`, `paths_of`, `names` e `merge`, ao lado de `content`, `data`, `layers` e `type_of`; `God.modules` é o `ModuleHub`, com `activate`, `active`, `list` e `skipped`, que repassa ao `Drive`, dono dos módulos. O `Drive` larga um mod quebrado (D29) perguntando a cada serviço `broken_by_path()`, que o `D5Manager` responde vazio e o `DefManager` com o que não pôde pôr. Ficam no `Drive`, por serem disco: `is_native`, `natives`, `script_by_id`, `read_content`, `list_all_content`. O `Record` perdeu o `_def` e o `def()`, que ninguém preenchia em nenhum projeto. |
| 40 | [P] Desvios do D67: a porta de trocar de módulo se chama `God.modules.activate(id)`, não `set`, porque `set` é método de todo objeto da Godot; o teto de linhas da casca do `DefManager` no teste passou de 150 para 200, porque ela agora é também o serviço da camada (159 linhas); só o `def_reader.gd` da linguagem pode tocar o disco, e o teste do disco o nomeia. E um conserto do D70 entrou na mesma branch: o cache dos caminhos do `is_` (`Thing._path_ends`) era uma tabela comum escrita por várias threads, e derrubava o Godot dentro do `test_threads` (quatro de cinco rodadas da suíte inteira); virou um `Kept`, que fecha depois do boot. É a sugestão S1 do D71, resolvida. |
| 41 | [P] Medido (D67): suíte 293/0 (três testes novos), cinco rodadas seguidas sem queda depois do conserto; bench 1,00× a mediana guardada; o teste de camadas verde com os números novos, sem nenhuma chamada para cima; a saída das definições sobre o rally, o rally_turbo, o sw1, o pf, o tcs e a w4v3s (19.570 linhas) é a do D66, fora o caminho do script do `KindDef`, os quatro alvos do rally que o D71 mudou e o conteúdo que o pf mudou no dia; a `/d5` tem quatro arquivos acima do teto, com o `drive.gd` em 4.679 tokens (era 5.121). |

### O mapa

| Camada | O que sabe | Classe | Uma responsabilidade | Vem de |
|---|---|---|---|---|
| 0.0 disco | arquivos | `Log`, `D5`, `Kept`, `SeedRng`, `Lang` | ferramentas, livres para todos | não mudam |
| | | `Drive` | a porta do disco: boot, settings, arquivos do jogador, mídia | perde as perguntas de conteúdo |
| | | `ModuleManager`, `PathManager`, `AssetManager`, loaders, parsers | módulos, caminhos e assets | não mudam |
| 0.1 linguagem | como o conteúdo é escrito | `Id` | o formato do id: nome, pai, root type | `Content` |
| | | `Merge` | a mescla e os operadores (`"+1"`) | `Content` |
| | | `Names` | o índice dos nomes e a busca por escopo, sem `static` | `Content` (a parte do D60) |
| | | `DefReader` | lê os arquivos e confere o formato | `DefManager` |
| | | `DefLayers` | as camadas e os patches dos mods | `DefManager` |
| | | `DefDatabase` | guarda as definições prontas; é dona do `Names` | `DefManager` |
| | | `Def`, `KindDef`, `Refs` | a tabela de um root type e os campos que nomeiam Things | não mudam |
| 0.2 objeto | o que é uma coisa viva | `Type` | o que é igual para todas as instâncias | `ThingType` e parte da `Thing` |
| | | `Thing` | a instância: dados, árvore, enviar e receber | 798 linhas, para umas 500 |
| | | `TypeTable` | monta os tipos, resolve a herança, acha o script | `ThingCatalog` |
| | | `ThingFactory` | fabrica as instâncias: protótipo, clone, montagem | `ThingCatalog`, `ThingAssembler` |
| | | `Field`, `Tag`, `Effect`, `Event`, `Mechanic`, o canal | como hoje | `Species` muda de nome |
| 0.3 God | os serviços do jogo | `God.things` | a única porta do conteúdo e das Things | ganha as perguntas do `Drive` |
| | | `God.modules` | escolher e listar os módulos | novo |
| | | `God.rules`, `God.media`, `God.saves`, os validadores | como hoje | não mudam |
| 0.4, 1.0, 1.5 | | `The`, `I18n`, as telas, o módulo | como hoje | não mudam |

### O que o mapa ainda não decide

- [P] Os sorteios (`family`, `pick`) saem do `God.things` para junto do `Drawing`; falta ler o `Drawing`.
- [P] Se algum jogo muda o `listens` por instância, parte dos ouvidos não pode ir para o `Type`.
- [P] A camada do `Record`.
- [P] A palavra `"type": "int"` dentro de um `Field` é um terceiro uso de "type".
- [P] No conteúdo dos `Ref` já existe uma chave `"fields"`, com outro sentido da nova chave `"fields"` de uma Thing.

## 27. A revisão da Thing, do Event e do Mechanic (P43, 2026-12-18)

O autor trouxe uma revisão feita só por leitura, "sem rodar nada e sem ver ThingCatalog, Tag, Effect, Id nem Channel", com
o método: "Trate cada item como hipótese: escreva primeiro um teste que falhe. Se ele não falhar, não mexa no código e me
diga por quê. Um commit por item, rodando a suíte inteira a cada um." Os itens são o D72 a D78 e o T27 do roadmap. Uma
sonda rodou os testes das seis hipóteses antes de qualquer conserto (`.flow/probes/test_review_probe.gd.txt`, fora do git,
com outro nome que `.gd` para o teste de camadas não a ler como arquivo da lib): as seis falharam, a do D77 só com dois
nomes iguais no mesmo módulo.

| # | O quê |
|:-:|---|
| 1 | [D] 2026-12-18 (D72, "/f" ao plano): o host de cada entrada da rota fica numa lista ao lado da rota, não no dicionário `_via` que a revisão sugeria; o mecânico movido para um host por onde o evento já passou não ouve este evento ("o segundo não pode ouvir"); o caso mais fundo, o host do mecânico sair da árvore depois de já ter ouvido, fica de fora. |
| 2 | [P] A regra (D72): um evento chega a uma Thing pelo host que a tinha quando ele passou por ali. Tirada desse host, ou movida, antes da vez dela, ela não ouve por esse caminho, e não fica marcada como alcançada, então ainda pode ouvir por outro. Mandada na mão, `now()` ou `later()`, ouve onde estiver. |
| 3 | [P] Como funciona (D72, `feature/D72-fora-do-host-nao-ouve`, em cima do D67): `Event._via` é uma lista do tamanho de `_ahead`. O `_walk` põe o host ao lado de cada filho que empilha e, na vez de cada entrada, pula a que tem host e já não está nele (`at.host != via`); `now()` e `later()` empilham com `null`; `hold()` e o fim do `_send` esvaziam as duas listas, então um evento guardado segue sem segurar nenhuma Thing do caminho por elas. |
| 4 | [P] Medido (D72): antes do conserto, os dois testes novos de `test_listens` deram `["sem host"]` (o removido ouviu com host nulo) e `["sala"]` (o movido ouviu com o host novo); depois, `[]` nos dois, com o controle (o mecânico deixado no lugar ouve) e a guarda (movido e avisado com `now`, ouve uma vez pelo host novo) passando antes e depois. Suíte 295/0. Bench, D67 e D72 alternados cinco vezes: o D72 ficou 2,6% a 3,0% acima em três pares, 4,4% abaixo num, e um par saiu com ruído; a máquina estava lenta na medição (o próprio D67 deu de 1,07× a 1,69× a mediana guardada), então o número absoluto não vale. |
| 5 | [P] Aberto (D72): o custo por evento é uma escrita por filho empilhado e uma leitura de `host` por entrada. Dá para pagar a leitura só quando alguma Thing entrou ou saiu de um host durante o walk (um contador); não foi construído. |

## 28. A saída de uma Thing: o `self_destruct` e a remoção preguiçosa (D81, 2026-12-19)

Nasceu do D72. O autor perguntou "quem tiraria uma thing de um host que nao o host? pra que essa proteção?", leu o caso do
`death.gd` do sw1 (um mecânico que chama `world.drop(me)`, e o universo tira os mecânicos do scrapper no meio do evento de
dano) e trouxe o desenho. O defeito é uma fila feita antes da hora: o evento lista quem vai ouvir dentro de uma Thing antes
de chamar o primeiro, e quem sai no meio continua na lista.

| # | O quê |
|:-:|---|
| 1 | [D] 2026-12-19: "ja ta errado no 'ele chama world.drop(me)' pq isso é acoplamento, e as things só deveriam se comunicar por eventos". Confirma a linha 3 da seção 6 (ler outra Thing é livre, mudar é só em si mesma, todo o resto é evento), que era proposta. No sw1, 86 de 136 mecânicos chamam o universo direto (395 chamadas, a maioria leitura); cerca de 22 chamam um verbo que o muda (contagem por uma lista de verbos escolhida à mão). É dívida do jogo, para o plano de ação da 0.24.0. |
| 2 | [D] 2026-12-19: "nao eh o unvierso q tira as mecanicas da thing certo, eh o proprio host q tem q tirar suas things". O autor depois aceitou ("/f") que a Thing saia inteira, sem tirar o que tem dentro: quem está fora da árvore já não ouve o universo, porque um evento começa na raiz da árvore de quem envia e desce. |
| 3 | [D] 2026-12-19, o desenho do autor: "o evento de 'morri' é lore do jogo, mas alguem tem q transformar 'morri' em 'sai da arvore do godot' (outro evento) [...] vou chamar de eventos destrutivos. [...] o _self_destruct() tem q (1) resolver os eventos ativos - passar quem tem q passar - bloquear quem tem q bloquear - aqui vem a responsabilidade do death nao propagar pro sangra, já que ele entrou em self_destruct. (2) enviar mensagem pro host que estou me destruindo (3) me destruir. se o inimigo atacou o coração da thing, a thing morreu mas nao necessariamente o corpo morreu, há do corpo ainda calcular a sua morte, então eu acho q a propagação ta certa. Dai o host com o evento de self destruct da sua thing, processa oq fazer." |
| 4 | [D] 2026-12-19 ("/f" às quatro perguntas do desenho): (a) sem conversor na lib, quem calcula a morte chama o `self_destruct()` da própria Thing, depois de enviar o lore e ver que ninguém o segurou; (b) o aviso vai só ao host direto, e cada host decide se emite o seu; (c) a Thing sai inteira; (d) os nomes são `self_destruct()`, `destructing` e `Event.self_destruct`. |
| 5 | [P] As três regras: o lore decide e a estrutura executa (`died` pode ser segurado, a saída não tem veto); um evento não entra numa Thing que está saindo, só o aviso da saída dela; o aviso vem antes da saída, com a Thing ainda no host, como o `_on_detach`. |
| 6 | [P] O passo 1 é remoção preguiçosa ("lazy deletion"), aceita pelo autor ("blz entao me mostra o desenho do nosso lazy deletion"): a Thing só se marca, e cada evento em curso confere na vez de cada ouvinte. É o que o `asyncio` do Python faz (`handle.cancel()` liga uma marca, e o laço faz `if handle._cancelled: continue`; lido no Python 3.13 da máquina) e o que a documentação do `heapq` recomenda. Do Qud e do RimWorld não houve confirmação: o rastreador do Qud tem um relato com o mesmo defeito (#3977, só o título lido). |
| 7 | [P] A conferência usa o contador que já existe (`changes`, D33): cada evento guarda por onde entrou (`now`, `later`) e o `changes` de cada entrada; enquanto nenhum mudou, ninguém entrou nem saiu abaixo delas, e o ouvinte é chamado sem mais nada. Quando mudou, sobe a cadeia do ouvinte: dentro de quem está saindo, não ouve; fora da árvore por onde o evento entrou, não ouve. A lista `_via` do D72 sai, e a sugestão do contador (linha 5 da seção 27) é absorvida. Nada global: o contador é de cada árvore. |
| 8 | [P] `remove` não é destruição: uma Thing tirada ou movida inteira continua ouvindo o que é mandado direto a ela, e um ouvinte movido dentro da árvore ouve uma vez. Só o `self_destruct` cala o que tem dentro. Voltar a um host limpa a marca. Muda a linha 1 da seção 27 (o movido não ouvia pelo host antigo). |
| 9 | [P] Retirado: o conversor nativo que ouviria o `died`. Ele agiria no meio do caminho do evento, antes de alguém mais adiante poder segurá-lo. |
| 10 | [D] 2026-12-19 ("/f" ao plano de construção): branch nova em cima do D72, com dois commits; quem saiu pelo `self_destruct` fica surdo até um host o receber de volta, mesmo a um evento mandado a ele; o D81 vem antes do D73. |
| 11 | [P] Como funciona (`feature/D81-self-destruct`, em cima do D72). No `Event`: `_entered` guarda as Things por onde ele entrou (`now`, `later`); `_top` é o topo da árvore da primeira, e `_top_at` o `changes` dele quando a caminhada começa. Enquanto o contador não muda, cada ouvinte custa uma comparação. Quando muda, ou quando o evento entra por uma segunda árvore, cada ouvinte sobe a cadeia (`_under`): dentro de uma Thing com a marca, não ouve; sem chegar a uma entrada, não ouve. A primeira Thing da caminhada também é conferida. `now` e `later` recusam uma Thing com a marca, ou dentro de uma. Na `Thing`: `destructing`; `self_destruct()` marca, soma em `changes` (ela e os hosts acima), envia `Event.self_destruct` sobre si mesma (origem e alvo são ela) e, se ainda está no mesmo host e com a marca, sai; `add` limpa a marca. No conteúdo nativo: `Event.self_destruct` com a rota `Mechanic.route.host` (a Thing que envia, depois o host dela). |
| 12 | [P] Medido (D81). Primeiro commit: os dois testes novos vermelhos antes (`["par"]`, o de dentro de uma Thing que saiu ouviu; `[]`, o movido dentro da árvore não ouviu) e verdes depois. Segundo commit: o verbo não existia, então não havia vermelho antes; com a conferência da marca desligada, dois dos quatro testes caem (`["vivo"]`, o caso do `sangra`). Suíte 301/0. Bench lado a lado, três pares: D67 4490 ms, D72 4745 (+5,7%), D81 4762 (+6,1%): igual ao D72, não abaixo como o plano esperava. No rally, 5,5 ouvintes por evento, e 0,07% deles pelo caminho longo. O pior caso (301 ouvintes, todos conferidos, cadeia de dois níveis): +24% no evento, cerca de 1,1 µs por ouvinte. |
| 13 | [P] Desvios (D81): o contador é o do topo da árvore, um só, e não um por entrada como no esboço, porque a marca de uma Thing acima de uma entrada não mexeria no contador da entrada; o aviso tem a própria Thing como origem e como alvo, para quem está dentro conferir com `e.target == host`, o filtro de costume; um terceiro commit encurtou comentários, porque o `event.gd` tinha passado do teto (4.029 tokens; ficou em 3.894). O `thing.gd`, o maior arquivo da lib, cresceu de 7.814 para 8.270. |
| 14 | [P] Aberto (D81): pelo `_send`, o aviso é contado no canal da própria Thing que sai, a não ser que o host dela seja a raiz; não foi testado com uma tela. Um evento com efeito que pousa depois de o alvo ouvir (rota `other`) soma em `changes` e leva o resto da caminhada pelo caminho longo; não foi medido num jogo. |
