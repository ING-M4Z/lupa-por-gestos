; =============================================================================
; lupa_gesto.ahk  ·  Versión 0.9 (2026-12-30)
; -----------------------------------------------------------------------------
; QUÉ HACE
;   Abre y cierra la Lupa nativa de Windows (Magnify.exe) con un gesto
;   circular del puntero:
;     - Girar en sentido ANTIHORARIO  -> abre la lupa
;     - Girar en sentido HORARIO      -> cierra la lupa
;   Con la lupa en vista de LENTE, sigue lo que se escribe: si el cursor de
;   texto (el que parpadea) queda fuera de lo que muestra el lente, lleva el
;   puntero hasta él y el lente lo acompaña. Mientras siga dentro, no mueve
;   nada. En la Lupa de Windows hay que desactivar «Seguir el cursor de
;   texto» para que no lo centre ella.
;
; CÓMO SE USA
;   1. Instalar AutoHotkey v2 (https://www.autohotkey.com, versión 2.x).
;   2. Doble clic en este archivo. Aparece una "H" verde en la bandeja.
;   3. Gire el puntero ~1,5 vueltas en menos de 1,5 s, con un círculo de
;      tamaño mediano (ver RADIO_MIN y RADIO_MAX).
;   4. Para arrancar con Windows: Win+R -> shell:startup -> pegar ahí un
;      acceso directo a este archivo.
;   Menú de la bandeja (clic derecho en la "H"): pausar, diagnóstico, salir.
;
; CÓMO DETECTA EL GIRO
;   Lee la posición del mouse cada INTERVALO_MS y guarda los puntos del
;   último TIEMPO_MAX_MS (ventana móvil). Desde el punto actual hacia atrás
;   suma los cambios de dirección; al juntar VUELTAS x 360° compara la
;   primera y la última vuelta del gesto y comprueba:
;     - radio medio entre RADIO_MIN y RADIO_MAX (px lógicos),
;     - trazo redondo: los puntos no se alejan del radio medio más de
;       TOLERANCIA_FORMA (fracción),
;     - área fija: el centro de la última vuelta no se ha movido respecto al
;       de la primera más de DESPLAZ_MAX x radio (descarta espirales que
;       recorren la pantalla).
;   Si todo cumple, ejecuta la acción según el signo. En pantalla el eje Y va
;   hacia abajo, así que la suma positiva es horario y la negativa antihorario.
;   Se reinicia si el mouse se detiene, si zigzaguea o si hay un botón del
;   mouse oprimido (arrastres, órbitas en CAD).
;
; CAMBIOS 0.1 -> 0.2
;   - Radio definido: RADIO_MIN / RADIO_MAX (antes solo un ancho mínimo de
;     50 px, que dejaba pasar círculos pequeños), control de redondez y de
;     área fija (DESPLAZ_MAX).
;   - Ventana móvil: ya no hay que empezar el gesto "en limpio" ni cuenta el
;     trazo de llegada; valen las últimas vueltas, así se siente menos forzado.
;   - Diagnóstico: muestra radio, forma y desplazamiento del último gesto.
;   - Radios en píxeles lógicos, escalados según la escala de Windows.
;
; CÓMO SIGUE LO QUE SE ESCRIBE (0.3)
;   Cada SEGUIR_INTERVALO_MS, solo si la lupa está abierta en vista de lente,
;   se acaba de teclear y el mouse lleva quieto SEGUIR_MOUSE_QUIETO_MS:
;     - lee el cursor de texto (método clásico de Windows y, si no responde,
;       el de accesibilidad),
;     - calcula la zona que muestra el lente: alrededor del puntero, de
;       (ancho del monitor x LensWidth %) / aumento, y lo mismo en alto
;       (valores que guarda la Lupa en el registro),
;     - si el cursor de texto está fuera de esa zona, mueve el puntero para
;       que el cursor quede a SEGUIR_MARGEN del borde izquierdo de la zona
;       (deja espacio para seguir escribiendo) y centrado en alto.
;   Programas que no informan su cursor de texto: no hace nada.
;
; CAMBIOS 0.8 -> 0.9  (WhatsApp: la lupa se iba a la derecha)
;   - 2026-12-30: WhatsApp ya no ofrece TextPattern2; se lee con
;     TextPattern.GetSelection. Cuando la línea pasa de unos 400 px el rango
;     del cursor llega vacío y el «carácter siguiente» (ExpandToEnclosingUnit)
;     devuelve el rectángulo de un botón a la derecha del cuadro (60 x 61 px),
;     así que la lupa saltaba lejos del texto.
;   - Ahora, si el rango del cursor está vacío, se usa primero el borde derecho
;     del carácter anterior y solo después el siguiente. Además todo
;     rectángulo se descarta si cae fuera del cuadro de texto (elemento).
;
; CAMBIOS 0.7 -> 0.8  (WhatsApp y barra de direcciones del Explorador)
;   - Esos programas (WinUI 3 / XAML) no informan el cursor de texto ni por la
;     vía clásica ni por MSAA. Si las dos fallan, el ayudante pregunta por UI
;     Automation: elemento con el foco -> TextPattern2.GetCaretRange (o
;     TextPattern.GetSelection) -> rectángulo del rango (o del carácter
;     siguiente o del anterior, porque el cursor no tiene ancho y varios
;     programas devuelven vacío su rectángulo).
;   - WhatsApp (2026-12-28): el elemento con el foco es el panel WebView2 de
;     WinUI, sin texto; el cuadro de mensaje está en el árbol del navegador
;     interno (proceso msedgewebview2.exe hijo de WhatsApp.Root.exe), que da
;     el cursor en coordenadas de pantalla correctas. El ayudante lo busca ahí.
;   - AYUDANTE_ESPERA_MS sube de 1000 a 2000: la primera consulta por UI
;     Automation a un programa puede tardar más de 1 s y no debe excluirlo.
;
; CAMBIOS 0.6 -> 0.7  (la lectura por accesibilidad ya no tumba el script)
;   - En la 0.6 la lectura del cursor por accesibilidad tumbó el script también
;     en msedgewebview2.exe y en explorer.exe («Critical Error: Invalid memory
;     read/write» en ComCall 22). Ese error no se puede atrapar con try.
;   - CAUSA REAL (hallada el 2026-12-17): DllCall("oleacc\...") carga oleacc.dll
;     solo durante la llamada y la descarga al terminar; el objeto que devuelve
;     queda apuntando a código descargado y la llamada siguiente lee memoria
;     inválida. Fallaba en cualquier programa (también en un Edit de prueba);
;     que antes funcionara dependía de si otra cosa tenía oleacc.dll cargada.
;     Arreglo: LoadLibrary("oleacc") una vez, para que quede cargada.
;   - Además, por si un programa cuelga o tumba la lectura de verdad, esa
;     lectura la hace un AYUDANTE: un segundo proceso de AutoHotkey
;     que este script arranca solo (su código va al final de este archivo y se
;     le pasa por la entrada estándar; no hay otro archivo). Si el ayudante se
;     cae, muestra su error o no responde en AYUDANTE_ESPERA_MS, este script lo
;     cierra, agrega el programa a sin_accesibilidad.txt, avisa y arranca otro
;     ayudante. El gesto y la Lupa siguen funcionando.
;   - El ayudante se cierra solo si este script termina.
;   - Ya no se usa acc_en_curso.txt (si quedó uno de la 0.6, se revisa al
;     arrancar, igual que antes).
;
; CAMBIOS 0.5 -> 0.6  (error crítico en AutoCAD)
;   - La 0.5 se cerraba con «Critical Error: Invalid memory read/write» al leer
;     el cursor de texto por accesibilidad en AutoCAD (acc.accLocation vía
;     IDispatch). Ahora se llama a IAccessible::accLocation directamente
;     (ComCall), sin IDispatch.
;   - Candado: antes de cada lectura por accesibilidad se anota el programa en
;     %APPDATA%\lupa_gesto\acc_en_curso.txt y se borra al terminar. Si el
;     script se cae, al arrancar encuentra la anotación, agrega el programa a
;     sin_accesibilidad.txt y avisa; a ese programa no se le consulta más.
;   - SIN_ACCESIBILIDAD: lista manual de programas a los que no consultar;
;     trae acad.exe: en una prueba la consulta a AutoCAD se colgó incluso con
;     la llamada directa.
;
; CAMBIOS 0.4 -> 0.5  (varias pantallas)
;   - Coordenadas reales en cada monitor (DPI por monitor v2). Antes el script
;     veía la segunda pantalla (100 %) agrandada por la escala de la principal
;     (150 %): la posición del cursor de texto caía «fuera» de todo monitor y
;     el puntero se iba a la pantalla principal.
;   - Zoom por pantalla: con «Zoom de cada pantalla de forma independiente»,
;     usa el zoom de cada monitor (PerMonitorZoom, por su ContainerID).
;   - El tamaño del gesto se escala con la escala de la pantalla donde se hace.
;
; CAMBIOS 0.3 -> 0.4
;   - Empujones: tras reubicar el puntero, lo mueve 1 px ida y vuelta cada
;     EMPUJE_MS, EMPUJES veces (~3 s). Motivo: mientras se teclea, la Lupa no
;     sigue al mouse, y al dejar de teclear no vuelve a mirar dónde quedó el
;     puntero hasta un movimiento nuevo; el empujón se lo da.
;   - Requiere ejecutarse como administrador: la Lupa ignora los movimientos
;     de mouse de programas de nivel normal (y también con UI Access).
;
; CAMBIOS 0.2 -> 0.3
;   - Seguimiento de la escritura en vista de lente, con opción en el menú
;     de la bandeja («Seguir lo que escribo»).
; =============================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent
CoordMode "Mouse", "Screen"

; ===================== AJUSTES (cambie solo estos valores) ====================
global VUELTAS          := 1.5    ; vueltas necesarias para disparar
global TIEMPO_MAX_MS    := 1500   ; tiempo en que deben completarse
global RADIO_MIN        := 80     ; radio mínimo del círculo (px lógicos)
global RADIO_MAX        := 400    ; radio máximo del círculo (px lógicos)
global TOLERANCIA_FORMA := 0.35   ; 0 = círculo perfecto; subir si cuesta
global DESPLAZ_MAX      := 0.5    ; cuánto puede moverse el centro (x radio)
global PAUSA_RESET_MS   := 300    ; si el mouse se detiene esto, se reinicia
global PASO_MIN_PX      := 4      ; movimientos menores se ignoran (temblor)
global GIRO_MAX_PASO    := 100    ; grados; un cambio mayor = zigzag, reinicia
global ENFRIAMIENTO_MS  := 1000   ; espera tras cada acción
global INTERVALO_MS     := 10     ; frecuencia de lectura del mouse
global MOSTRAR_AVISO    := true   ; aviso corto junto al puntero
; Programas donde el gesto NO actúa (nombre del .exe), p. ej. ["acad.exe"]
global EXCLUIDOS        := []
; Programas donde NO se lee el cursor de texto por accesibilidad (además de
; los que el script anota solo en %APPDATA%\lupa_gesto\sin_accesibilidad.txt)
; acad.exe: su consulta se cuelga o tumba el script (comprobado el 2026-12-13).
global SIN_ACCESIBILIDAD := ["acad.exe"]
; Tiempo máximo que se espera al ayudante; si no responde, ese programa queda
; sin lectura por accesibilidad.
global AYUDANTE_ESPERA_MS := 2000
; --- Seguir lo que se escribe (vista de lente) ---
global SEGUIR_ESCRITURA       := true   ; también se cambia en el menú
global SEGUIR_MARGEN          := 0.15   ; dónde queda el cursor al reubicar (0 = borde izq., 0.5 = centro)
global SEGUIR_INTERVALO_MS    := 100    ; cada cuánto se revisa
global SEGUIR_TECLA_MS        := 500    ; solo si se tecleó hace menos de esto
global SEGUIR_MOUSE_QUIETO_MS := 700    ; y el mouse lleva quieto al menos esto
global EMPUJES                := 12     ; empujones de 1 px tras reubicar
global EMPUJE_MS              := 250    ; cada cuánto (12 x 250 = 3 s)
global MODO_LENTE             := 3      ; valor de MagnificationMode en vista de lente
; ==============================================================================

global PI := 3.141592653589793
global gIdMonitor := Map()                 ; nombre de monitor -> ContainerID
PorMonitor()                               ; coordenadas reales en cada monitor
OnMessage(0x7E, (*) => gIdMonitor.Clear()) ; WM_DISPLAYCHANGE: se conectó/cambió una pantalla
global gPausado := false, gDiagnostico := false
global gUltX := 0, gUltY := 0, gUltMov := 0, gUltAng := ""
global gPuntos := []                      ; {x, y, t, d} de la ventana móvil
global gUltAccion := 0
global gMedida := {giro: 0, radio: 0, desv: 0, despl: 0}   ; último gesto completo

global gSeguir := SEGUIR_ESCRITURA
global gEmpuje := {n: 0, x: 0, y: 0}

; Ganchos de teclado y mouse: así A_TimeIdleKeyboard y A_TimeIdleMouse cuentan
; solo lo físico (el MouseMove del propio script no cuenta como "mouse movido").
InstallKeybdHook()
InstallMouseHook()

global gSinAcc := Map()
RevisarCaida()
global gAyud := {pid: 0, hwnd: 0, t: 0}, gResp := {id: 0, l: 0}, gUltExclusion := ""
OnMessage(0x8001, AyudanteListo)       ; el ayudante avisa que está listo
OnMessage(0x8003, AyudanteRespuesta)   ; respuesta del ayudante
OnExit((*) => CerrarAyudante())
IniciarAyudante()
ConfigurarBandeja()
MouseGetPos &gUltX, &gUltY
gUltMov := A_TickCount
SetTimer Vigilar, INTERVALO_MS
SetTimer SeguirEscritura, SEGUIR_INTERVALO_MS

; ----------------------------------------------------------------------------
Vigilar() {
    global
    if gPausado
        return
    PorMonitor()
    MouseGetPos &x, &y, &idVentana
    ahora := A_TickCount

    ; Botón oprimido (arrastre, órbita) o programa excluido: no cuenta.
    if GetKeyState("LButton", "P") || GetKeyState("RButton", "P")
        || GetKeyState("MButton", "P") || EnExcluido(idVentana) {
        Reiniciar(x, y, ahora)
        return
    }

    dx := x - gUltX, dy := y - gUltY
    if (Sqrt(dx*dx + dy*dy) < PASO_MIN_PX * EscalaEn(x, y)) {
        if (ahora - gUltMov > PAUSA_RESET_MS)
            Reiniciar(x, y, ahora)
        return                       ; no se mueve el punto de referencia
    }

    ang := Atan2(dy, dx) * 180 / PI
    gUltX := x, gUltY := y, gUltMov := ahora

    if (gUltAng = "") {              ; primer tramo de un intento
        gUltAng := ang
        gPuntos := [{x: x, y: y, t: ahora, d: 0.0}]
        return
    }

    d := ang - gUltAng
    while (d > 180)
        d -= 360
    while (d <= -180)
        d += 360
    gUltAng := ang

    if (Abs(d) > GIRO_MAX_PASO) {    ; zigzag: empieza de nuevo desde aquí
        gPuntos := [{x: x, y: y, t: ahora, d: 0.0}]
        return
    }

    gPuntos.Push({x: x, y: y, t: ahora, d: d})
    ; Ventana móvil: descarta lo más viejo que TIEMPO_MAX_MS.
    while (gPuntos.Length > 1 && ahora - gPuntos[1].t > TIEMPO_MAX_MS)
        gPuntos.RemoveAt(1)

    ; Cuenta hacia atrás desde el punto actual hasta juntar VUELTAS: así el
    ; trazo de llegada al círculo no resta ni estorba la medida de la forma.
    ; kU = donde empieza la última vuelta completa.
    n := gPuntos.Length
    s := 0.0, k := n, kU := 0, completo := false
    while (k > 1) {
        s += gPuntos[k].d
        if (!kU && Abs(s) >= 360)
            kU := k
        if (Abs(s) >= VUELTAS * 360) {
            completo := true
            break
        }
        k--
    }

    if completo {
        ; kP = donde termina la primera vuelta completa del gesto.
        s1 := 0.0, kP := k
        while (kP < n) {
            s1 += gPuntos[kP].d
            if (Abs(s1) >= 360)
                break
            kP++
        }
        v1 := Medir(k - 1, kP), v2 := Medir(kU - 1, n)
        rMed := (v1.r + v2.r) / 2
        gMedida := {giro: s
            , radio: rMed / EscalaEn(x, y)
            , desv:  (v1.desv + v2.desv) / 2
            , despl: rMed > 0 ? Sqrt((v1.cx - v2.cx)**2 + (v1.cy - v2.cy)**2) / rMed : 99}
    }

    if gDiagnostico {
        acum := 0.0
        for p in gPuntos
            acum += p.d
        ToolTip Format("Giro (últimos {:.1f} s): {:+.0f}°  ({:.2f} vueltas)`n"
            . "Último gesto completo:`n"
            . "  Radio: {:.0f} px  (pide {}-{})`n"
            . "  Forma: {:.2f}  (máx {:.2f})`n"
            . "  Desplazamiento: {:.2f}  (máx {:.2f})"
            , TIEMPO_MAX_MS/1000, acum, acum/360
            , gMedida.radio, RADIO_MIN, RADIO_MAX
            , gMedida.desv, TOLERANCIA_FORMA, gMedida.despl, DESPLAZ_MAX)
    }

    if completo && (ahora - gUltAccion >= ENFRIAMIENTO_MS)
        && (gMedida.radio >= RADIO_MIN) && (gMedida.radio <= RADIO_MAX)
        && (gMedida.desv <= TOLERANCIA_FORMA) && (gMedida.despl <= DESPLAZ_MAX) {
        if (s < 0)
            AbrirLupa()
        else
            CerrarLupa()
        gUltAccion := ahora
        Reiniciar(x, y, ahora)
    }
}

; Centro, radio medio (px reales) y desviación relativa del radio de los
; puntos i1..i2 de la ventana.
Medir(i1, i2) {
    global gPuntos
    i1 := Max(i1, 1), n := i2 - i1 + 1
    if (n < 3)
        return {cx: 0, cy: 0, r: 0, desv: 99}
    cx := 0.0, cy := 0.0
    loop n {
        p := gPuntos[i1 + A_Index - 1]
        cx += p.x, cy += p.y
    }
    cx /= n, cy /= n
    suma := 0.0, suma2 := 0.0
    loop n {
        p := gPuntos[i1 + A_Index - 1]
        r := Sqrt((p.x - cx)**2 + (p.y - cy)**2)
        suma += r, suma2 += r*r
    }
    rMed := suma / n
    if (rMed <= 0)
        return {cx: cx, cy: cy, r: 0, desv: 99}
    return {cx: cx, cy: cy, r: rMed, desv: Sqrt(Max(suma2 / n - rMed*rMed, 0)) / rMed}
}

Reiniciar(x, y, ahora) {
    global
    gUltX := x, gUltY := y, gUltMov := ahora
    gUltAng := "", gPuntos := []
}

Atan2(y, x) {
    global PI
    if (x > 0)
        return ATan(y / x)
    if (x < 0)
        return ATan(y / x) + (y >= 0 ? PI : -PI)
    return (y > 0) ? PI / 2 : (y < 0 ? -PI / 2 : 0)
}

EnExcluido(idVentana) {
    global EXCLUIDOS
    if (EXCLUIDOS.Length = 0)
        return false
    try nombre := WinGetProcessName("ahk_id " idVentana)
    catch
        return false
    for ex in EXCLUIDOS
        if (StrLower(nombre) = StrLower(ex))
            return true
    return false
}

; ----------------------------------------------------------------------------
; Seguir lo que se escribe (vista de lente)
SeguirEscritura() {
    global gSeguir, gPausado, gDiagnostico, SEGUIR_TECLA_MS, SEGUIR_MOUSE_QUIETO_MS
    global SEGUIR_MARGEN, MODO_LENTE, gEmpuje, EMPUJES, EMPUJE_MS
    if !gSeguir || gPausado
        return
    if (A_TimeIdleKeyboard > SEGUIR_TECLA_MS) || (A_TimeIdleMouse < SEGUIR_MOUSE_QUIETO_MS)
        return
    if GetKeyState("LButton", "P") || GetKeyState("RButton", "P") || GetKeyState("MButton", "P")
        return
    if !ProcessExist("Magnify.exe")
        return
    lupa := LeerLupa()
    if !lupa || (lupa.modo != MODO_LENTE)
        return
    PorMonitor()
    if !PosCursorTexto(&cx, &cy)
        return

    MouseGetPos &mx, &my
    m := MonitorDe(mx, my)
    ; Zona de la pantalla que muestra el lente (px reales), centrada en el puntero.
    z := ZonaLente(m, lupa)
    if gDiagnostico
        ToolTip Format("Cursor de texto: {}, {}  (pantalla {})`nZona del lente: {:.0f} x {:.0f} alrededor de {}, {}  (pantalla {}, zoom {} %)"
            , cx, cy, MonitorDe(cx, cy).n, z.w, z.h, mx, my, m.n, z.zoom)
    if (Abs(cx - mx) <= z.w / 2) && (Abs(cy - my) <= z.h / 2)
        return                       ; sigue dentro del lente: no se mueve nada

    ; Se reubica según la pantalla del cursor de texto (su tamaño y su zoom).
    mc := MonitorDe(cx, cy)
    zc := ZonaLente(mc, lupa)
    nx := Round(cx + zc.w * (0.5 - SEGUIR_MARGEN))
    ny := cy
    nx := Min(Max(nx, mc.l), mc.r - 1)
    ny := Min(Max(ny, mc.t), mc.b - 1)
    MouseMove nx, ny, 0
    gEmpuje := {n: EMPUJES, x: nx, y: ny}
    SetTimer Empujar, EMPUJE_MS
}

; Empujones de 1 px ida y vuelta para que la Lupa note dónde quedó el puntero.
; Se detiene si el usuario mueve el mouse.
Empujar() {
    global gEmpuje
    if (gEmpuje.n <= 0) {
        SetTimer Empujar, 0
        return
    }
    PorMonitor()
    MouseGetPos &x, &y
    if (Abs(x - gEmpuje.x) > 1) || (y != gEmpuje.y) {
        gEmpuje.n := 0               ; el usuario movió el mouse: manda él
        SetTimer Empujar, 0
        return
    }
    MouseMove (x = gEmpuje.x ? gEmpuje.x + 1 : gEmpuje.x), gEmpuje.y, 0
    gEmpuje.n -= 1
}

; Valores de la Lupa guardados en el registro; false si no se pueden leer.
LeerLupa() {
    k := "HKCU\Software\Microsoft\ScreenMagnifier"
    try {
        r := {modo:    RegRead(k, "MagnificationMode")
            , aumento: RegRead(k, "Magnification")
            , ancho:   RegRead(k, "LensWidth")
            , alto:    RegRead(k, "LensHeight")
            , porPantalla: RegRead(k, "MultiMonitorZoom", 0)}
    } catch
        return false
    return (r.aumento > 0 && r.ancho > 0 && r.alto > 0) ? r : false
}

; Zona de la pantalla m que muestra el lente (px reales) y el zoom usado.
ZonaLente(m, lupa) {
    zoom := lupa.porPantalla ? ZoomDe(m, lupa.aumento) : lupa.aumento
    return {w: (m.r - m.l) * lupa.ancho / 100 / (zoom / 100)
          , h: (m.b - m.t) * lupa.alto  / 100 / (zoom / 100)
          , zoom: zoom}
}

; Zoom de la pantalla m con «zoom de cada pantalla de forma independiente».
; La Lupa lo guarda en PerMonitorZoom con el ContainerID del monitor.
ZoomDe(m, porDefecto) {
    id := IdMonitor(m.nombre)
    if (id != "") {
        try {
            z := RegRead("HKCU\Software\Microsoft\ScreenMagnifier\PerMonitorZoom", id)
            if (z > 0)
                return z
        }
    }
    return porDefecto
}

; ContainerID del monitor (p. ej. «\\.\DISPLAY2» -> {xxxxxxxx-...}); "" si no se halla.
IdMonitor(nombre) {
    global gIdMonitor
    if gIdMonitor.Has(nombre)
        return gIdMonitor[nombre]
    id := ""
    dd := Buffer(840, 0)                    ; DISPLAY_DEVICEW
    NumPut("uint", 840, dd)
    ; EDD_GET_DEVICE_INTERFACE_NAME: DeviceID = \\?\DISPLAY#ABC1234#5&...&UID4354#{...}
    if DllCall("EnumDisplayDevicesW", "str", nombre, "uint", 0, "ptr", dd, "uint", 1) {
        p := StrSplit(StrGet(dd.Ptr + 328, 128, "UTF-16"), "#")
        if (p.Length >= 3)
            try id := RegRead("HKLM\SYSTEM\CurrentControlSet\Enum\DISPLAY\" p[2] "\" p[3], "ContainerID")
    }
    if (id != "")
        gIdMonitor[nombre] := id
    return id
}

; Escala de Windows (1 = 100 %) de la pantalla que contiene el punto.
EscalaEn(x, y) {
    h := DllCall("MonitorFromPoint", "int64", (x & 0xFFFFFFFF) | (y << 32), "uint", 2, "ptr")
    dpi := 0, dpiY := 0
    if !h || DllCall("shcore\GetDpiForMonitor", "ptr", h, "int", 0, "uint*", &dpi, "uint*", &dpiY) != 0 || !dpi
        return A_ScreenDPI / 96
    return dpi / 96
}

; Coordenadas reales en cada monitor (DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2)
; para el hilo actual; se llama al empezar cada temporizador.
PorMonitor() {
    DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")
}

; Posición del cursor de texto en pantalla (x del cursor, y de su centro).
PosCursorTexto(&x, &y) {
    ; 1) Método clásico de Windows (GetGUIThreadInfo del programa activo).
    gti := Buffer(A_PtrSize = 8 ? 72 : 48, 0)
    NumPut("uint", gti.Size, gti)
    hFoco := 0
    if DllCall("GetGUIThreadInfo", "uint", 0, "ptr", gti) {
        hFoco  := NumGet(gti, 8 + A_PtrSize, "ptr")
        hCaret := NumGet(gti, 8 + 5 * A_PtrSize, "ptr")
        rc := 8 + 6 * A_PtrSize
        if hCaret {
            l := NumGet(gti, rc, "int"), t := NumGet(gti, rc + 4, "int")
            b := NumGet(gti, rc + 12, "int")
            pt := Buffer(8, 0)
            NumPut("int", l, "int", t, pt)
            if DllCall("ClientToScreen", "ptr", hCaret, "ptr", pt) {
                x := NumGet(pt, 0, "int"), y := NumGet(pt, 4, "int") + (b - t) // 2
                if (x || y)
                    return true
            }
        }
    }
    ; 2) Accesibilidad (navegadores, Office, etc.): objeto «caret» de la ventana.
    hwnd := hFoco ? hFoco : WinExist("A")
    return CursorPorAccesibilidad(hwnd, &x, &y)
}

