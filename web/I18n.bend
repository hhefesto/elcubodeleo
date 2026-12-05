import Base

# The page in Spanish as well as English (the user, 12-05: "add UI to
# translate the page"). The page is written in English; this file holds the
# Spanish, and the way an English sentence becomes a Spanish one:
#
# - i18n.html(key): the Spanish of a piece of index.html marked data-t=key
#   (index.html's own text is the English).
# - i18n.tr(lang, s): a sentence the page makes as it goes (App.bend's view,
#   web/own.js, web/colors.js, and what Guard.bend, Scheme.bend, Photo.bend,
#   Ways.bend and web/Sched.bend say) in lang: as it is for "en", and for "es"
#   by the first pattern of i18n.table() that it fits. A pattern is English
#   with holes (%), each filled by the shortest text that fits; its Spanish
#   names the holes %1 .. %9, and each hole's text is said in Spanish in turn
#   (a pattern again, or else word by word: the colors and the cube's
#   directions, i18n.words), as a masculine word, or a feminine one for %1f.
#   A sentence no pattern fits stays as it is.
# - i18n.say(faces, s): a Spanish text in the visitor's cube's colors, as
#   Scheme.bend's sc.say does an English one (faces: sc.faces.of's digits).
#   A color keeps its word's gender; a word that is both (verde, azul,
#   naranja) is taken as masculine, as index.html's Spanish uses the colors.
#
# Every def is prefixed `i18n.`.

# Choices made late: a (or b) is worked out only if c is True (or False)
def i18n.lz(-A: Data, c: Bool, a: Unit -> A, b: Unit -> A) -> A:
  match c:
    case True{}:
      a(Unit{})
    case False{}:
      b(Unit{})

# Patterns
# --------

# A pattern and its Spanish
type Tr is Data:
  Tr{+en: String, +es: String}

# a text cut in two
type Cut is Data:
  Cut{+a: String, +b: String}

# a pattern's Spanish, and the texts its holes have
type Fit is Data:
  Fit{+es: String, +caps: List<&2, String>}

# a color (Scheme.bend's digit), and whether its word is feminine
type Cw is Data:
  Cw{+c: String, +fem: Bool}

# where lit is first in s, past s's first char: what is before it, and the
# rest (lit on)
def i18n.find.go(s: String, +lit: String, +acc: String) -> Maybe<&2, Cut>:
  match s:
    case SNil{}:
      None{}
    case SCon{+h, +t}:
      i18n.lz(Maybe<&2, Cut>, String.starts_with(SCon{h, t}, lit),
        u => Some{Cut{String.reverse(acc), SCon{h, t}}},
        u => i18n.find.go(t, lit, SCon{h, acc}))

def i18n.find(s: String, +lit: String) -> Maybe<&2, Cut>:
  match s:
    case SNil{}:
      None{}
    case SCon{h, t}:
      i18n.find.go(t, lit, SCon{h, SNil{}})

# a pattern's text up to its next hole
def i18n.lit(s: String) -> String:
  match s:
    case SNil{}:
      SNil{}
    case SCon{+h, t}:
      i18n.lz(String, Char.is_eq(h, '%'), u => SNil{}, u => SCon{h, i18n.lit(t)})

def i18n.got(m: Maybe<&2, Cut>, k: String -> String -> Maybe<&2, List<&2, String>>) -> Maybe<&2, List<&2, String>>:
  match m:
    case None{}:
      None{}
    case Some{Cut{a, b}}:
      k(a, b)

def i18n.when(c: Bool, k: String -> Maybe<&2, List<&2, String>>, x: String) -> Maybe<&2, List<&2, String>>:
  match c:
    case True{}:
      k(x)
    case False{}:
      None{}

def i18n.ch(s: String, +c: Char, k: String -> Maybe<&2, List<&2, String>>) -> Maybe<&2, List<&2, String>>:
  match s:
    case SNil{}:
      None{}
    case SCon{x, xt}:
      i18n.when(Char.is_eq(x, c), k, xt)

# the last hole: s less the pattern's end t (which has no hole), if s ends
# with t and has more than t (the longest text that fits: "No answer in
# 240.0 s." is "No answer in %." with "240.0 s")
def i18n.end(+s: String, +t: String, +acc: List<&2, String>) -> Maybe<&2, List<&2, String>>:
  +n = String.length(s)
  +m = String.length(t)
  Bool.pick(Maybe<&2, List<&2, String>>, Bool.and(Nat.is_gt(n, m), String.ends_with(s, t)),
    Some{List.reverse(&2, String, String.take(s, Nat.sub(n, m)) <> acc)}, None{})

# whether s fits pattern p: the holes' texts (after acc's, last first), none
# empty, each the shortest that fits but the last (i18n.end)
def i18n.tm(p: String, +s: String, +acc: List<&2, String>) -> Maybe<&2, List<&2, String>>:
  match p:
    case SNil{}:
      Bool.pick(Maybe<&2, List<&2, String>>, String.is_empty(s), Some{List.reverse(&2, String, acc)}, None{})
    case SCon{+c, +t}:
      i18n.lz(Maybe<&2, List<&2, String>>, Char.is_eq(c, '%'),
        u => i18n.lz(Maybe<&2, List<&2, String>>, String.eq(i18n.lit(t), t),
          v => i18n.end(s, t, acc),
          v => i18n.got(i18n.find(s, i18n.lit(t)), a => b => i18n.tm(t, b, a <> acc))),
        u => i18n.ch(s, c, x => i18n.tm(t, x, acc)))

def i18n.look.if(m: Maybe<&2, List<&2, String>>, +es: String, rest: Unit -> Maybe<&2, Fit>) -> Maybe<&2, Fit>:
  match m:
    case Some{cs}:
      Some{Fit{es, cs}}
    case None{}:
      rest(Unit{})

# whether pattern en may fit a text that opens with c0: a quick test before
# the whole one (en opens with c0 too, or with a hole)
def i18n.may(+en: String, +c0: String) -> Bool:
  +e0 = String.take(en, 1n)
  Bool.or(String.eq(e0, "%"), String.eq(e0, c0))

def i18n.look.go(ts: List<&2, Tr>, +s: String, +c0: String) -> Maybe<&2, Fit>:
  match ts:
    case Nil{}:
      None{}
    case Con{Tr{+en, +es}, +t}:
      i18n.lz(Maybe<&2, Fit>, i18n.may(en, c0),
        u => i18n.look.if(i18n.tm(en, s, []), es, v => i18n.look.go(t, s, c0)),
        u => i18n.look.go(t, s, c0))

# the first pattern of ts that s fits: its Spanish, and the holes' texts
def i18n.look(ts: List<&2, Tr>, +s: String) -> Maybe<&2, Fit>:
  i18n.look.go(ts, s, String.take(s, 1n))

# Filling a pattern's Spanish
# ---------------------------

def i18n.nth(+xs: List<&2, String>, +i: U32) -> String:
  Maybe.default(&2, String, List.get(&2, String, xs, U32.to_nat(i)), "")

def i18n.digit(+c: Char) -> U32:
  U32.sub(Char.to_u32(c), 49)

