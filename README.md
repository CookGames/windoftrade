# Wind of Trade

**[Jugar en el navegador](https://cookgames.github.io/windoftrade/)**

Versión 0.33.0 de comercio y aventura en 3D con cámara isométrica. Recorre quince poblaciones, acepta encargos y explora los territorios de trece clases de monstruos. Puedes continuar tras alcanzar 500 de oro.

![El valle en Godot](Docs/valle.png)

## Inicio

Abre el enlace en un navegador con WebGL 2. En móvil se juega en horizontal: si lo tienes en vertical, una pantalla te pide girarlo y la partida queda en pausa. Apoya el dedo en la mitad izquierda de la pantalla y arrástralo para dirigir al mercader. El joystick es invisible. Cuanto más deslices el dedo, más rápido caminarás. Suelta para detenerte. En ordenador puedes hacer clic en el terreno. Para cruzar el mar, entra al mercado del puerto y compra un pasaje.

Para desarrollar, importa `project.godot` en Godot 4.7.2 y pulsa F5. La escena principal es `valle.tscn`. El escritorio utiliza Forward+ y la exportación web utiliza Compatibility con WebGL 2 y un solo hilo. Con las plantillas web instaladas, crea la carpeta `build` y ejecuta `godot --headless --path . --export-release Web build/index.html`. La rama `gh-pages` contiene la exportación pública.

En el equipo de desarrollo con Intel HD 620 y controlador 23.20.16.4905, el inicio gráfico por hardware falla. En Windows, **Jugar-ForwardPlus.cmd** ejecuta Forward+ mediante SwiftShader de Edge. Usa la CPU y puede ir más lento. Busca Godot en Descargas o como godot.exe en el PATH. El ajuste solo afecta a ese proceso. Para abrir el editor así, ejecuta `Jugar-ForwardPlus.cmd --editor`.

## Combate en móvil

- Arrastra el pulgar izquierdo para moverte. Mantén el botón de la **espada**, a la derecha, para golpear al enemigo más cercano que esté a tu alcance. En ordenador puedes mantener la barra espaciadora.
- El mapa muestra enemigos con rombos. Puedes tocar un rombo para acercarte. Los caminos y los pueblos son zonas seguras; fuera de ellos abundan los monstruos. El viaje automático a un punto del mapa prefiere los caminos.
- Si golpeas a un monstruo, te persigue y ataca también dentro de los caminos y los pueblos hasta que te alejas o pasan 12 segundos sin lucha. Mientras te persigue no recuperas vida.
- Cada monstruo deja su propio trofeo y, a veces, uno raro más valioso. No ocupan carga y se venden al **tendero** de cualquier ciudad. Todos reaparecen a los 2 minutos de juego, salvo que estés a menos de 7 metros de su guarida.
- Cuanto más lejos de los caminos, más fuertes son. La pantalla indica el nivel de la zona, de 1 a 6. Los jefes (ogros, gólems y dragones) viven en los puntos más apartados.
- Los monstruos débiles enseñan cada vez menos: la experiencia baja cuando tu nivel supera en más de cuatro veces el del monstruo.
- Cada monstruo puede soltar sus propias piezas de equipo y, con menos frecuencia, cualquier otra. Acércate al cofre con el haz de color antes de 90 segundos para recogerlo. Los ogros y los gólems siempre sueltan una pieza rara o mejor; los dragones, una épica o legendaria.
- Hay nueve huecos (arma, casco, armadura, botas, amuleto, guantes, pantalones y dos anillos) y 30 piezas de cada clase, 240 en total, con cinco rarezas: común, poco común, rara, épica y legendaria. Las épicas y legendarias no se venden en tiendas. Cada pieza tiene su propio aspecto, visible en el personaje y en la miniatura del panel **Equipo**, que se gira arrastrándola. Toca un hueco para filtrar el inventario. Las armas son modelos CC0; los créditos están en `armas/README.md`.
- Cada nivel aumenta el ataque y la vida máxima, y da 2 puntos para repartir entre fuerza, vitalidad, resistencia, destreza y suerte. La defensa aumenta cada dos niveles. Se recupera vida en los pueblos. Una derrota te devuelve a la última población visitada y cuesta el 10 % del oro, redondeado hacia abajo.

## Comercio

- Camina con **WASD** o las **flechas**. Pulsa **E** junto a las casas y usa el ratón para comprar o vender. Cierra el mercado con **Esc**.
- Abre el mapa con **M** y ajusta la distancia de la cámara con la rueda del ratón.
- Los menús comparten una ventana (`ventana.gd`, aspecto en `menus/`). Arriba están las secciones Personaje, Equipo, Encargos, Caravana, Logros, Mapa y Ajustes, y la tienda o la taberna si estás junto a su encargado. Se cierran con la × o tocando fuera. En el mercado se elige la cantidad por toque: 1, 5 o todo lo posible.
- El mapamundi ocupa casi toda la pantalla. Arrástralo para moverte y usa **+**, **−**, **Ver todo** o la rueda del ratón para el zoom. El punto rojo marca tu posición. Toca un pueblo o un punto transitable de tu región para iniciar el recorrido. Usa el joystick o el teclado para desviarte.
- Para completar el primer encargo, compra cuatro unidades de trigo en Trigales y pulsa el encargo para ir a Pinar. Al llegar, pulsa **Entregar** para cobrar la venta y la prima. La mochila admite 12 unidades, ampliables en la taberna.
- Busca seis alijos escondidos fuera de los caminos. Acércate a cada uno para recoger 25 de oro.
- Puedes fundar **una ciudad propia** en una de las cinco parcelas del mapa (banderas blancas), desde el nivel 3 y 600 de oro. El **alcalde** abre su panel. En **Edificios** se construye con oro y mercancías de la mochila o del almacén; ningún edificio puede superar al ayuntamiento. En **Gestión** se reparten los vecinos y se mueve el almacén. Produce 2 unidades por vecino y hora, más lo que sumen la parcela y la taberna, también con el juego cerrado (8 horas como máximo). Con el edificio del mercado, la pestaña **Mercado** vende los ocho productos: lo que fabrica la ciudad a 1,5 veces el precio medio y lo demás a 2,5, menos 0,1 por cada mejora del mercado. También compra lo que lleves en la mochila. Las reglas están en `ciudad.gd`.
- Puedes comprar **una casa** en cualquier pueblo (cartel «Se vende», 1000 de oro) y montar un **taller** (1000 de oro) de cinco niveles que fabrica su producto: molino, serrería, telar, salina, fragua, colmenar, bodega o pesquería. Desde el almacén, **Coger** lo pasa a la mochila y **Vender** lo pone en el mostrador. Un **vendedor** (500 de oro) atiende a los clientes y guarda el oro, y un **mozo de carga** (1000 de oro) repone el mostrador desde el almacén. Todo sigue con el juego cerrado, 8 horas como máximo. Las reglas están en `casa.gd`.
- En el **tablón** de cada ciudad hay tres encargos nuevos cada 4 horas: una entrega, una caza y un paquete urgente con reloj. Se llevan tres a la vez, y hasta ocho según la fama global (10, 25, 50, 90 y 150). Dan oro, fama y, a veces, equipo. Hay dos famas: la **global** sube con los encargos, y la **de cada ciudad** sube con sus encargos y al vender allí durante sus sucesos (1 punto cada 4 unidades). La de la ciudad mejora sus precios, hasta un 10 %. Las reglas están en `encargos.gd`; los 31 **logros** y los seis títulos, en `metas.gd`.
- La **música, el ambiente y los efectos** los compone `sonido/generar.cjs` (`node sonido/generar.cjs`) y los reproduce `sonido.gd`. Se eligen en Personaje: todo, sin música o apagado.
- El **día** dura 16 minutos y a ratos **llueve**. Depende de la hora real (`clima.gd`). De noche los monstruos pegan un 25 % más, dan un 30 % más de experiencia y sueltan más y mejor equipo. Con lluvia te ven de más cerca, y el trigo, la sal y el pescado se pagan un 20 % más donde no se producen.
- Toca el indicador de **oro y carga**, o pulsa **C**, para desplegar las mercancías que llevas (`alforja.gd`).
- Puedes comprar **una caravana** (pestaña Caravana del tablón o del botón de encargos). Va y viene por los caminos entre las dos ciudades que elijas; en cada una vende lo que trae y compra el producto local con el dinero de su caja, también con el juego cerrado (8 horas como máximo). Se ve por los caminos y en el mapa. Las reglas están en `caravana.gd` y el dibujo en `carreta.gd`.
- Cada ciudad tiene **población** (`poblacion.gd`). Empieza en 200 habitantes y crece con lo que compras y vendes (1 por unidad, el doble en sus sucesos), con los encargos (8) y un poco con los mercaderes y tu mostrador. Nunca baja. Las etapas son aldea, pueblo (400), villa (800), ciudad (1600) y gran ciudad (3000). En cada una los precios bajan menos al vender y llegan más clientes a tu mostrador; el tablón gana una oferta en villa y otra en gran ciudad. En tu ciudad propia, las casas marcan el máximo. La muralla echa a los monstruos de dentro. Al crecer aparecen casas, empalizada, fuente, puestos, guardias, muralla de piedra y torres (`urbes.gd`). Los sitios están calculados en `solares.gd`; si cambias los pueblos o los caminos, genéralos de nuevo con `Tests/solares.gd`.
- Por los caminos viajan 36 **mercaderes** que compran y venden con los mismos precios que tú y los hacen bajar. Ellos y los vecinos compran en tu mostrador. Están en `gente.gd`. No cruzan a Isla Sal ni comercian con el juego cerrado.
- En cada pueblo hay un **comerciante** (mercado y barco), un **tabernero** y un **tendero** (equipo y botín). Acércate y pulsa **Hablar**, la tecla E o sobre el propio personaje. Al tabernero se le compran mejoras permanentes: mochila, huecos de equipo, vida, experiencia y velocidad.
- Viaja entre Puerto Sol e Isla Sal por 20 de oro por trayecto. Se reservan 20 para el regreso.
- Cada mercado compra y vende los ocho productos. El que produce la ciudad sale barato; los demás son importados y cuestan 2,5 veces su precio. Pulsa **Más** para ver el resto.
- El precio de venta baja un 2 % por unidad vendida, hasta la mitad, y se recupera en unos 6 minutos. El mercado indica si está alto, normal o bajo. A veces hay escasez de un producto (+60 %) o una feria (+25 % en todo lo de fuera) en una ciudad durante un máximo de 10 minutos. Las reglas están en `mercado.gd`.

![Casa con taller, mostrador y clientes en Fragua](Docs/mostrador.png)

![Los ocho talleres, en los niveles 1 y 5](Docs/talleres.png)

![Pinar convertida en gran ciudad](Docs/gran-ciudad.png)

![Noche de lluvia en Pinar](Docs/noche.png)

![Tablón de encargos en Pinar](Docs/encargos.png)

![Compraventa en Trigales](Docs/mercado.png)

![Mapamundi con la posición del jugador](Docs/mapamundi.png)

Cada ciudad tiene edificios según su producto: molino y trigal, aserradero, telar, salinas, herrería, colmenas, bodega o barcas de pesca, entre otros. El velero procede del [Pirate Kit de Kenney](barco/README.md) con licencia CC0.

Los materiales PBR del terreno, la madera, las tejas y el yeso proceden de [Poly Haven](pbr/README.md) con licencia CC0.

![Partida en un móvil en horizontal](Docs/movil.png)

El precio de compra es fijo: un 50 % más que el precio de venta habitual en el mismo mercado, o un 150 % más si la ciudad no produce ese producto. En la web, la partida se guarda en tu cuenta; en escritorio, en el equipo. Los edificios, las vallas y los troncos ocupan espacio. La costa delimita el terreno transitable.

El mundo y el mercader se generan en Godot al ejecutar la escena. El personaje de `mercader.gd` usa una malla con pesos de deformación y 15 huesos. La animación depende de la velocidad. Los viajeros siguen caminos y el jugador puede explorar libremente.

## Pruebas

Tras importar los recursos, ejecuta `godot --headless --path . --script Tests/pruebas.gd`. Comprueba las rutas, el joystick, el combate con dos dedos, el equipo, los mercados y la recuperación de la partida. En modo gráfico también verifica Forward+ y actualiza las capturas de escritorio. Añade `-- comercio`, `-- aventura`, `-- ciudad`, `-- casa`, `-- encargos`, `-- sonido`, `-- clima`, `-- urbes` o `-- caravana` para ejecutar solo ese bloque; los nueve pueden ejecutarse a la vez.

## Gráficos

`ambiente.gd` reúne la luz, el resplandor, los rayos de sol, los faroles y la corrección de color; los materiales están en `pbr/`. Los rayos, los halos y la niebla baja son mallas y valen para la web; en Forward+ se añaden niebla volumétrica y oclusión ambiental, que el navegador no admite. Cerca de la costa, una segunda cámara dibuja la escena simétrica respecto al agua y el mar la usa como reflejo plano. `ruido.gd` genera el ruido que varía los materiales, el follaje, el agua, la niebla y las calcomanías. `mapa.gd` instancia la hierba y las calcomanías de cada sector, `particulas.gd` reúne las partículas y `monstruos.gd` los monstruos con esqueleto (créditos en `monstruos/README.md`). El modo de compatibilidad ilumina en sRGB, por eso usa otras intensidades. **Gráficos: altos/bajos** está en la pestaña Atributos; en la web bajan solos por debajo de 26 fotogramas por segundo.

## Publicar una versión

Cambia el número en `project.godot` y en `VERSION` de `web/inicio.html`, y añade la entrada al principio de `web/novedades.json`. Las pruebas comprueban que los tres coinciden. Sube `novedades.json` a `gh-pages` junto con la exportación: la página lo consulta al abrirse, al volver a ella y cada 10 minutos para ofrecer el botón de actualizar. Tras actualizar, el jugador ve los cambios desde la última versión que abrió.

## Guardado en la nube

La web usa Supabase con la URL y la clave publicable de `web/inicio.html`. El proyecto necesita autenticación por contraseña, sin confirmación por correo, y la migración de `supabase/migrations`. Si dejas vacías la URL y la clave, el juego guarda en el navegador y no pide cuenta. No incluyas claves privadas en la web.

El navegador conserva cada cambio y lo envía a la nube cada 20 segundos. Las compras, entregas, mejoras y derrotas se envían con una separación mínima de 3 segundos. También se envía al ocultar la página. Las partidas de versiones anteriores se convierten al cargarlas. Como en la 0.13 las ciudades han cambiado de sitio, las partidas anteriores continúan en el último pueblo visitado.