; Cursor de texto por accesibilidad (objeto «caret», OBJID_CARET) de la ventana hwnd.
; 0.7: la consulta la hace el ayudante (otro proceso); si el ayudante se cae,
; muestra su error o no responde a tiempo, el programa queda excluido.
CursorPorAccesibilidad(hwnd, &x, &y) {
    global gAyud, gResp, AYUDANTE_ESPERA_MS
    static id := 0
    if !hwnd || (A_PtrSize != 8)
        return false
    try exe := StrLower(WinGetProcessName("ahk_id " hwnd))
    catch
        return false
    if SinAccesibilidad(exe)
        return false
    if !AyudanteListoParaUsar()
        return false
    id := Mod(id, 1000000) + 1
    gResp := {id: 0, l: 0}
    if !DllCall("PostMessage", "ptr", gAyud.hwnd, "uint", 0x8002, "uptr", id, "ptr", hwnd) {
        IniciarAyudante()
        return false
    }
    t0 := A_TickCount
    while (gResp.id != id) {
        motivo := (A_TickCount - t0 > AYUDANTE_ESPERA_MS) ? "no respondió"
            : !ProcessExist(gAyud.pid) ? "se cerró"
            : WinExist("ahk_class #32770 ahk_pid " gAyud.pid) ? "mostró un error" : ""
        if (motivo != "") {
            ; Se cayó (su aviso de error es un diálogo), se colgó o se cerró.
            ExcluirPrograma(exe, motivo)
            IniciarAyudante()
            return false
        }
        Sleep 10
    }
    if !gResp.l
        return false
    x := (gResp.l & 0xFFFFFFFF) - 0x40000000
    y := (gResp.l >> 32) - 0x40000000
    return true
}