# es with its holes filled: hole d said by k(g, d's text), g 0 for %d, 1 for
# %dm, 2 for %df. st: 0 in text, 1 after a %, 2 after a % and its digit d
def i18n.fill.go(~k: U32 -> String -> String, es: String, +caps: List<&2, String>, +st: U32, +d: U32) -> String:
  match es:
    case SNil{}:
      i18n.lz(String, U32.is_eq(st, 2), x => k(0, i18n.nth(caps, d)), x => "")
    case SCon{+c, +t}:
      +pct = Char.is_eq(c, '%')
      +g = Bool.pick(U32, Char.is_eq(c, 'm'), 1, Bool.pick(U32, Char.is_eq(c, 'f'), 2, 0))
      i18n.lz(String, U32.is_eq(st, 1),
        u => i18n.fill.go(~k, t, caps, 2, i18n.digit(c)),
        u => i18n.lz(String, Bool.and(U32.is_eq(st, 2), U32.is_ne(g, 0)),
          v => k(g, i18n.nth(caps, d)) ++ i18n.fill.go(~k, t, caps, 0, 0),
          v => i18n.lz(String, U32.is_eq(st, 2), x => k(0, i18n.nth(caps, d)), x => "")
            ++ i18n.lz(String, pct, w => i18n.fill.go(~k, t, caps, 1, 0), w => SCon{c, i18n.fill.go(~k, t, caps, 0, 0)})))

def i18n.fill(~k: U32 -> String -> String, es: String, +caps: List<&2, String>) -> String:
  i18n.fill.go(~k, es, caps, 0, 0)

# Words
# -----

# A word in English, and in Spanish as a masculine and a feminine one
type Wd is Data:
  Wd{+en: String, +m: String, +f: String}

def i18n.wds() -> List<&2, Wd>:
  [Wd{"white", "blanco", "blanca"}, Wd{"red", "rojo", "roja"}, Wd{"green", "verde", "verde"},
   Wd{"yellow", "amarillo", "amarilla"}, Wd{"orange", "naranja", "naranja"}, Wd{"blue", "azul", "azul"},
   Wd{"pink", "rosa", "rosa"}, Wd{"purple", "morado", "morada"}, Wd{"black", "negro", "negra"},
   Wd{"grey", "gris", "gris"},
   Wd{"up", "superior", "superior"}, Wd{"down", "inferior", "inferior"}, Wd{"right", "derecho", "derecha"},
   Wd{"left", "izquierdo", "izquierda"}, Wd{"front", "frontal", "frontal"}, Wd{"back", "trasero", "trasera"}]

def i18n.wd.of(ws: List<&2, Wd>, +w: String, +g: U32) -> Maybe<&2, String>:
  match ws:
    case Nil{}:
      None{}
    case Con{Wd{+en, +m, +f}, t}:
      i18n.lz(Maybe<&2, String>, String.eq(en, w), u => Some{Bool.pick(String, U32.is_eq(g, 2), f, m)}, u => i18n.wd.of(t, w, g))

def i18n.cap(s: String) -> String:
  match s:
    case SNil{}:
      SNil{}
    case SCon{c, t}:
      SCon{Char.to_upper(c), t}

def i18n.is.cap(s: String) -> Bool:
  match s:
    case SNil{}:
      False{}
    case SCon{c, t}:
      Char.is_upper(c)

# an English word in Spanish (its first letter's case kept), else as it is
def i18n.word(+w: String, +g: U32) -> String:
  +up = i18n.is.cap(w)
  +es = Maybe.default(&2, String, i18n.wd.of(i18n.wds(), String.to_lower(w), g), w)
  Bool.pick(String, up, i18n.cap(es), es)

# s word by word (a word: a run of letters), each in Spanish (i18n.word);
# w: the word so far, last letter first
def i18n.words.go(s: String, +g: U32, +w: String) -> String:
  match s:
    case SNil{}:
      i18n.word(String.reverse(w), g)
    case SCon{+c, +t}:
      i18n.lz(String, Char.is_alpha(c), u => i18n.words.go(t, g, SCon{c, w}),
        u => i18n.word(String.reverse(w), g) ++ SCon{c, i18n.words.go(t, g, SNil{})})

def i18n.words(+g: U32, s: String) -> String:
  i18n.words.go(s, g, SNil{})

# The sentences
# -------------

