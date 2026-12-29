; =============================================================================
; lupa_gesto.ahk  ·  Versión 0.1 (borrador, 2026-12-08)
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
;   3. Gire el puntero ~1,5 vueltas en menos de 1,5 s.
;   4. Para arrancar con Windows: Win+R -> shell:startup -> pegar ahí un
;      acceso directo a este archivo.
;   Menú de la bandeja (clic derecho en la "H"): pausar, diagnóstico, salir.
;
; CÓMO DETECTA EL GIRO
;   Lee la posición del mouse cada INTERVALO_MS, calcula la dirección de cada
;   tramo y suma los cambios de dirección. Al llegar a VUELTAS x 360° ejecuta
;   la acción según el signo. En pantalla el eje Y va hacia abajo, así que la
;   suma positiva es horario y la negativa antihorario.
;   Para evitar falsos disparos: ignora temblores, se reinicia si el mouse se
;   detiene, si zigzaguea, si tarda demasiado, si el círculo es muy pequeño o
;   si hay un botón del mouse oprimido (arrastres, órbitas en CAD).
; =============================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent
CoordMode "Mouse", "Screen"

; ===================== AJUSTES (cambie solo estos valores) ====================
global VUELTAS          := 1.5    ; vueltas necesarias para disparar
global TIEMPO_MAX_MS    := 1500   ; tiempo máximo para completarlas
global PAUSA_RESET_MS   := 300    ; si el mouse se detiene esto, se reinicia
global PASO_MIN_PX      := 4      ; movimientos menores se ignoran (temblor)
global GIRO_MAX_PASO    := 100    ; grados; un cambio mayor = zigzag, reinicia
global DIAMETRO_MIN_PX  := 50     ; tamaño mínimo del círculo (ancho y alto)
global ENFRIAMIENTO_MS  := 1000   ; espera tras cada acción
global INTERVALO_MS     := 10     ; frecuencia de lectura del mouse
global MOSTRAR_AVISO    := true   ; aviso corto junto al puntero
; Programas donde el gesto NO actúa (nombre del .exe), p. ej. ["acad.exe"]
global EXCLUIDOS        := []
; ==============================================================================

global PI := 3.141592653589793
global gPausado := false, gDiagnostico := false
global gUltX := 0, gUltY := 0, gUltMov := 0, gUltAng := ""
global gAcum := 0.0, gInicio := 0, gUltAccion := 0
global gMinX := 0, gMaxX := 0, gMinY := 0, gMaxY := 0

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
    if (Sqrt(dx*dx + dy*dy) < PASO_MIN_PX) {
        if (ahora - gUltMov > PAUSA_RESET_MS)
            Reiniciar(x, y, ahora)
        return                       ; no se mueve el punto de referencia
    }

    ang := Atan2(dy, dx) * 180 / PI
    gUltX := x, gUltY := y, gUltMov := ahora

    if (gUltAng = "") {              ; primer tramo de un intento
        gUltAng := ang, gAcum := 0.0, gInicio := ahora
        gMinX := gMaxX := x, gMinY := gMaxY := y
        return
    }

    d := ang - gUltAng
    while (d > 180)
        d -= 360
    while (d <= -180)
        d += 360
    gUltAng := ang

    if (Abs(d) > GIRO_MAX_PASO) || (ahora - gInicio > TIEMPO_MAX_MS) {
        gAcum := 0.0, gInicio := ahora   ; empieza un intento nuevo desde aquí
        gMinX := gMaxX := x, gMinY := gMaxY := y
        return
    }

    gAcum += d
    gMinX := Min(gMinX, x), gMaxX := Max(gMaxX, x)
    gMinY := Min(gMinY, y), gMaxY := Max(gMaxY, y)

    if gDiagnostico
        ToolTip Format("Giro: {:+.0f}°  ({:.2f} vueltas)  {}x{} px"
            , gAcum, gAcum/360, gMaxX-gMinX, gMaxY-gMinY)

    if (Abs(gAcum) >= VUELTAS * 360)
        && (gMaxX - gMinX >= DIAMETRO_MIN_PX) && (gMaxY - gMinY >= DIAMETRO_MIN_PX)
        && (ahora - gUltAccion >= ENFRIAMIENTO_MS) {
        if (gAcum < 0)
            AbrirLupa()
        else
            CerrarLupa()
        gUltAccion := ahora
        Reiniciar(x, y, ahora)
    }
}

Reiniciar(x, y, ahora) {
    global
    gUltX := x, gUltY := y, gUltMov := ahora
    gUltAng := "", gAcum := 0.0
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
    A_IconTip := "Lupa por gesto v0.1"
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