; --- Ayudante (0.7) ------------------------------------------------------------
; Segundo proceso de AutoHotkey que hace la lectura por accesibilidad. Su código
; (CodigoAyudante) se le pasa por la entrada estándar: «AutoHotkey64.exe *».
; Mensajes: 0x8001 ayudante -> script (listo, wParam = su ventana)
;           0x8002 script -> ayudante (pedido: wParam = número, lParam = ventana)
;           0x8003 ayudante -> script (respuesta: wParam = número,
;                  lParam = posición empaquetada, 0 = no hay cursor)
IniciarAyudante(codigo := "") {
    global gAyud
    CerrarAyudante()
    if (codigo = "")
        codigo := CodigoAyudante()
    codigo := StrReplace(codigo, "__PADRE__", A_ScriptHwnd)
    try {
        ex := ComObject("WScript.Shell").Exec('"' A_AhkPath '" *')
        ex.StdIn.Write(codigo)
        ex.StdIn.Close()
        gAyud := {pid: ex.ProcessID, hwnd: 0, t: A_TickCount}
    } catch
        gAyud := {pid: 0, hwnd: 0, t: A_TickCount}
}

CerrarAyudante() {
    global gAyud
    if gAyud.pid
        try ProcessClose gAyud.pid
    gAyud := {pid: 0, hwnd: 0, t: 0}
}

