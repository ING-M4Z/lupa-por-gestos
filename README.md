# Lupa por gestos

Script de AutoHotkey v2 que abre y cierra la Lupa de Windows con un gesto circular del mouse, y hace que el lente siga lo que se escribe.

Versión vigente: **0.9** (`lupa_gesto.ahk`). Las versiones anteriores están en `historial/`.

## Qué hace

- **Giro antihorario**, 1,5 vueltas en menos de 1,5 s: abre la Lupa (`Magnify.exe`).
- **Giro horario**, 1,5 vueltas en menos de 1,5 s: la cierra (`Win + Esc`).
- Solo cuenta un círculo mediano (radio de 80 a 400 px lógicos), redondo y hecho en un sitio fijo. No cuenta mientras haya un botón del mouse oprimido.
- **Sigue la escritura en vista de lente:** si el cursor de texto sale de lo que muestra el lente, el script lleva el puntero hasta él. Al mover el mouse, manda el mouse. Se apaga en el menú de la «H» de la bandeja, en «Seguir lo que escribo».
- **Varias pantallas:** usa la posición, la escala y el zoom de cada una.

## Requisitos

- Windows 11 (donde se ha probado).
- AutoHotkey v2 (probado con 2.0.33), instalado para todo el equipo:

  ```powershell
  winget install AutoHotkey.AutoHotkey --scope machine
  ```

- Ejecutarlo **como administrador** para que el lente siga la escritura: la Lupa ignora los movimientos de mouse que envía un programa de nivel normal. Sin administrador, el gesto funciona, pero el lente no sigue lo que se escribe.

## Instalación

1. Descargar `lupa_gesto.ahk` en una carpeta fija.
2. Para probarlo, doble clic en el archivo. Aparece una «H» verde en la bandeja.
3. Para que arranque con Windows, crear una tarea en el Programador de tareas:
   - Desencadenador: al iniciar sesión.
   - Marcar «Ejecutar con los privilegios más altos».
   - Programa: `C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe`
   - Argumentos: la ruta completa de `lupa_gesto.ahk`, entre comillas.
   - Quitar el límite de tiempo de ejecución.

## Ajustes

Están al comienzo del script. Para calibrar, clic derecho en la «H» y **Modo diagnóstico**: muestra el giro, el radio, la forma y el desplazamiento del último gesto.

| Ajuste | Valor | Cuándo cambiarlo |
|---|---|---|
| `VUELTAS` | 1.5 | Se activa sin querer: subir. Cuesta activarlo: bajar |
| `TIEMPO_MAX_MS` | 1500 | Usted gira despacio: subir |
| `RADIO_MIN` / `RADIO_MAX` | 80 / 400 | Tamaño del círculo, en px lógicos |
| `TOLERANCIA_FORMA` | 0.35 | Los círculos salen ovalados y no dispara: subir |
| `DESPLAZ_MAX` | 0.5 | El círculo se corre y no dispara: subir |
| `PASO_MIN_PX` | 4 | El puntero tiembla: subir |
| `EXCLUIDOS` | `[]` | Programas donde el gesto no debe actuar, p. ej. `["acad.exe"]` |
| `SIN_ACCESIBILIDAD` | `["acad.exe"]` | Programas donde no se lee el cursor por accesibilidad |
| `AYUDANTE_ESPERA_MS` | 2000 | Espera máxima al ayudante |
| `SEGUIR_MARGEN` | 0.15 | Dónde queda el cursor: 0 = borde izquierdo, 0.5 = centro |
| `SEGUIR_MOUSE_QUIETO_MS` | 700 | El lente salta mientras mueve el mouse: subir |
| `EMPUJES` / `EMPUJE_MS` | 12 / 250 | El lente tarda en llegar: subir `EMPUJES` |

## Cómo lee el cursor de texto

Prueba tres vías, en este orden: la clásica de Windows, la de accesibilidad (MSAA) y UI Automation. Las dos últimas corren en un proceso ayudante que el script arranca solo, así que se ven dos procesos `AutoHotkey64`.

Si un programa cuelga o tumba al ayudante, el script lo anota en `%APPDATA%\lupa_gesto\sin_accesibilidad.txt`, avisa y arranca otro ayudante. Para darle otra oportunidad a ese programa, borrar su línea del archivo.

## Limitaciones

- En programas que no informan su cursor de texto, el lente no sigue la escritura.
- Tras reubicar el lente, el puntero se mueve 1 px varias veces durante unos 3 s. Es necesario para que la Lupa note su nueva posición.
- No está confirmado que funcione en la barra de direcciones del Explorador.

## Versiones

| Versión | Fecha | Cambio |
|---|---|---|
| 0.9 | 2026-12-30 | En WhatsApp el lente ya no se va lejos al escribir líneas largas |
| 0.8 | 2026-12-28 | Sigue la escritura en WhatsApp, por UI Automation |
| 0.7 | 2026-12-17 | Corrige el cierre con error crítico; la lectura por accesibilidad pasa a un ayudante |
| 0.6 | 2026-12-13 | Lectura directa por accesibilidad y lista de programas excluidos |
| 0.5 | 2026-12-10 | Varias pantallas, con la escala y el zoom de cada una |
| 0.4 | 2026-12-08 | El lente acompaña al puntero mientras se escribe |
| 0.3 | 2026-12-08 | Primer seguimiento de la escritura |
| 0.2 | 2026-12-08 | Radio definido y área fija para el gesto |
| 0.1 | 2026-12-08 | Primera versión |

## Licencia

[MIT](LICENSE)