# Every sentence the page makes as it goes, as a pattern and its Spanish: the
# ones with no hole first, then the rest, a longer before any shorter that
# would also fit
def i18n.table() -> List<&2, Tr>:
  [
   # App.bend
   Tr{"No time limit", "Sin límite de tiempo"},
   Tr{"It is solved already: nothing to do.", "Ya está resuelto: no hay nada que hacer."},
   Tr{"The solver's answer did not check out.", "La respuesta del solucionador no pasó la comprobación."},
   Tr{"The solver did not come back in time. Press Solve again in a few minutes.", "El solucionador no respondió a tiempo. Presiona Resolver de nuevo en unos minutos."},
   Tr{"The solver is busy with other visitors' cubes. Press Solve again in a minute.", "El solucionador está ocupado con los cubos de otros visitantes. Presiona Resolver de nuevo en un minuto."},
   Tr{"A newer solve from this page took this one's place.", "Una solución más reciente de esta página tomó el lugar de esta."},
   Tr{"This browser cannot run the solver here (it needs shared memory between its workers), and it could not work out a quick way either.", "Este navegador no puede ejecutar el solucionador aquí (necesita memoria compartida entre sus workers), y tampoco pudo encontrar un camino rápido."},
   Tr{"The solver found no solution within 20 moves, which cannot happen. Please say so.", "El solucionador no encontró ninguna solución de 20 movimientos o menos, y eso no puede pasar. Por favor, avísanos."},
   Tr{"Getting this device ready for the shortest search (its tables come once, then stay)...", "Preparando este dispositivo para la búsqueda más corta (sus tablas se descargan una vez y se quedan)..."},
   Tr{"on this device", "en este dispositivo"},
   Tr{"The quick way did not check out.", "El camino rápido no pasó la comprobación."},
   Tr{"Going on, with no time limit.", "Sigue buscando, sin límite de tiempo."},
   Tr{"the solution, move by move", "la solución, movimiento a movimiento"},
   Tr{"turn a face yourself", "gira una cara tú mismo"},
   Tr{"That position was solved already.", "Esa posición ya estaba resuelta."},
   Tr{"A solved cube. Scramble it, or turn its faces yourself with the buttons, then press Solve.", "Un cubo resuelto. Mézclalo, o gira sus caras tú mismo con los botones, y luego presiona Resolver."},
   Tr{"Scrambling... and already searching.", "Mezclando... y ya buscando."},
   Tr{"position", "posición"},
   Tr{"position ", "posición "},
   Tr{"shortest solution", "solución más corta"},
   Tr{"a solution", "una solución"},
   Tr{"done", "hechos"},
   Tr{"search", "búsqueda"},
   Tr{"still searching", "sigue buscando"},
   Tr{"quick way only", "solo el camino rápido"},
   Tr{"fewest moves", "menos movimientos"},
   Tr{"Fewest moves", "Menos movimientos"},
   Tr{"F2L, simplified", "F2L simplificado"},
   Tr{"Beginner's", "Principiante"},
   Tr{"the solver's search", "la búsqueda del solucionador"},
   Tr{"cross, F2L, OLL, PLL", "cruz, F2L, OLL, PLL"},
   Tr{"F2L, then the top in 4 looks", "F2L, luego la cara de arriba en 4 pasos"},
   Tr{"layer by layer", "capa por capa"},
   Tr{"The shortest way there is, found by searching every sequence of moves, shortest first. Nobody solves a cube like this by hand: there are no steps, just moves.",
      "El camino más corto que existe, encontrado buscando en todas las secuencias de movimientos, las más cortas primero. Nadie resuelve un cubo así a mano: no hay pasos, solo movimientos."},
   Tr{"How most speedcubers solve: a cross on the bottom, then the first two layers (F2L) one corner and edge pair at a time, then the top in two algorithms: OLL turns all its stickers up (57 cases), PLL puts its pieces in place (21). 78 algorithms to learn.",
      "Como resuelve la mayoría de los speedcubers: una cruz abajo, luego las dos primeras capas (F2L) de a un par de esquina y arista, y luego la cara de arriba en dos algoritmos: OLL voltea todos sus stickers hacia arriba (57 casos) y PLL pone sus piezas en su lugar (21). 78 algoritmos que aprender."},
   Tr{"CFOP as people learn it first: the same cross and F2L, then the top in four looks, two algorithms to turn its stickers up and two to put its pieces in place. 16 algorithms to learn, for a few more moves.",
      "CFOP como se aprende al principio: la misma cruz y el mismo F2L, y luego la cara de arriba en cuatro pasos, dos algoritmos para voltear sus stickers hacia arriba y dos para poner sus piezas en su lugar. 16 algoritmos que aprender, a cambio de unos cuantos movimientos más."},
   Tr{"Layer by layer, as Rubik's own guide teaches: a cross on the bottom one edge at a time, the bottom corners, the middle edges, then the top: its cross, its edges, its corners in place, then turned. 7 algorithms, and the most moves.",
      "Capa por capa, como enseña la guía del propio Rubik's: una cruz abajo, arista por arista, las esquinas de abajo, las aristas del medio y luego la cara de arriba: su cruz, sus aristas, sus esquinas en su lugar y luego orientadas. 7 algoritmos, y la mayor cantidad de movimientos."},
   Tr{" move", " movimiento"},
   Tr{" moves", " movimientos"},
   Tr{"Solve it your way", "Resuélvelo a tu manera"},
   Tr{"The ways people solve a cube, beside the fewest moves. Pick one: the moves below, Next step and Play follow it.",
      "Las maneras en que la gente resuelve un cubo, junto a la de menos movimientos. Elige una: los movimientos de abajo, Siguiente paso y Reproducir la siguen."},
   Tr{"nothing to do", "nada que hacer"},
   Tr{"This device could not prove a shortest way in time. A bigger one (a laptop, or an iPad) may: open this link there, and it solves the same cube.",
      "Este dispositivo no pudo demostrar a tiempo cuál es el camino más corto. Uno más grande (una laptop o un iPad) quizá sí: abre este enlace ahí y resolverá el mismo cubo."},
   Tr{"Copy the link", "Copiar el enlace"},
   Tr{"Link copied", "Enlace copiado"},
   Tr{"Got a real one?", "¿Tienes uno de verdad?"},
   Tr{"Enter your own cube", "Ingresa tu propio cubo"},
   Tr{"Paint its colors or use the camera, and get its shortest way back.", "Pinta sus colores o usa la cámara, y obtén su camino de vuelta más corto."},
   Tr{"Proving a way back is the shortest means ruling out every shorter sequence of moves, and their number grows geometrically: after each move, about 13 of the 18 possible next moves lead somewhere new, so each move more multiplies the work by about 13.",
      "Demostrar que un camino de vuelta es el más corto significa descartar todas las secuencias de movimientos más cortas, y su número crece geométricamente: después de cada movimiento, unos 13 de los 18 movimientos posibles llevan a algún lugar nuevo, así que cada movimiento de más multiplica el trabajo por unos 13."},
   Tr{"Most scrambled cubes need 18 moves (about 2 in 3), most of the rest 17 (about 1 in 4). A 17 is proven once every 16 is ruled out, often within a minute; an 18 needs every 17 ruled out first, about 13 times that work: many minutes, longer on a phone. A 19 or a 20 (rare) takes longer still.",
      "La mayoría de los cubos mezclados necesitan 18 movimientos (unos 2 de cada 3), y casi todos los demás 17 (como 1 de cada 4). Un 17 queda demostrado en cuanto se descartan todos los de 16, a menudo en menos de un minuto; un 18 necesita descartar antes todos los de 17, unas 13 veces ese trabajo: muchos minutos, más en un teléfono. Un 19 o un 20 (raros) tardan todavía más."},
   Tr{"Keep searching, with no time limit", "Seguir buscando, sin límite de tiempo"},
   Tr{"Your cube's colors", "Los colores de tu cubo"},
   Tr{"Not these? Change", "¿No son estos? Cambiar"},
   Tr{"Scramble", "Mezclar"},
   Tr{"Solve", "Resolver"},
   Tr{"Reset", "Reiniciar"},
   Tr{"What do these buttons mean?", "¿Qué significan estos botones?"},
   Tr{"Next step", "Siguiente paso"},
   Tr{"Play to the end", "Reproducir hasta el final"},
   Tr{"1 move", "1 movimiento"},
   Tr{"1 step", "1 paso"},
   Tr{"on 1 core of this device", "en 1 núcleo de este dispositivo"},
   # Ways.bend
   Tr{"Cross", "Cruz"},
   Tr{"Top corners turned", "Esquinas de arriba orientadas"},
   Tr{"Top cross", "Cruz de arriba"},
   Tr{"Top edges", "Aristas de arriba"},
   Tr{"Top corners to their places", "Esquinas de arriba a su lugar"},
   Tr{"OLL: the edges", "OLL: las aristas"},
   Tr{"OLL: the corners", "OLL: las esquinas"},
   Tr{"PLL: the corners", "PLL: las esquinas"},
   Tr{"PLL: the edges", "PLL: las aristas"},
   Tr{"Line", "Línea"},
   Tr{"Dot", "Punto"},
   Tr{"Headlights", "Faros"},
   Tr{"Headlights (T perm)", "Faros (T perm)"},
   Tr{"Edge to the right", "Arista a la derecha"},
   Tr{"Edge to the left", "Arista a la izquierda"},
   # Guard.bend
   Tr{"Two pieces are swapped (two corners, or two edges): a real cube cannot be like that, so some stickers were read or painted wrong.",
      "Hay dos piezas intercambiadas (dos esquinas o dos aristas): un cubo real no puede estar así, así que algunos stickers se leyeron o se pintaron mal."},
   Tr{"An edge is flipped: its two stickers are the wrong way round for a real cube. Look for an edge whose colors should swap.",
      "Hay una arista volteada: sus dos stickers están al revés para un cubo real. Busca una arista cuyos colores deban intercambiarse."},
   Tr{"A corner is twisted: its three stickers are turned round from how a real cube can be. Look for a corner whose colors should go round.",
      "Hay una esquina girada: sus tres stickers están rotados respecto a como puede estar un cubo real. Busca una esquina cuyos colores deban rotar."},
   # Photo.bend (dv.hold), its turns
   Tr{"turn the cube a quarter to the left", "gira el cubo un cuarto de vuelta a la izquierda"},
   Tr{"another quarter to the left", "otro cuarto de vuelta a la izquierda"},
   # web/own.js
   Tr{"This browser lets the page use no camera (it needs https, and a browser that allows it). Paint the stickers instead.",
      "Este navegador no deja que la página use la cámara (necesita https y un navegador que lo permita). Mejor pinta los stickers."},
   Tr{"Opening the camera...", "Abriendo la cámara..."},
   Tr{"no permission", "sin permiso"},
   # (the solver's words, web/solver.js, when it could not start)
   Tr{"busy", "está ocupado"},
   Tr{"cancelled", "se canceló"},
   Tr{"queued", "está en espera"},
   Tr{"down", "no responde"},
   Tr{"none", "no encontró solución"},
   Tr{"Read from your six photos. Check each face against your cube (fix a sticker by tapping it), then press Solve this cube.",
      "Leído de tus seis fotos. Compara cada cara con tu cubo (corrige un sticker tocándolo) y luego presiona Resolver este cubo."},
   Tr{"First, your cube's colors", "Primero, los colores de tu cubo"},
   Tr{"The camera is still starting: a moment, then take it.", "La cámara aún está arrancando: espera un momento y luego tómala."},
   Tr{"That is the solved cube: paint the stickers as your cube has them.", "Ese es el cubo resuelto: pinta los stickers como los tiene tu cubo."},
   Tr{"Checked: a real cube. Finding it a way back...", "Comprobado: es un cubo real. Buscándole un camino de vuelta..."},
   Tr{"Keep it anyway", "Conservarla de todos modos"},
   # web/prefs.js
   Tr{"Dark mode", "Modo oscuro"},
   Tr{"Light mode", "Modo claro"},
   # web/colors.js, Scheme.bend
   Tr{"Standard", "Estándar"},
   Tr{"Bright stickerless", "Sin stickers, brillante"},
   Tr{"Japanese", "Japonés"},
   Tr{"Mirrored", "En espejo"},
   Tr{"Your own", "El tuyo"},
   Tr{"White opposite yellow, green opposite blue, red opposite orange: Rubik's own, and most cubes with stickers.",
      "Blanco frente a amarillo, verde frente a azul, rojo frente a naranja: el del propio Rubik's, y el de la mayoría de los cubos con stickers."},
   Tr{"The standard layout in bright plastic, as most speedcubes come: a vivid red, green and blue.",
      "La disposición estándar en plástico brillante, como vienen casi todos los speedcubes: un rojo, un verde y un azul vivos."},
   Tr{"Blue opposite white, yellow opposite green: the standard one with blue and yellow swapped.",
      "Azul frente a blanco, amarillo frente a verde: el estándar con el azul y el amarillo intercambiados."},
   Tr{"The standard one in a mirror: with white on top and green in front, orange is on the right and red on the left.",
      "El estándar en un espejo: con el blanco arriba y el verde al frente, el naranja queda a la derecha y el rojo a la izquierda."},
   Tr{"Soft shades on the standard layout, pink in place of red.", "Tonos suaves sobre la disposición estándar, rosa en lugar de rojo."},
   Tr{"Rubik's own speedcube: the standard layout in its stickerless plastic, a coral red, a bright green and a sky blue.",
      "El speedcube del propio Rubik's: la disposición estándar en su plástico sin stickers, un rojo coral, un verde brillante y un azul cielo."},
   Tr{"Each face the color you picked.", "Cada cara del color que elegiste."},
   Tr{"A cube has six faces: pick a color for each.", "Un cubo tiene seis caras: elige un color para cada una."},
   Tr{"On top", "Arriba"},
   Tr{"Facing you", "Hacia ti"},
   Tr{"On the right", "A la derecha"},
   Tr{"At the back", "Atrás"},
   Tr{"On the left", "A la izquierda"},
   Tr{"Underneath", "Abajo"},
   Tr{"white", "blanco"}, Tr{"yellow", "amarillo"}, Tr{"red", "rojo"}, Tr{"orange", "naranja"}, Tr{"green", "verde"},
   Tr{"blue", "azul"}, Tr{"pink", "rosa"}, Tr{"purple", "morado"}, Tr{"black", "negro"}, Tr{"grey", "gris"},
   # with holes: App.bend
   Tr{"every way back shorter than % was ruled out", "se descartó todo camino de vuelta de menos de %1"},
   Tr{"It is your own moves undone. The search stopped after %: %.", "Son tus propios movimientos, deshechos. La búsqueda se detuvo después de %1: %2."},
   Tr{"No answer in %.", "Sin respuesta en %1."},
   Tr{"So far %.", "Hasta ahora, %1."},
   Tr{"The search stopped after %, so it may not be the shortest: %.", "La búsqueda se detuvo después de %1, así que quizá no sea el más corto: %2."},
   Tr{"A quick way, worked out on this device in %. It may not be the shortest: this browser cannot run the shortest search (it needs shared memory between its workers).",
      "Un camino rápido, calculado en este dispositivo en %1. Quizá no sea el más corto: este navegador no puede ejecutar la búsqueda más corta (necesita memoria compartida entre sus workers)."},
   Tr{"on % cores of this device", "en %1 núcleos de este dispositivo"},
   Tr{"A short way back: % so far. Still looking for the shortest... %. %", "Un camino corto de vuelta: %1 hasta ahora. Aún buscando el más corto... %2. %3"},
   Tr{"A short way back: % so far. Still looking for the shortest... %. ", "Un camino corto de vuelta: %1 hasta ahora. Aún buscando el más corto... %2. "},
   Tr{"Solved, in %. No shorter way exists.", "Resuelto, en %1. No existe un camino más corto."},
   Tr{"Solved, in %.", "Resuelto, en %1."},
   Tr{"Optimal: %. Every shorter sequence was ruled out.", "Óptimo: %1. Se descartó toda secuencia más corta."},
   Tr{"A short way back: %. %", "Un camino corto de vuelta: %1. %2"},
   Tr{"A short way back: %. ", "Un camino corto de vuelta: %1. "},
   Tr{"Your position: % from solved. Press Solve for the shortest way back.", "Tu posición: a %1 de resuelto. Presiona Resolver para el camino de vuelta más corto."},
   Tr{"Waiting: the solver is on other visitors' cubes first... % s", "Esperando: el solucionador atiende primero los cubos de otros visitantes... %1 s"},
   Tr{"The solver is starting up (it reads its tables, about a minute); asking again... % s", "El solucionador está arrancando (lee sus tablas, como un minuto); preguntando de nuevo... %1 s"},
   Tr{"Searching every sequence, shortest first... % s (no time limit)", "Buscando en todas las secuencias, las más cortas primero... %1 s (sin límite de tiempo)"},
   Tr{"Searching every sequence, shortest first... % s (% s at most)", "Buscando en todas las secuencias, las más cortas primero... %1 s (%2 s como máximo)"},
   Tr{"stopped at % s", "se detuvo a los %1 s"},
   Tr{"Step % of %: %, %.", "Paso %1 de %2: %3, %4."},
   Tr{"Step % of %: %.", "Paso %1 de %2: %3."},
   Tr{"Solved the % way, in %. The fewest moves: %.", "Resuelto con el método “%1”, en %2. El mínimo: %3."},
   Tr{"Solved the % way, in %.", "Resuelto con el método “%1”, en %2."},
   Tr{"Working out the % way, on this device...", "Calculando el método “%1”, en este dispositivo..."},
   Tr{"The % way did not check out. Please say so.", "El método “%1” no pasó la comprobación. Por favor, avísanos."},
   Tr{"the % way, step by step", "el método “%1”, paso a paso"},
   Tr{"the % way", "el método “%1”"},
   Tr{"So the search stops at % s and shows the shortest way it has found, marked as maybe not the shortest. With No time limit on, it goes on until it proves the shortest, however long that takes; this device works hard all the while.",
      "Por eso la búsqueda se detiene a los %1 s y muestra el camino más corto que ha encontrado, marcado como quizá no el más corto. Con Sin límite de tiempo activado, sigue hasta demostrar cuál es el más corto, tarde lo que tarde; este dispositivo trabaja duro todo ese tiempo."},
   Tr{"Why % s?", "¿Por qué %1 s?"},
   Tr{"turn %", "girar %1"},
   # Ways.bend
   Tr{"Cross: the % edge", "Cruz: la arista %1f"},
   Tr{"F2L: the % pair", "F2L: el par %1m"},
   Tr{"Bottom corner: %", "Esquina inferior: %1f"},
   Tr{"Middle edge: %", "Arista media: %1f"},
   Tr{"case %, %", "caso %1, %2"},
   Tr{"case %", "caso %1"},
   # Guard.bend
   Tr{"Two edges are the same piece, the % one: one of them must be another piece.", "Dos aristas son la misma pieza, la %1f: una de ellas tiene que ser otra pieza."},
   Tr{"Two corners are the same piece, the % one: one of them must be another piece.", "Dos esquinas son la misma pieza, la %1f: una de ellas tiene que ser otra pieza."},
   Tr{"The % edge has stickers % and %: no edge has those colors.", "La arista %1f tiene stickers %2 y %3: ninguna arista tiene esos colores."},
   Tr{"The % corner has stickers %, % and %: no corner has those colors.", "La esquina %1f tiene stickers %2, %3 y %4: ninguna esquina tiene esos colores."},
   Tr{"A center is not its own face's color: the centers must be %, %, %, %, %, % for up, right, front, down, left, back.",
      "Un centro no es del color de su cara: los centros tienen que ser %1, %2, %3, %4, %5 y %6 para arriba, derecha, frente, abajo, izquierda y atrás."},
   Tr{"Each color must be on exactly 9 stickers, but: %.", "Cada color tiene que estar en exactamente 9 stickers, pero: %1."},
   Tr{"A cube has 54 stickers; these are %.", "Un cubo tiene 54 stickers; estos son %1."},
   # Photo.bend (dv.hold)
   Tr{"The % center facing you, the % center on top (%).", "El centro %1m hacia ti, el centro %2m arriba (%3)."},
   Tr{"The % center facing you, the % center on top.", "El centro %1m hacia ti, el centro %2m arriba."},
   # web/own.js
   Tr{"Photo % of 6 · the % face", "Foto %1 de 6 · la cara %2f"},
   Tr{"Take photo % again", "Volver a tomar la foto %1"},
   Tr{"Take photo %", "Tomar la foto %1"},
   Tr{"The camera could not be opened (%). Paint the stickers instead.", "No se pudo abrir la cámara (%1). Mejor pinta los stickers."},
   Tr{"The camera is off; % of 6 photos kept for when it is on again.", "La cámara está apagada; se guardan %1 de 6 fotos para cuando vuelva a encenderse."},
   Tr{"The photos could not be read (%). Paint the stickers instead.", "No se pudieron leer las fotos (%1). Mejor pinta los stickers."},
   Tr{"Read from your six photos, but it is not a cube yet: % Tap the stickers it got wrong to fix them, or take the photos again.",
      "Leído de tus seis fotos, pero todavía no es un cubo: %1 Toca los stickers que leyó mal para corregirlos, o vuelve a tomar las fotos."},
   Tr{"Your cube looks like it has the % colors, not the % ones. ", "Parece que tu cubo tiene los colores “%1”, no los “%2”. "},
   Tr{"Use the % colors", "Usar los colores “%1”"},
   Tr{"Keep %", "Mantener “%1”"},
   Tr{"That looks like photo % again, the % face. Show the % center (the drawing shows how), then take it again.",
      "Parece otra vez la foto %1, la cara %2f. Muestra el centro %3m (el dibujo enseña cómo) y vuelve a tomarla."},
   Tr{"This cannot be a real cube: %", "Esto no puede ser un cubo real: %1"},
   Tr{"The solver could not start here: %", "El solucionador no pudo arrancar aquí: %1"},
   Tr{"photo %, the % face, taken: tap to take it again", "foto %1, la cara %2f, tomada: tócala para volver a tomarla"},
   Tr{"photo %, the % face", "foto %1, la cara %2f"},
   # web/colors.js, Scheme.bend
   Tr{"Two faces are %: each face needs a color of its own.", "Dos caras tienen el color %1: cada cara necesita su propio color."},
   # last: the patterns that open with a hole (each tried on any text), the
   # shortest last
   Tr{"% positions searched in %, %", "%1 posiciones exploradas en %2, %3"},
   Tr{"% s, no time limit", "%1 s, sin límite de tiempo"},
   Tr{"% s of % s", "%1 s de %2 s"},
   Tr{"%x the fewest", "%1x el mínimo"},
   Tr{"% facing you again, then tip the top toward you", "%1m hacia ti otra vez, luego inclina la parte de arriba hacia ti"},
   Tr{"% facing you again, then tip the bottom toward you", "%1m hacia ti otra vez, luego inclina la parte de abajo hacia ti"},
   Tr{"% face, sticker % (the center, fixed)", "cara %1, sticker %2 (el centro, fijo)"},
   Tr{"% face, sticker %", "cara %1, sticker %2"},
   Tr{"% Your photos stay as they are.", "%1 Tus fotos se quedan como están."},
   Tr{"%: the % face's color", "%1: el color de la cara %2"},
   Tr{"%: %, in %. The fewest moves: %.", "%1: %2, en %3. El mínimo: %4."},
   Tr{"%: %, in %.", "%1: %2, en %3."},
   Tr{"% so far", "%1 hasta ahora"},
   Tr{"% moves", "%1 movimientos"},
   Tr{"% steps", "%1 pasos"},
   Tr{"% + %", "%1 + %2"}]
