# Wind of Trade

**[Jugar en el navegador](https://cookgames.github.io/windoftrade/)**

Versión 0.5.0 de comercio terrestre y marítimo en 3D con cámara isométrica. Recorre el valle a pie y alcanza 500 de oro. Puedes ganar sin embarcar.

![El valle en Godot](Docs/valle.png)

## Inicio

Abre el enlace en un navegador con WebGL 2. En móvil, apoya el dedo en la mitad izquierda de la pantalla y arrástralo para dirigir al mercader. El joystick es invisible. Cuanto más deslices el dedo, más rápido caminarás. Suelta para detenerte. En ordenador puedes hacer clic en el terreno. Para cruzar el mar, entra al mercado del puerto y compra un pasaje.

Para desarrollar, importa `project.godot` en Godot 4.7.2 y pulsa F5. La escena principal es `valle.tscn`. El escritorio utiliza Forward+ y la exportación web utiliza Compatibility con WebGL 2 y un solo hilo. Con las plantillas web instaladas, crea la carpeta `build` y ejecuta `godot --headless --path . --export-release Web build/index.html`. La rama `gh-pages` contiene la exportación pública.

En el equipo de desarrollo con Intel HD 620 y controlador 23.20.16.4905, el inicio gráfico por hardware falla. En Windows, **Jugar-ForwardPlus.cmd** ejecuta Forward+ mediante SwiftShader de Edge. Usa la CPU y puede ir más lento. Busca Godot en Descargas o como godot.exe en el PATH. El ajuste solo afecta a ese proceso. Para abrir el editor así, ejecuta `Jugar-ForwardPlus.cmd --editor`.

## Cómo jugar

- Camina con **WASD** o las **flechas**. Pulsa **E** junto a las casas y usa el ratón para comprar o vender. Cierra el mercado con **Esc**.
- Abre el mapa con **M** y ajusta la distancia de la cámara con la rueda del ratón.
- El punto rojo del mapamundi marca tu posición. Toca un pueblo o un punto transitable de tu región para iniciar el recorrido. Usa el joystick o el teclado para desviarte.
- Para completar el primer encargo, compra cuatro unidades de trigo en Trigales y pulsa el encargo para ir a Pinar. Al llegar, pulsa **Entregar** para cobrar la venta y la prima. La mochila admite 12 unidades.
- Busca seis alijos escondidos fuera de los caminos. Acércate a cada uno para recoger 25 de oro.
- Viaja entre Puerto Sol e Isla Sal por 10 de oro por trayecto. Se reservan 10 para el regreso.

![Compraventa en Trigales](Docs/mercado.png)

![Mapamundi con la posición del jugador](Docs/mapamundi.png)

Los materiales PBR del terreno, la madera, las tejas y el yeso proceden de [Poly Haven](pbr/README.md) con licencia CC0.

<img src="Docs/movil.png" alt="Partida en vertical" width="300">

Los precios son fijos y la partida se reinicia al salir. Los edificios, las vallas y los troncos ocupan espacio. La costa delimita el terreno transitable.

El mundo y el mercader se generan en Godot al ejecutar la escena. El personaje de `mercader.gd` usa una malla con pesos de deformación y 15 huesos. La animación depende de la velocidad. Los viajeros siguen caminos y el jugador puede explorar libremente.

## Pruebas

Tras importar los recursos, ejecuta `godot --headless --path . --script Tests/pruebas.gd`. Comprueba las rutas, el joystick, el mapamundi, el comercio, la victoria y el reinicio. En modo gráfico también verifica Forward+ y actualiza las capturas de escritorio.