; true si el ayudante está listo; si no existe (o no arrancó en 10 s), lo arranca.
AyudanteListoParaUsar() {
    global gAyud
    if !gAyud.pid || !ProcessExist(gAyud.pid) {
        IniciarAyudante()
        return false
    }
    if !gAyud.hwnd {
        if (A_TickCount - gAyud.t > 10000)
            IniciarAyudante()
        return false
    }
    if !DllCall("IsWindow", "ptr", gAyud.hwnd) {
        IniciarAyudante()
        return false
    }
    return true
}

AyudanteListo(wParam, lParam, msg, hwnd) {
    global gAyud
    pid := 0
    DllCall("GetWindowThreadProcessId", "ptr", wParam, "uint*", &pid)
    if (pid && pid = gAyud.pid)
        gAyud.hwnd := wParam
    return 0
}

AyudanteRespuesta(wParam, lParam, msg, hwnd) {
    global gResp
    gResp := {id: wParam, l: lParam}
    return 0
}

; Programa que tumbó o colgó la lectura: no se le consulta más.
ExcluirPrograma(exe, motivo := "") {
    global gSinAcc, gUltExclusion
    gUltExclusion := exe " (" motivo ")"
    if (exe = "" || gSinAcc.Has(exe))
        return
    gSinAcc[exe] := true
    try FileAppend exe "`n", CarpetaDatos() "\sin_accesibilidad.txt", "UTF-8"
    TrayTip "Al leer el cursor de texto en " exe " el ayudante " motivo ". Desde"
        . " ahora no se usa la lectura por accesibilidad en ese programa.", "Lupa por gesto", 0x10
}