# The page's own text
# -------------------

# index.html's pieces in Spanish, by their data-t (or data-ta, an aria-label)
# key: HTML, as each piece's inside is in index.html (its English)
def i18n.page() -> List<&2, Tr>:
  [Tr{"title", "El cubo de Leo: el camino de vuelta más corto"},
   Tr{"desc", "Mezcla un cubo de Rubik en 3D y recorre su solución óptima, encontrada por una búsqueda exhaustiva escrita en Bend."},
   Tr{"yours", "el tuyo"},
   Tr{"prefs", "Idioma y tema"},
   Tr{"mast", "N.º 1 &middot; óptimo"},
   Tr{"stage", "El cubo en 3D. Arrástralo para verlo por todos lados."},
   Tr{"hint", "arrastra para verlo por todos lados"},
   Tr{"keys", " &middot; <kbd>s</kbd> mezclar &middot; <kbd>u</kbd><kbd>r</kbd><kbd>f</kbd><kbd>d</kbd><kbd>l</kbd><kbd>b</kbd> girar (<kbd>shift</kbd> al revés) &middot; <kbd>enter</kbd> resolver &middot; <kbd>?</kbd> los movimientos explicados &middot; <kbd>espacio</kbd> siguiente paso &middot; <kbd>p</kbd> reproducir &middot; <kbd>1</kbd>-<kbd>4</kbd> una manera de resolverlo"},
   Tr{"lede", "Mézclalo, o gira sus caras tú mismo. El solucionador prueba todas las secuencias de movimientos, las cortas primero, hasta que una lo resuelve: así que el camino de vuelta que te muestra es <em>el más corto que existe</em>. Luego recórrelo giro a giro."},
   Tr{"v.h", "Demostrado, no solo probado"},
   Tr{"v.p1", "Una prueba corre un programa con algunos ejemplos y compara las respuestas. Una demostración muestra que una afirmación se cumple en <em>todos</em> los casos, y un verificador de demostraciones, un programa mucho más pequeño que el que verifica, la recorre paso a paso. Así que no tienes que creerle a nadie: ni al autor, ni a la IA que ayudó a escribir esta página. En Bend una afirmación es un tipo, una <em>ley</em>, y su demostración es un programa de ese tipo. El verificador de Bend acepta el programa solo si la demostración es correcta, y el kernel de BendTT, un segundo verificador más pequeño, la vuelve a revisar."},
   Tr{"v.p2", "Un cubo es finito, así que muchas de estas demostraciones funcionan por cálculo: se divide la afirmación en sus casos (cada cara, cada giro), se calculan ambos lados y se ve que dan el mismo cubo. Aquí está la primera ley de abajo, tal como la dice el código (con los nombres acortados), y su demostración completa:"},
   Tr{"v.p3", "Lo que está demostrado, con el verificador de Bend y el kernel de BendTT de acuerdo (66 leyes, en <code>LAWS.bend</code>, sus demostraciones en <code>PROOF.bend</code>):"},
   Tr{"v.list", "<li><b>El cubo es un grupo</b>, con las leyes de abajo: cuatro cuartos de vuelta no son nada, todo movimiento se puede deshacer, las caras opuestas conmutan y las demás no, y lo que conserva cada movimiento.</li><li><b>La búsqueda solo se salta lo que puede.</b> Nunca gira la cara que acaba de girar y prueba las caras opuestas en un solo orden, y estas leyes son la razón de que eso no pierda ninguna solución más corta. Puede empezar con cualquiera de los 18 movimientos (alguna vez no podía empezar con <code>D</code>; ahora la ley lo descarta).</li><li><b>Leer un cubo a partir de sus stickers.</b> El cubo resuelto, cada movimiento, el superflip y una mezcla de 23 movimientos se leen de vuelta como lo que son; un cubo que nadie podría armar (una esquina girada, una arista volteada, dos piezas intercambiadas, un color en 10 stickers) se rechaza, en cada esquina y en cada arista.</li><li><b>Los movimientos como texto.</b> Los movimientos de un enlace y la notación en pantalla se leen de vuelta como los mismos movimientos.</li><li><b>Tu propio cubo.</b> El camino de vuelta que encuentra el solucionador resuelve el cubo que te muestra la página, para cada movimiento y para tres seguidos.</li><li><b>Las tablas de la búsqueda.</b> Una distancia guardada módulo 3 todavía dice la distancia exacta de un vecino; cada uno de los 4,096 conjuntos de lugares de aristas recibe su rango correcto.</li><li><b>Fotos y colores.</b> Las seis fotos salen separadas como entraron; cada dibujo de “cómo sostenerlo” muestra una esquina que un cubo real tiene; cada esquema de colores le da a las seis caras seis colores distintos, y así se queda cuando cambias uno.</li>"},
   Tr{"v.p4", "Otros dos conjuntos los revisa solo el verificador de Bend, porque al kernel se le acaba el combustible con ellos, una garantía más débil: <code>ALGS.bend</code> (cada uno de los algoritmos detrás de “Resuélvelo a tu manera”, 57 OLL, 21 PLL y los conjuntos más cortos, se lee como está escrito y conserva lo que su paso debe conservar) y <code>FIT.bend</code> (la cámara lee los colores de un cubo mezclado con cada luz)."},
   Tr{"v.p5", "Y lo que no está demostrado: que la búsqueda encuentra una solución más corta para todo cubo. Es el IDA* de Korf, correcto cuando sus tablas nunca sobreestiman qué tan lejos está un cubo de resuelto, y eso no se demuestra aquí, ni tampoco el JavaScript que lo rodea. Por eso cada respuesta se comprueba al llegar: la página juega sus movimientos en el cubo, con Cube.bend, el código del que hablan estas leyes, y solo los muestra si lo resuelven."},
   Tr{"g.h", "La teoría de grupos debajo"},
   Tr{"g.p", "Los movimientos de un cubo forman un grupo: dos cualesquiera dan un tercero, y cada uno se puede deshacer. Los atajos del solucionador se apoyan en estas leyes sobre él, escritas en Bend y demostradas en Bend: su verificador acepta cada demostración, y también el kernel de BendTT (<code>bend PROOF.bend --verdict</code>)."},
   Tr{"g.list", "<li><b>Cuatro cuartos de vuelta no son nada.</b> <code>U&#8308; = 1</code>, para cada cara.<span class='proof'>demostrado</span></li><li><b>Todo movimiento se puede deshacer.</b> <code>R R&#8242; = 1</code>, para cada cara y cada giro.<span class='proof'>demostrado</span></li><li><b>Dos giros de una misma cara son uno.</b> <code>R&#7491; R&#7495; = R&#7491;&#8314;&#7495;</code>, así que una solución más corta nunca gira una cara dos veces seguidas, y la búsqueda nunca lo intenta.<span class='proof'>demostrado</span></li><li><b>Las caras opuestas conmutan.</b> <code>U D = D U</code>, así que la búsqueda prueba las dos en un solo orden.<span class='proof'>demostrado</span></li><li><b>Las demás caras no.</b> <code>R U &ne; U R</code>: el grupo no es conmutativo.<span class='proof'>demostrado</span></li><li><b>Lo que conserva un movimiento.</b> Todo movimiento gira las esquinas 0 en total (mód 3), voltea las aristas 0 en total (mód 2), y mueve esquinas y aristas con la misma paridad.<span class='proof'>demostrado</span></li><li><b>Órdenes famosos.</b> <code>(R U R&#8242; U&#8242;)&#8310; = 1</code> y <code>(R U)&#185;&#8304;&#8309; = 1</code>.<span class='proof'>demostrado</span></li><li><b>Una mezcla conmuta con todo movimiento.</b> El superflip, con cada arista volteada en su lugar: <code>X R = R X</code> para cada movimiento, así que <code>X</code> conmuta con todo cubo.<span class='proof'>demostrado</span></li><li><b>Cualquier primer movimiento.</b> La búsqueda puede empezar con cualquiera de los 18 movimientos, y después de una cara solo se salta esa cara y, para U, R y F, la cara de enfrente.<span class='proof'>demostrado</span></li>"},
   Tr{"g.fine", "La resolución sucede en tu dispositivo, en Bend compilado a JavaScript, con un Web Worker por cada uno de sus núcleos. Primero una búsqueda rápida (el algoritmo de dos fases de Kociemba) encuentra un camino corto de vuelta, de unos 20 movimientos, en un segundo o dos. Luego se busca el más corto, y solo hace falta buscar longitudes menores que la del camino corto: en cuanto ninguna tiene solución, el camino corto es uno de los más cortos. Por qué la primera solución encontrada es una de las más cortas: la búsqueda es el IDA* de Korf (1997). Cada cota de la longitud se recorre completa, con sus subárboles repartidos entre los workers, y una rama se corta solo cuando una tabla demuestra que no puede terminar a tiempo: una tabla para las esquinas (88 millones de posiciones) y una para cada uno de dos conjuntos de seis aristas (43 millones cada una), que se descargan una vez y tu navegador guarda. Todo cubo está a 20 movimientos o menos de resuelto. Un teléfono o una laptop demuestran el más corto en segundos para cubos de hasta unos 14 o 15 movimientos; un cubo del todo aleatorio (17 o 18) puede tardar más que los 240 s que tiene, ya que cada movimiento de más multiplica la búsqueda por unos 13, y entonces la página da el camino corto, dice que quizá no sea el más corto, y hasta dónde llegó la búsqueda. Activa <b>Sin límite de tiempo</b> bajo el titular y sigue buscando hasta demostrar el más corto."},
   Tr{"foot", "escrito en <a href='https://github.com/HigherOrderCO/Bend'>Bend</a> &middot; página hecha con bend-frp &middot; 3D con three.js &middot; resuelto en tu dispositivo &middot; <a href='https://github.com/hhefesto/elcubodeleo'>código en GitHub</a>"},
   Tr{"h.h", "Cómo funcionan los movimientos"},
   Tr{"h.p1", "Cada botón gira una cara del cubo. Sostén el cubo de modo que mires de frente esa cara: la letra sola la gira un cuarto de vuelta en <b>sentido horario</b>."},
   Tr{"h.a1", "R: un cuarto de vuelta en sentido horario"},
   Tr{"h.c1", "<code>R</code> un cuarto de vuelta en sentido horario"},
   Tr{"h.a2", "R prima: un cuarto de vuelta en sentido antihorario"},
   Tr{"h.c2", "<code>R'</code> un cuarto de vuelta en sentido antihorario"},
   Tr{"h.a3", "R2: media vuelta"},
   Tr{"h.c3", "<code>R2</code> media vuelta (para cualquier lado: es lo mismo)"},
   Tr{"h.p2", "Las seis letras son las seis caras, nombradas (en inglés) según dónde están cuando sostienes el cubo:"},
   Tr{"h.faces", "<li><span class='chip' data-face='U'>U</span><span><b>Up</b>, arriba: blanco</span></li><li><span class='chip' data-face='D'>D</span><span><b>Down</b>, abajo: amarillo</span></li><li><span class='chip' data-face='F'>F</span><span><b>Front</b>, hacia ti: verde</span></li><li><span class='chip' data-face='B'>B</span><span><b>Back</b>, del otro lado: azul</span></li><li><span class='chip' data-face='R'>R</span><span><b>Right</b>, a la derecha: rojo</span></li><li><span class='chip' data-face='L'>L</span><span><b>Left</b>, a la izquierda: naranja</span></li>"},
   Tr{"h.p3", "El color de una cara es el color de su cuadro central, que nunca se mueve. En el dibujo el cubo muestra su cara de arriba (blanco) arriba, su frente (verde) a la izquierda y su cara derecha (rojo) a la derecha; arrástralo para ver las demás. El sentido horario siempre es visto desde el propio lado de esa cara, así que desde el frente <code>B</code> parece antihorario, y <code>D</code> gira al revés que <code>U</code>."},
   Tr{"h.p4", "En una solución, los movimientos se hacen en orden, de izquierda a derecha: <code>R U R'</code> es R, luego U, luego R'."},
   Tr{"h.keys", "Con teclado: <kbd>u</kbd> <kbd>r</kbd> <kbd>f</kbd> <kbd>d</kbd> <kbd>l</kbd> <kbd>b</kbd> giran una cara en sentido horario; con <kbd>shift</kbd>, en sentido antihorario."},
   Tr{"h.ok", "Entendido"},
   Tr{"o.h", "Ingresa tu propio cubo"},
   Tr{"o.sch", "Los colores de tu cubo:"},
   Tr{"o.schlink", "¿No es el tuyo? Cambiar"},
   Tr{"o.intro", "Sostén tu cubo con su centro <b>blanco</b> arriba y su centro <b>verde</b> hacia ti. Elige un color y toca cada sticker que lo tenga (los centros son fijos): la red es tu cubo desdoblado, el blanco arriba, luego el naranja, el verde, el rojo y el azul, y luego el amarillo. O deja que la cámara lo lea: seis fotos, una por cara, y luego corrige aquí lo que haya leído mal."},
   Tr{"o.pal", "el color para pintar"},
   Tr{"o.net", "los stickers de tu cubo, desdoblado"},
   Tr{"o.steps", "las seis fotos (toca una para volver a tomarla)"},
   Tr{"o.tip1", "Llena el cuadro con la cara, un punto en cada sticker; el anillo del medio es el color del centro."},
   Tr{"o.tip2", "¿No es el color que dice? Gira el cubo como muestra la flecha y tómala de todos modos: después de cuatro fotos la página deduce los colores de tu cubo."},
   Tr{"o.keep", "Conservarla de todos modos"},
   Tr{"o.back", "Una atrás"},
   Tr{"o.stop", "Apagar la cámara"},
   Tr{"o.go", "Resolver este cubo"},
   Tr{"o.cam", "Leerlo con la cámara"},
   Tr{"o.clear", "Empezar desde resuelto"},
   Tr{"o.close", "Cerrar"},
   Tr{"s.h", "Los colores de tu cubo"},
   Tr{"s.p1", "No todos los cubos tienen los mismos colores. Elige el que se parezca al tuyo: el cubo de aquí, el panel para ingresar el tuyo y las instrucciones de la cámara lo usan. Para distinguirlos, sostén el tuyo con el blanco arriba y el verde hacia ti, y fíjate en la cara derecha y en la de abajo."},
   Tr{"s.list", "esquemas de colores"},
   Tr{"s.sum", "¿Ninguno de estos? Elige el color de cada cara"},
   Tr{"s.p2", "Sostén tu cubo como sea y elige el color de cada centro. Un color que ya tiene otra cara se intercambia con ella."},
   Tr{"s.now", "Ahora:"},
   Tr{"s.kept", ". Se guarda en este dispositivo."},
   Tr{"s.done", "Listo"}]

