// BaphOS: палитра, шрифты и размеры — одно место для всей оболочки.
// Значения берутся из themes/<тема>/theme.json (тема — Store.data.theme, выбирается в Настройках → Вид).
// Значения по умолчанию ниже — это тема BaphOS: если файла темы нет или он битый, всё выглядит как раньше.
// Имена цветов исторические (scarlet = главный акцент, crimson = второй и т.д.) — у каждой темы свои значения.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string id: Store.data.theme || "baphos"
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

    readonly property string title: cfg.title || "BaphOS"
    readonly property var wallpapers: cfg.wallpapers || [["crimson-moon", "Багровая луна"], ["ritual", "Ритуал"], ["forest", "Лес"], ["cathedral", "Собор"], ["sigil", "Сигил"]]
    readonly property var wallpaperIds: wallpapers.map(w => w[0])
    // у новой темы нет текущих обоев — поставить её первые
    onWallpaperIdsChanged: if (wallpaperIds.length && !wallpaperIds.includes(Store.data.wallpaper)) Store.data.wallpaper = wallpaperIds[0]
    // стиль Пуска: свой выбор в Настройках или «по теме»
    readonly property string startStyle: (Store.data.startStyle && Store.data.startStyle !== "theme") ? Store.data.startStyle : (cfg.startStyle || "persona")

    readonly property color bg: c("bg", "#000000")
    readonly property color bgAlt: c("bgAlt", "#0a0a0a")
    readonly property color coal: c("coal", "#161212")
    readonly property color scarlet: c("scarlet", "#ff1a1a")
    readonly property color crimson: c("crimson", "#a00000")
    readonly property color blood: c("blood", "#6b0000")
    readonly property color dried: c("dried", "#3a0000")
    readonly property color text: c("text", "#d8d8d8")
    readonly property color dim: c("dim", "#787070")
    readonly property color alarm: c("alarm", "#ff1a1a")   // тревога (мигалка)
    readonly property color info: c("info", "#a00000")     // инфо (синяя мигалка)
    readonly property color lcdBg: c("lcdBg", "#1a0505")        // экранчик телефона/пейджера
    readonly property color lcdInk: c("lcdInk", "#ff1a1a")
    readonly property color lcdDim: c("lcdDim", "#6b0000")
    readonly property color barBg: c("barBg", "#0c0606")        // фон панели задач
    readonly property color wsBusy: c("wsBusy", "#a8a0a0")      // стол с окнами
    readonly property color wsIdle: c("wsIdle", "#3a3434")      // пустой стол
    readonly property color wsEdge: c("wsEdge", "#262020")      // кромка кнопки стола
    // наборы цветов эффектов: искры/угли и полосы глитча
    readonly property var embers: cfg.embers || ["#ffd8a0", "#ff5040", "#ff1a1a", "#a00000", "#6b0000", "#3a0000"]
    readonly property var glitch: cfg.glitch || ["#ff1a1a", "#000000", "#6b0000"]

    // объём в стиле Win98: грань кнопки и четыре линии фаски
    readonly property color face: c("face", "#140909")
    readonly property color faceHover: c("faceHover", "#1e0c0c")
    readonly property color bevelHi: c("bevelHi", "#a31414")      // внешний свет (верх, лево)
    readonly property color bevelHiIn: c("bevelHiIn", "#4a0505")  // внутренний свет
    readonly property color bevelLo: c("bevelLo", "#000000")      // внешняя тень (низ, право)
    readonly property color bevelLoIn: c("bevelLoIn", "#260707")  // внутренняя тень

    // шрифты (fonts/ в репозитории, OFL): чёткие только на своих размерах
    readonly property string font: f("font", "Monocraft")             // весь райс, кириллица: 16 / 24 / 32 px
    readonly property int fontPx: f("fontPx", 16)
    readonly property string fontNum: f("fontNum", "Monocraft")       // часы и цифры
    readonly property string fontGothic: f("fontGothic", "Jacquard 24") // логотип, только латиница: 24 / 48 px
    readonly property string fontMono: f("fontMono", "Monocraft")     // моно
    readonly property int fontGothicWeight: f("fontGothicWeight", 400)  // жирность логотипа и заголовков
    readonly property string fontTag: f("fontTag", fontGothic)          // пометки «от руки» (граффити)

    // сюжет BaphOS (вирус культа) — только у тем, где он есть
    readonly property bool storyEnabled: cfg.story !== false
    // подписи, которые зависят от темы: s("ключ", "текст BaphOS")
    function s(key, def) { return (root.cfg.strings && root.cfg.strings[key]) || def }
    // вид элементов оболочки: style("notify", "rpg") — у темы может быть свой (pager, mission, street…)
    function style(key, def) { return (root.cfg.styles && root.cfg.styles[key]) || def }
    readonly property var streets: cfg.streets || []     // названия улиц для таблички стола (style sign = street)

    readonly property int barHeight: 44
    readonly property int border: 2

    // графика темы (для BaphOS — assets/, симлинк на ../../assets) и общая графика репозитория
    function asset(path) { return Quickshell.shellDir + "/" + (root.cfg.assets || "assets") + "/" + path }
    function common(path) { return Quickshell.shellDir + "/assets/" + path }
    function icon(name, color, size) { return asset("ui/" + name + "-" + (color || "scarlet") + "-" + (size || 24) + ".png") }
}