; --- Lista de programas sin lectura por accesibilidad ----------------------------
; Archivos en %APPDATA%\lupa_gesto:
;   sin_accesibilidad.txt  programas que tumbaron o colgaron la lectura
;   acc_en_curso.txt       solo de la 0.6 (se revisa al arrancar por si quedó)
CarpetaDatos() {
    d := A_AppData "\lupa_gesto"
    if !DirExist(d)
        DirCreate d
    return d
}

SinAccesibilidad(exe) {
    global SIN_ACCESIBILIDAD, gSinAcc
    for e in SIN_ACCESIBILIDAD
        if (StrLower(e) = exe)
            return true
    return gSinAcc.Has(exe)
}

; Al arrancar: si quedó anotado un programa, el script se cayó consultándolo.
RevisarCaida() {
    global gSinAcc
    d := CarpetaDatos()
    lista := d "\sin_accesibilidad.txt"
    if FileExist(lista)
        loop parse FileRead(lista, "UTF-8"), "`n", "`r"
            if (Trim(A_LoopField) != "")
                gSinAcc[StrLower(Trim(A_LoopField))] := true
    f := d "\acc_en_curso.txt"
    if FileExist(f) {
        exe := StrLower(Trim(FileRead(f, "UTF-8")))
        try FileDelete f
        if (exe != "" && !gSinAcc.Has(exe)) {
            gSinAcc[exe] := true
            FileAppend exe "`n", lista, "UTF-8"
            TrayTip "La última vez el script se cerró leyendo el cursor de texto en " exe
                . ". Desde ahora no se usa la lectura por accesibilidad en ese programa.", "Lupa por gesto", 0x10
        }
    }
}