# Saying it in Spanish
# --------------------

def i18n.at.if(~k: U32 -> String -> String, m: Maybe<&2, Fit>, +g: U32, s: String) -> String:
  match m:
    case Some{Fit{es, cs}}:
      i18n.fill(~k, es, cs)
    case None{}:
      i18n.words(g, s)

# a hole's text in Spanish: a pattern's (its holes said a level down), else
# word by word; five levels at most. A hole that asks for a gender (%1m,
# %1f) and is one word of i18n.wds() is that word, in that gender
def i18n.hole(~k: U32 -> String -> String, +g: U32, +s: String) -> String:
  i18n.lz(String, Bool.and(U32.is_ne(g, 0), Maybe.is_some(&2, String, i18n.wd.of(i18n.wds(), String.to_lower(s), g))),
    u => i18n.word(s, g),
    u => i18n.at.if(~k, i18n.look(i18n.table(), s), g, s))

def i18n.lv.a(+g: U32, s: String) -> String:
  i18n.words(g, s)

def i18n.lv.b(+g: U32, +s: String) -> String:
  i18n.hole(~(h => x => i18n.lv.a(h, x)), g, s)

def i18n.lv.c(+g: U32, +s: String) -> String:
  i18n.hole(~(h => x => i18n.lv.b(h, x)), g, s)

