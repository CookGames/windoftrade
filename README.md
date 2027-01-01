# Wind of Trade

Prototipo 0.2.0 de comercio terrestre y marítimo realizado en Godot 4.7.2 con GDScript y Forward+. Recorre el valle a pie y alcanza 500 de oro. Puedes ganar sin embarcar.

![El valle en Godot](Docs/valle.png)

## Inicio

Importa `project.godot` en Godot 4.7.2 y pulsa F5. La escena principal es `valle.tscn`.

En el equipo de desarrollo con Intel HD 620 y controlador 23.20.16.4905, el inicio gráfico por hardware falla. En Windows, **Jugar-ForwardPlus.cmd** ejecuta Forward+ mediante SwiftShader de Edge. Usa la CPU y puede ir más lento. Busca Godot en Descargas o como godot.exe en el PATH. El ajuste solo afecta a ese proceso. Para abrir el editor así, ejecuta `Jugar-ForwardPlus.cmd --editor`.

## Cómo jugar

- Camina con **WASD** o las **flechas**. Pulsa **E** junto a las casas y usa el ratón para comprar o vender. Cierra el mercado con **Esc**.
- Compra trigo en Trigales, véndelo en Pinar y vuelve con madera. La mochila admite 12 unidades.
- Viaja entre Puerto Sol e Isla Sal por 10 de oro por trayecto. Se reservan 10 para el regreso.

![Compraventa en Trigales](Docs/mercado.png)

Los precios son fijos. Los árboles y edificios son decorativos. La costa delimita el movimiento. La partida se reinicia al salir.

## Pruebas

Tras importar los recursos, ejecuta `godot --headless --path . --script Tests/pruebas.gd`. Comprueba las rutas, el comercio, la victoria, el reinicio y la interfaz. En modo gráfico también verifica Forward+ y actualiza las dos capturas de Docs.