; Monitor que contiene el punto (el más cercano si ninguno): número, nombre y rectángulo.
MonitorDe(x, y) {
    mejor := 0, dMin := ""
    loop MonitorGetCount() {
        MonitorGet A_Index, &l, &t, &r, &b
        if (x >= l && x < r && y >= t && y < b)
            return {n: A_Index, nombre: MonitorGetName(A_Index), l: l, t: t, r: r, b: b}
        ddx := Max(l - x, 0, x - r + 1), ddy := Max(t - y, 0, y - b + 1)
        d := ddx*ddx + ddy*ddy
        if (dMin = "" || d < dMin)
            dMin := d, mejor := A_Index
    }
    MonitorGet mejor, &l, &t, &r, &b
    return {n: mejor, nombre: MonitorGetName(mejor), l: l, t: t, r: r, b: b}
}

; ----------------------------------------------------------------------------
AbrirLupa() {
    if ProcessExist("Magnify.exe")
        return
    Run "magnify.exe"
    Aviso("🔍 Lupa abierta")
}

CerrarLupa() {
    if !ProcessExist("Magnify.exe")
        return
    Send "#{Esc}"                    ; atajo oficial de Windows para cerrarla
    if !ProcessWaitClose("Magnify.exe", 1)
        try ProcessClose "Magnify.exe"
    Aviso("✖ Lupa cerrada")
}