def i18n.lv.d(+g: U32, +s: String) -> String:
  i18n.hole(~(h => x => i18n.lv.c(h, x)), g, s)

def i18n.lv.e(+g: U32, +s: String) -> String:
  i18n.hole(~(h => x => i18n.lv.d(h, x)), g, s)

def i18n.lv.f(+g: U32, +s: String) -> String:
  i18n.hole(~(h => x => i18n.lv.e(h, x)), g, s)

def i18n.es.if(m: Maybe<&2, Fit>, s: String) -> String:
  match m:
    case Some{Fit{es, cs}}:
      i18n.fill(~(h => x => i18n.lv.f(h, x)), es, cs)
    case None{}:
      s

# s in Spanish: by the first pattern it fits, else as it is
def i18n.es(+s: String) -> String:
  i18n.es.if(i18n.look(i18n.table(), s), s)

# whether s has a small letter: a text with none (a move, "R'", a number) is
# no word, so it stays as it is
def i18n.wordy(s: String) -> Bool:
  match s:
    case SNil{}:
      False{}
    case SCon{c, t}:
      i18n.lz(Bool, Char.is_lower(c), u => True{}, u => i18n.wordy(t))

# s in lang ("es": Spanish; else as it is, English)
def i18n.tr(+lang: String, +s: String) -> String:
  i18n.lz(String, Bool.and(String.eq(lang, "es"), i18n.wordy(s)), u => i18n.es(s), u => s)

