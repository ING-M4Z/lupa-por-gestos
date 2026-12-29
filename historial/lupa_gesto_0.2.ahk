; =============================================================================
; lupa_gesto.ahk  ·  Versión 0.2 (2026-12-08)
; -----------------------------------------------------------------------------
; QUÉ HACE
;   Abre y cierra la Lupa nativa de Windows (Magnify.exe) con un gesto
;   circular del puntero:
;     - Girar en sentido ANTIHORARIO  -> abre la lupa
;     - Girar en sentido HORARIO      -> cierra la lupa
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
; ==============================================================================

global PI := 3.141592653589793
global ESCALA := A_ScreenDPI / 96          ; px lógicos -> px reales
global gPausado := false, gDiagnostico := false
global gUltX := 0, gUltY := 0, gUltMov := 0, gUltAng := ""
global gPuntos := []                      ; {x, y, t, d} de la ventana móvil
global gUltAccion := 0
global gMedida := {giro: 0, radio: 0, desv: 0, despl: 0}   ; último gesto completo

ConfigurarBandeja()
MouseGetPos &gUltX, &gUltY
gUltMov := A_TickCount
SetTimer Vigilar, INTERVALO_MS

; ----------------------------------------------------------------------------
Vigilar() {
    global
    if gPausado
        return
    MouseGetPos &x, &y, &idVentana
    ahora := A_TickCount

    ; Botón oprimido (arrastre, órbita) o programa excluido: no cuenta.
    if GetKeyState("LButton", "P") || GetKeyState("RButton", "P")
        || GetKeyState("MButton", "P") || EnExcluido(idVentana) {
        Reiniciar(x, y, ahora)
        return
    }

    dx := x - gUltX, dy := y - gUltY
    if (Sqrt(dx*dx + dy*dy) < PASO_MIN_PX * ESCALA) {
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
            , radio: rMed / ESCALA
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
    A_IconTip := "Lupa por gesto v0.2"
    m := A_TrayMenu
    m.Delete()
    m.Add("Pausar gesto", MenuPausar)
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

MenuDiagnostico(nombre, pos, menu) {
    global gDiagnostico
    gDiagnostico := !gDiagnostico
    menu.ToggleCheck(nombre)
    if !gDiagnostico
        ToolTip()
}
