# Wind of Trade

Prototipo 0.1 de comercio terrestre en Unity 6. Recorre el valle a pie, compra mercancías y alcanza 500 de oro. El barco de Puerto Sol conecta el continente con Isla Sal. Puedes ganar sin embarcar.

![Mapa del valle y personaje generados en C#](Docs/valle.png)

## Cómo jugar

1. Añade la carpeta del proyecto en Unity Hub. La versión de referencia es Unity 6000.0.23f1.
2. Abre `Assets/Valle.unity` y pulsa Play. El mapa y la cámara se crean al iniciar la escena. El proyecto usa la entrada clásica de Unity (Input Manager).
3. Camina con **WASD** o las **flechas**. Pulsa **E** junto a las casas y usa el ratón para comprar o vender. Cierra el mercado con **Esc**.
4. Prueba a comprar trigo en Trigales, venderlo en Pinar y volver con madera. La mochila admite 12 unidades.
5. Cada pasaje cuesta 10 de oro. Para viajar a la isla necesitas al menos 20 y allí se reservan 10 para regresar.

Los precios son fijos y la partida se reinicia al salir de Play. Los árboles y edificios son decorativos. La costa delimita el movimiento.

## Prueba de la lógica en Windows

Desde PowerShell en la raíz del proyecto, con .NET Framework instalado, ejecuta

```powershell
& C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /out:Smoke.exe Assets\Atlas.cs Assets\Trade.cs Tests\Smoke.cs
.\Smoke.exe
```

La prueba recorre las rutas, valida la economía y genera `preview.png` sin interfaz. La escena y los controles requieren una comprobación en el editor de Unity.