Aviso(texto) {
    global MOSTRAR_AVISO, gDiagnostico
    if !MOSTRAR_AVISO || gDiagnostico
        return
    ToolTip texto
    SetTimer () => ToolTip(), -800
}

; ----------------------------------------------------------------------------
ConfigurarBandeja() {
    global gSeguir
    A_IconTip := "Lupa por gesto v0.9"
    m := A_TrayMenu
    m.Delete()
    m.Add("Pausar gesto", MenuPausar)
    m.Add("Seguir lo que escribo", MenuSeguir)
    if gSeguir
        m.Check("Seguir lo que escribo")
    m.Add("Modo diagnóstico", MenuDiagnostico)
    m.Add()
    m.Add("Abrir lupa", (*) => AbrirLupa())
    m.Add("Cerrar lupa", (*) => CerrarLupa())
    m.Add()
    m.Add("Recargar script", (*) => Reload())
    m.Add("Salir", (*) => ExitApp())
}

MenuPausar(nombre, pos, menu) {
    global gPausado
    gPausado := !gPausado
    menu.ToggleCheck(nombre)
}

MenuSeguir(nombre, pos, menu) {
    global gSeguir
    gSeguir := !gSeguir
    menu.ToggleCheck(nombre)
}

MenuDiagnostico(nombre, pos, menu) {
    global gDiagnostico
    gDiagnostico := !gDiagnostico
    menu.ToggleCheck(nombre)
    if !gDiagnostico
        ToolTip()
}

