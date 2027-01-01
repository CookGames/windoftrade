# Wind of Trade

**[Jugar en el navegador](https://cookgames.github.io/windoftrade/)**

Versión 0.6.0 de comercio y aventura en 3D con cámara isométrica. Recorre diez poblaciones, acepta encargos y explora los territorios de lobos y bandidos. Puedes continuar tras alcanzar 500 de oro.

![El valle en Godot](Docs/valle.png)

## Inicio

Abre el enlace en un navegador con WebGL 2. En móvil, apoya el dedo en la mitad izquierda de la pantalla y arrástralo para dirigir al mercader. El joystick es invisible. Cuanto más deslices el dedo, más rápido caminarás. Suelta para detenerte. En ordenador puedes hacer clic en el terreno. Para cruzar el mar, entra al mercado del puerto y compra un pasaje.

Para desarrollar, importa `project.godot` en Godot 4.7.2 y pulsa F5. La escena principal es `valle.tscn`. El escritorio utiliza Forward+ y la exportación web utiliza Compatibility con WebGL 2 y un solo hilo. Con las plantillas web instaladas, crea la carpeta `build` y ejecuta `godot --headless --path . --export-release Web build/index.html`. La rama `gh-pages` contiene la exportación pública.

En el equipo de desarrollo con Intel HD 620 y controlador 23.20.16.4905, el inicio gráfico por hardware falla. En Windows, **Jugar-ForwardPlus.cmd** ejecuta Forward+ mediante SwiftShader de Edge. Usa la CPU y puede ir más lento. Busca Godot en Descargas o como godot.exe en el PATH. El ajuste solo afecta a ese proceso. Para abrir el editor así, ejecuta `Jugar-ForwardPlus.cmd --editor`.

## Combate en móvil

- Arrastra el pulgar izquierdo para moverte. Mantén **ATACAR** a la derecha para golpear al enemigo más cercano que esté a tu alcance. En ordenador puedes mantener la barra espaciadora.
- El mapa muestra enemigos con rombos. Puedes tocar un rombo para acercarte. Los caminos y los pueblos son zonas seguras.
- Los lobos dejan colmillos y los bandidos, insignias. El botín va separado de la carga comercial. En cualquier pueblo, abre **Equipo** o **Mercado → Tienda** para venderlo y comprar armas y protección. Pulsa una pieza adquirida para cambiarla.
- Cada nivel aumenta el ataque y la vida máxima. La defensa aumenta cada dos niveles. Se recupera vida en los pueblos. Una derrota te devuelve a la última población visitada y cuesta el 10 % del oro, redondeado hacia abajo.

## Comercio

- Camina con **WASD** o las **flechas**. Pulsa **E** junto a las casas y usa el ratón para comprar o vender. Cierra el mercado con **Esc**.
- Abre el mapa con **M** y ajusta la distancia de la cámara con la rueda del ratón.
- El punto rojo del mapamundi marca tu posición. Toca un pueblo o un punto transitable de tu región para iniciar el recorrido. Usa el joystick o el teclado para desviarte.
- Para completar el primer encargo, compra cuatro unidades de trigo en Trigales y pulsa el encargo para ir a Pinar. Al llegar, pulsa **Entregar** para cobrar la venta y la prima. La mochila admite 12 unidades.
- Busca seis alijos escondidos fuera de los caminos. Acércate a cada uno para recoger 25 de oro.
- Viaja entre Puerto Sol e Isla Sal por 10 de oro por trayecto. Se reservan 10 para el regreso.
- Pulsa **Más** en el mercado para comerciar con hierro, miel, vino y pescado. Fragua, Colmenar, Viñedos y Caleta ofrecen los mejores precios de compra de esos productos.

![Compraventa en Trigales](Docs/mercado.png)

![Mapamundi con la posición del jugador](Docs/mapamundi.png)

Los materiales PBR del terreno, la madera, las tejas y el yeso proceden de [Poly Haven](pbr/README.md) con licencia CC0.

<img src="Docs/movil.png" alt="Partida en vertical" width="300">

Los precios son fijos. El juego guarda la partida en el dispositivo y navegador actuales. Si borras los datos del sitio o usas navegación privada, puedes perder el progreso. Los edificios, las vallas y los troncos ocupan espacio. La costa delimita el terreno transitable.

El mundo y el mercader se generan en Godot al ejecutar la escena. El personaje de `mercader.gd` usa una malla con pesos de deformación y 15 huesos. La animación depende de la velocidad. Los viajeros siguen caminos y el jugador puede explorar libremente.

## Pruebas

La publicación actual guarda en el navegador. La sincronización está pendiente de conectar Supabase. Para activarla se necesita un proyecto dedicado con autenticación por contraseña y sin confirmación por correo para los alias internos, aplicar la migración en `supabase/migrations` y configurar únicamente la URL y la clave publicable en `web/inicio.html` antes de exportar. No incluyas claves privadas en la web.

Tras importar los recursos, ejecuta `godot --headless --path . --script Tests/pruebas.gd`. Comprueba las rutas, el joystick, el combate con dos dedos, el equipo, los mercados y la recuperación de la partida. En modo gráfico también verifica Forward+ y actualiza las capturas de escritorio.
