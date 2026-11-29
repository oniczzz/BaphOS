// Палитра, шрифты и размеры — одно место для всей оболочки.
// Значения берутся из themes/<тема>/theme.json (тема — Store.data.theme, выбирается в Настройках → Вид).
// Значения по умолчанию ниже — это тема Westside: если файла темы нет или он битый, всё выглядит как она.
// Имена цветов исторические (scarlet = главный акцент, crimson = второй и т.д.) — у каждой темы свои значения.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string id: Store.data.theme || "westside"
    readonly property string themesDir: Quickshell.shellDir + "/themes"
    property var cfg: ({})

    FileView {
        path: root.themesDir + "/" + root.id + "/theme.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { root.cfg = JSON.parse(text()); } catch (e) { console.warn("theme.json:", e); root.cfg = ({}); } }
        onLoadFailed: root.cfg = ({})
    }

    function c(key, def) { return (root.cfg.colors && root.cfg.colors[key]) || def }
    function f(key, def) { return (root.cfg.fonts && root.cfg.fonts[key]) || def }

    readonly property string title: cfg.title || "Westside"
    readonly property var wallpapers: cfg.wallpapers || [["sunset", "Закат на районе"], ["night", "Ночь на районе"]]
    readonly property var wallpaperIds: wallpapers.map(w => w[0])
    // у новой темы нет текущих обоев — поставить её первые
    onWallpaperIdsChanged: if (wallpaperIds.length && !wallpaperIds.includes(Store.data.wallpaper)) Store.data.wallpaper = wallpaperIds[0]
    // стиль Пуска: свой выбор в Настройках или «по теме»
    readonly property string startStyle: (Store.data.startStyle && Store.data.startStyle !== "theme") ? Store.data.startStyle : (cfg.startStyle || "phone")

    readonly property color bg: c("bg", "#1A120D")
    readonly property color bgAlt: c("bgAlt", "#22170F")
    readonly property color coal: c("coal", "#2B1E16")
    readonly property color scarlet: c("scarlet", "#E8892B")
    readonly property color crimson: c("crimson", "#6B8E3A")
    readonly property color blood: c("blood", "#7A4A22")
    readonly property color dried: c("dried", "#3A2A1C")
    readonly property color text: c("text", "#F2E2C4")
    readonly property color dim: c("dim", "#9A8670")
    readonly property color alarm: c("alarm", "#C43A2F")   // тревога (мигалка)
    readonly property color info: c("info", "#3A6EA5")     // инфо (синяя мигалка)
    readonly property color lcdBg: c("lcdBg", "#9AAE6A")        // экранчик телефона/пейджера
    readonly property color lcdInk: c("lcdInk", "#1E2A12")
    readonly property color lcdDim: c("lcdDim", "#5E7040")
    readonly property color barBg: c("barBg", "#22170F")        // фон панели задач
    readonly property color wsBusy: c("wsBusy", "#D8C8A8")      // стол с окнами
    readonly property color wsIdle: c("wsIdle", "#5A4636")      // пустой стол
    readonly property color wsEdge: c("wsEdge", "#3A2A1C")      // кромка кнопки стола
    // наборы цветов эффектов: искры/угли и полосы глитча
    readonly property var embers: cfg.embers || ["#F2E2C4", "#F2B45A", "#E8892B", "#B06A28", "#7A4A22", "#3A2A1C"]
    readonly property var glitch: cfg.glitch || ["#E8892B", "#1A120D", "#6B8E3A"]

    // объём в стиле Win98: грань кнопки и четыре линии фаски
    readonly property color face: c("face", "#2B1E16")
    readonly property color faceHover: c("faceHover", "#3A2A1C")
    readonly property color bevelHi: c("bevelHi", "#B06A28")      // внешний свет (верх, лево)
    readonly property color bevelHiIn: c("bevelHiIn", "#5A3E26")  // внутренний свет
    readonly property color bevelLo: c("bevelLo", "#0D0906")      // внешняя тень (низ, право)
    readonly property color bevelLoIn: c("bevelLoIn", "#20160F")  // внутренняя тень

    // шрифты (fonts/ в репозитории, OFL): чёткие только на своих размерах
    readonly property string font: f("font", "PT Mono")               // весь интерфейс (с кириллицей)
    readonly property int fontPx: f("fontPx", 16)
    readonly property string fontNum: f("fontNum", "PT Mono")         // часы и цифры
    readonly property string fontGothic: f("fontGothic", "Oswald")    // логотип и заголовки
    readonly property string fontMono: f("fontMono", "PT Mono")       // моно
    readonly property int fontGothicWeight: f("fontGothicWeight", 700)  // жирность логотипа и заголовков
    readonly property string fontTag: f("fontTag", fontGothic)          // пометки «от руки» (граффити)

    // подписи, которые зависят от темы: s("ключ", "текст по умолчанию")
    function s(key, def) { return (root.cfg.strings && root.cfg.strings[key]) || def }
    // вид элементов оболочки: style("notify", "rpg") — у темы может быть свой (pager, mission, street…)
    function style(key, def) { return (root.cfg.styles && root.cfg.styles[key]) || def }
    readonly property var streets: cfg.streets || []     // названия улиц для таблички стола (style sign = street)

    readonly property int barHeight: 44
    readonly property int border: 2

    // графика темы (themes/<тема>/assets) и общая графика репозитория (assets/)
    function asset(path) { return Quickshell.shellDir + "/" + (root.cfg.assets || "themes/westside/assets") + "/" + path }
    function common(path) { return Quickshell.shellDir + "/assets/" + path }
    function icon(name, color, size) { return asset("ui/" + name + "-" + (color || "scarlet") + "-" + (size || 24) + ".png") }
}