; ----------------------------------------------------------------------------
; Código del ayudante (0.7; UI Automation desde la 0.8). Solo ASCII, sin
; comillas simples ni punto y coma, porque va dentro de un texto.
; __PADRE__ se reemplaza por la ventana de este script.
; Lectura: 1) accesibilidad clásica (MSAA, OBJID_CARET de la ventana);
;          2) si no da nada, UI Automation del elemento con el foco:
;             TextPattern2.GetCaretRange (o TextPattern.GetSelection) y el
;             rectángulo de ese rango; si viene vacío (cursor sin ancho),
;             el del carácter que lo contiene o, al final del texto, el
;             borde derecho del carácter anterior.
;          3) si el elemento con el foco no tiene texto (el caso de WhatsApp:
;             es el panel WebView2 de WinUI, que no deja pasar a su contenido),
;             busca la ventana del navegador interno: una Chrome_WidgetWin_1
;             de msedgewebview2.exe cuyo proceso es hijo del programa al
;             frente, y dentro de ella (Chrome_RenderWidgetHostHWND) el
;             elemento con el foco del teclado. Esa ventana se guarda en
;             CACHE_REND mientras no cambie la ventana al frente.
CodigoAyudante() {
    return '
    (
#Requires AutoHotkey v2.0
#NoTrayIcon
#SingleInstance Off
Persistent
global PADRE := __PADRE__
DllCall("LoadLibrary", "str", "oleacc", "ptr")
global IID := Buffer(16)
DllCall("ole32\CLSIDFromString", "wstr", "{618736E0-3C3D-11CF-810C-00AA00389B71}", "ptr", IID)
global IID_TP2 := Buffer(16), IID_TP := Buffer(16)
DllCall("ole32\CLSIDFromString", "wstr", "{506A921A-FCC9-409F-B23B-37EB74106872}", "ptr", IID_TP2)
DllCall("ole32\CLSIDFromString", "wstr", "{32EBA289-3583-42C9-9C59-3B6D9A1E9B6A}", "ptr", IID_TP)
global UIA := 0, CACHE_FG := 0, CACHE_REND := 0
try UIA := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}", "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
OnMessage(0x8002, Pedido)
SetTimer(VerPadre, 2000)
DllCall("PostMessage", "ptr", PADRE, "uint", 0x8001, "uptr", A_ScriptHwnd, "ptr", 0)

VerPadre() {
    if !DllCall("IsWindow", "ptr", PADRE)
        ExitApp
}

Pedido(wParam, lParam, msg, hwnd) {
    SetTimer(Leer.Bind(wParam, lParam), -1)
    return 0
}

Leer(id, h) {
    DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")
    r := LeerMSAA(h)
    if !r
        r := LeerUIA()
    DllCall("PostMessage", "ptr", PADRE, "uint", 0x8003, "uptr", id, "ptr", r)
}

Empaquetar(x, y, hh) {
    if (x = 0 && y = 0 && hh = 0)
        return 0
    return ((y + hh // 2 + 0x40000000) << 32) | (x + 0x40000000)
}

LeerUIA() {
    if !IsObject(UIA)
        return 0
    el := 0, r := 0
    try {
        ComCall(8, UIA, "ptr*", &el)
        if el
            r := CaretDeElemento(el)
    }
    if el
        ObjRelease(el)
    if !r
        r := LeerUIAWebView()
    return r
}

LeerUIAWebView() {
    global CACHE_FG, CACHE_REND
    fg := DllCall("GetForegroundWindow", "ptr")
    if (fg != CACHE_FG) || !DllCall("IsWindow", "ptr", CACHE_REND) {
        CACHE_FG := fg
        CACHE_REND := BuscarRender(fg)
    }
    if !CACHE_REND
        return 0
    raiz := 0, cond := 0, el := 0, r := 0
    try {
        ComCall(6, UIA, "ptr", CACHE_REND, "ptr*", &raiz)
        if raiz {
            v := Buffer(24, 0)
            NumPut("ushort", 11, v, 0)
            NumPut("short", -1, v, 8)
            ComCall(23, UIA, "int", 30008, "ptr", v, "ptr*", &cond)
            if cond {
                ComCall(5, raiz, "int", 4, "ptr", cond, "ptr*", &el)
                if el
                    r := CaretDeElemento(el)
            }
        }
    }
    for p in [el, cond, raiz]
        if p
            ObjRelease(p)
    return r
}

BuscarRender(fg) {
    if !fg
        return 0
    pidFg := 0
    DllCall("GetWindowThreadProcessId", "ptr", fg, "uint*", &pidFg)
    for w in WinGetList("ahk_class Chrome_WidgetWin_1 ahk_exe msedgewebview2.exe") {
        pid := 0
        DllCall("GetWindowThreadProcessId", "ptr", w, "uint*", &pid)
        if (PadreDe(pid) != pidFg)
            continue
        try {
            for h in WinGetControlsHwnd(w)
                if (WinGetClass(h) = "Chrome_RenderWidgetHostHWND")
                    return h
        }
    }
    return 0
}

PadreDe(pid) {
    snap := DllCall("CreateToolhelp32Snapshot", "uint", 2, "uint", 0, "ptr")
    if (snap = -1)
        return 0
    pe := Buffer(568, 0)
    NumPut("uint", 568, pe, 0)
    r := 0
    if DllCall("Process32FirstW", "ptr", snap, "ptr", pe) {
        loop {
            if (NumGet(pe, 8, "uint") = pid) {
                r := NumGet(pe, 32, "uint")
                break
            }
            if !DllCall("Process32NextW", "ptr", snap, "ptr", pe)
                break
        }
    }
    DllCall("CloseHandle", "ptr", snap)
    return r
}

CaretDeElemento(el) {
    tp := 0, rng := 0, arr := 0, r := 0
    try {
        if el {
            ComCall(14, el, "int", 10024, "ptr", IID_TP2, "ptr*", &tp)
            if tp {
                act := 0
                ComCall(10, tp, "int*", &act, "ptr*", &rng)
            } else {
                ComCall(14, el, "int", 10014, "ptr", IID_TP, "ptr*", &tp)
                if tp {
                    ComCall(5, tp, "ptr*", &arr)
                    if arr {
                        n := 0
                        ComCall(3, arr, "int*", &n)
                        if n
                            ComCall(4, arr, "int", 0, "ptr*", &rng)
                    }
                }
            }
            if rng {
                caja := Buffer(16, 0)
                try ComCall(43, el, "ptr", caja)
                r := RectDeRango(rng, caja)
                if !r {
                    cl := 0
                    ComCall(3, rng, "ptr*", &cl)
                    if cl {
                        try {
                            mov := 0
                            ComCall(14, cl, "int", 0, "int", 0, "int", -1, "int*", &mov)
                            if mov
                                r := RectDeRango(cl, caja, true)
                        }
                        ObjRelease(cl)
                    }
                }
                if !r {
                    cl := 0
                    ComCall(3, rng, "ptr*", &cl)
                    if cl {
                        try {
                            ComCall(6, cl, "int", 0)
                            r := RectDeRango(cl, caja)
                        }
                        ObjRelease(cl)
                    }
                }
            }
        }
    }
    for p in [arr, rng, tp]
        if p
            ObjRelease(p)
    return r
}

DentroDeCaja(x, y, caja) {
    l := NumGet(caja, 0, "int"), t := NumGet(caja, 4, "int")
    rr := NumGet(caja, 8, "int"), b := NumGet(caja, 12, "int")
    if (rr <= l) || (b <= t)
        return true
    return (x >= l - 4) && (x <= rr + 4) && (y >= t - 4) && (y <= b + 4)
}

RectDeRango(rng, caja, derecha := false) {
    psa := 0
    ComCall(10, rng, "ptr*", &psa)
    if !psa
        return 0
    sa := ComValue(0x2005, psa)
    n := (sa.MaxIndex() + 1) // 4
    loop n {
        k := derecha ? (n - A_Index) * 4 : (A_Index - 1) * 4
        x := Round(derecha ? sa[k] + sa[k + 2] : sa[k])
        y := Round(sa[k + 1]), hh := Round(sa[k + 3])
        if (hh < 4)
            continue
        if DentroDeCaja(x, y + hh // 2, caja)
            return Empaquetar(x, y, hh)
    }
    return 0
}

LeerMSAA(h) {
    r := 0, pAcc := 0
    if DllCall("oleacc\AccessibleObjectFromWindow", "ptr", h, "uint", 0xFFFFFFF8, "ptr", IID, "ptr*", &pAcc) = 0 && pAcc {
        vc := Buffer(24, 0)
        NumPut("ushort", 3, vc, 0)
        x := 0, y := 0, w := 0, hh := 0
        try {
            ComCall(22, pAcc, "int*", &x, "int*", &y, "int*", &w, "int*", &hh, "ptr", vc)
            if !(x = 0 && y = 0 && hh = 0)
                r := ((y + hh // 2 + 0x40000000) << 32) | (x + 0x40000000)
        }
        ObjRelease(pAcc)
    }
    return r
}
    )'
}