# The visitor's colors, in Spanish
# --------------------------------

# Scheme.bend's colors (0 white, 1 yellow, 2 red, 3 orange, 4 green, 5 blue,
# 6 pink, 7 purple, 8 black, 9 grey), in Spanish
def i18n.cols() -> List<&2, Wd>:
  [Wd{"0", "blanco", "blanca"}, Wd{"1", "amarillo", "amarilla"}, Wd{"2", "rojo", "roja"},
   Wd{"3", "naranja", "naranja"}, Wd{"4", "verde", "verde"}, Wd{"5", "azul", "azul"},
   Wd{"6", "rosa", "rosa"}, Wd{"7", "morado", "morada"}, Wd{"8", "negro", "negra"},
   Wd{"9", "gris", "gris"}]

# a Spanish color word: its color (a digit) and whether it is feminine
def i18n.col.of(ws: List<&2, Wd>, +w: String) -> Maybe<&2, Cw>:
  match ws:
    case Nil{}:
      None{}
    case Con{Wd{+c, +m, +f}, t}:
      i18n.lz(Maybe<&2, Cw>, Bool.or(String.eq(w, m), String.eq(w, f)),
        u => Some{Cw{c, Bool.and(String.eq(w, f), Bool.not(String.eq(m, f)))}},
        u => i18n.col.of(t, w))

