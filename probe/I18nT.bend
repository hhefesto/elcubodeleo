import Base
import ../web/I18n.bend as I

# web/I18n.bend, tried: sentences the page makes, each in Spanish as it
# should come out (a pattern with no hole; holes in holes; a feminine hole;
# a hole said word by word; a text that is no word; English as it is), and a
# Spanish text in the Japanese colors (i18n.say). Then every key of
# i18n.page(), for the flake's check that index.html's are all there. A line
# that starts "FAIL" is a sentence said wrong.

def t(+lang: String, +en: String, +want: String) -> String:
  +got = I.i18n.tr(lang, en)
  Bool.pick(String, String.eq(got, want), "ok   " ++ en, "FAIL " ++ en ++ "\n  got:  " ++ got ++ "\n  want: " ++ want) ++ "\n"

def say(+fs: String, +es: String, +want: String) -> String:
  +got = I.i18n.say(fs, es)
  Bool.pick(String, String.eq(got, want), "ok   " ++ es, "FAIL " ++ es ++ "\n  got:  " ++ got ++ "\n  want: " ++ want) ++ "\n"

def tries() -> String:
  t("es", "Scramble", "Mezclar")
  ++ t("es", "Step 3 of 7: F2L: the front right pair, case 21, H + Ua perm.", "Paso 3 de 7: F2L: el par frontal derecho, caso 21, H + Ua perm.")
  ++ t("es", "A short way back: 21 moves so far. Still looking for the shortest... 12 s of 240 s. So far every way back shorter than 14 moves was ruled out.",
       "Un camino corto de vuelta: 21 movimientos hasta ahora. Aún buscando el más corto... 12 s de 240 s. Hasta ahora, se descartó todo camino de vuelta de menos de 14 movimientos.")
  ++ t("es", "Cross: the back edge", "Cruz: la arista trasera")
  ++ t("es", "The up-right-front corner has stickers white, red and pink: no corner has those colors.",
       "La esquina superior-derecha-frontal tiene stickers blanco, rojo y rosa: ninguna esquina tiene esos colores.")
  ++ t("es", "Each color must be on exactly 9 stickers, but: white 8, red 10.", "Cada color tiene que estar en exactamente 9 stickers, pero: blanco 8, rojo 10.")
  ++ t("es", "The red center facing you, the white center on top (turn the cube a quarter to the left).",
       "El centro rojo hacia ti, el centro blanco arriba (gira el cubo un cuarto de vuelta a la izquierda).")
  ++ t("es", "1,234,567 positions searched in 1.3 s, on 8 cores of this device", "1,234,567 posiciones exploradas en 1.3 s, en 8 núcleos de este dispositivo")
  ++ t("es", "Solved the Beginner's way, in 98 moves. The fewest moves: 21.", "Resuelto con el método “Principiante”, en 98 movimientos. El mínimo: 21.")
  ++ t("es", "1 move", "1 movimiento")
  ++ t("es", "No answer in 240.0 s.", "Sin respuesta en 240.0 s.")
  ++ t("es", "photo 2, the red face, taken: tap to take it again", "foto 2, la cara roja, tomada: tócala para volver a tomarla")
  ++ t("es", "The solver could not start here: down", "El solucionador no pudo arrancar aquí: no responde")
  ++ t("es", "R U F'", "R U F'")
  ++ t("en", "Scramble", "Scramble")
  ++ say("024531", "el amarillo arriba, el centro Azul, la cara amarilla, la cara blanca", "el azul arriba, el centro Amarillo, la cara azul, la cara blanca")

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print(tries())
    IO.print("keys:\n" ++ I.i18n.keys())