# where char c is in s, from i (99: nowhere)
def i18n.idx(s: String, +c: Char, +i: U32) -> U32:
  match s:
    case SNil{}:
      99
    case SCon{+x, t}:
      i18n.lz(U32, Char.is_eq(x, c), u => i, u => i18n.idx(t, c, U32.add(i, 1)))

def i18n.char.at(s: String, +i: U32) -> String:
  String.take(String.drop(s, U32.to_nat(i)), 1n)

# color c (a digit) in Spanish, feminine if fem
def i18n.col.name(+c: String, +fem: Bool) -> String:
  Maybe.default(&2, String, i18n.wd.of(i18n.cols(), c, Bool.pick(U32, fem, 2, 1)), c)

# a color word of the standard scheme's, as the scheme of faces fs has that
# face (the standard's faces U R F D L B are 0 2 4 1 3 5)
def i18n.say.col(m: Maybe<&2, Cw>, +fs: String, +w: String) -> String:
  match m:
    case None{}:
      w
    case Some{Cw{+c, +fem}}:
      +i = i18n.idx("024135", Maybe.default(&2, Char, String.get(c, 0n), '0'), 0)
      +n = i18n.char.at(fs, i)
      +out = Bool.pick(String, Bool.or(U32.is_gt(i, 5), String.is_empty(n)), i18n.col.name(c, fem), i18n.col.name(n, fem))
      Bool.pick(String, i18n.is.cap(w), i18n.cap(out), out)

def i18n.say.word(+fs: String, +w: String) -> String:
  i18n.say.col(i18n.col.of(i18n.cols(), String.to_lower(w)), fs, w)

def i18n.say.go(s: String, +fs: String, +w: String) -> String:
  match s:
    case SNil{}:
      i18n.say.word(fs, String.reverse(w))
    case SCon{+c, +t}:
      i18n.lz(String, Char.is_alpha(c), u => i18n.say.go(t, fs, SCon{c, w}),
        u => i18n.say.word(fs, String.reverse(w)) ++ SCon{c, i18n.say.go(t, fs, SNil{})})

# a Spanish text in the colors of the scheme whose faces are fs (U R F D L B,
# a digit each: Scheme.bend's sc.faces.of)
def i18n.say(+fs: String, s: String) -> String:
  i18n.say.go(s, fs, SNil{})

# The page's own text
# -------------------

def i18n.html.of(ts: List<&2, Tr>, +k: String) -> String:
  match ts:
    case Nil{}:
      ""
    case Con{Tr{+key, +es}, t}:
      i18n.lz(String, String.eq(key, k), u => es, u => i18n.html.of(t, k))

# the Spanish of index.html's piece data-t=k ("" if none)
def i18n.html(+k: String) -> String:
  i18n.html.of(i18n.page(), k)

def i18n.keys.go(ts: List<&2, Tr>) -> String:
  match ts:
    case Nil{}:
      ""
    case Con{Tr{+key, +es}, t}:
      key ++ "\n" ++ i18n.keys.go(t)

# every key i18n.page has, a line each (the flake's check: index.html's
# data-t keys are all here)
def i18n.keys() -> String:
  i18n.keys.go(i18n.page())
