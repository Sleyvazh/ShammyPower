local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

local function open()
  ShammyPowerDB = ShammyPowerDB or { welcomed = true }
  local ns = stub.load()
  stub.slash("/shammy options")
  return ns, ns.UI.Options.settings
end

local function click(b) b:GetScript("OnClick")(b) end
local function shown(list)
  local n = 0
  for _, b in ipairs(list) do if b:IsShown() then n = n + 1 end end
  return n
end

test("two_pages_general_first", function()
  local ns, st = open()
  eq(st.page, "general")
  eq(st.pageTabs.general.selected, true)
  eq(st.controls.theme.buttons[1]:IsShown(), true)
  eq(shown(st.controls.bgAlpha.buttons), 0, "apparence cachee")
  click(st.pageTabs.look)
  eq(st.page, "look")
  eq(st.controls.theme.buttons[1]:IsShown(), false)
  eq(shown(st.controls.bgAlpha.buttons), 5)
  eq(st.controls.theme.fs:IsShown(), false, "libelles caches avec leur page")
end)

test("page_tabs_fill_width", function()
  local ns, st = open()
  local a, b = st.pageTabs.general, st.pageTabs.look
  eq(a:GetWidth(), b:GetWidth())
  eq(a.kind, "tab")
end)

test("look_rows_follow_theme", function()
  local ns, st = open()
  click(st.pageTabs.look)
  eq(shown(st.controls.border.buttons), 2, "Forever : avec ou sans")
  eq(st.controls.border.buttons[1].label:GetText(), "Sans")
  eq(shown(st.controls.borderColor.buttons), 0, "Forever : pas de couleur de bordure")
  eq(st.controls.borderColor.fs:IsShown(), false)
  ns.Themes.Set("theme", "vanilla")
  eq(shown(st.controls.border.buttons), 4)
  eq(st.controls.border.buttons[2].label:GetText(), "Fine")
  eq(shown(st.controls.borderColor.buttons), 3)
  eq(st.page, "look", "on reste sur la page")
end)

test("look_buttons_change_settings", function()
  local ns, st = open()
  click(st.pageTabs.look)
  click(st.controls.bgAlpha.buttons[4])
  eq(ns.Themes.Look("bgAlpha"), 0.5)
  eq(st.controls.bgAlpha.buttons[4].selected, true)
  click(st.controls.iconSize.buttons[3])
  eq(ns.Themes.Look("iconSize"), 46)
  click(st.controls.scale.buttons[4])
  eq(ns.Themes.Look("scale"), 1.15)
  click(st.controls.iconGap.buttons[1])
  eq(ns.Themes.Look("iconGap"), "tight")
  click(st.controls.margins.buttons[3])
  eq(ns.Themes.Look("margins"), "wide")
  click(st.controls.fontSize.buttons[3])
  eq(ns.Themes.Look("fontSize"), "large")
end)

test("rows_same_width_on_look_page", function()
  local ns, st = open()
  click(st.pageTabs.look)
  local function total(key)
    local c, w, n = st.controls[key], 0, 0
    for _, b in ipairs(c.buttons) do
      if b:IsShown() then w, n = w + b:GetWidth(), n + 1 end
    end
    return math.floor(w + (n - 1) * 3 + 0.5)
  end
  eq(total("bgAlpha"), total("margins"))
  eq(total("border"), total("scale"))
  eq(math.floor(st.font:GetWidth() + 0.5), total("scale"), "liste des polices alignee")
end)

test("default_highlights_nearest", function()
  local ns, st = open()
  click(st.pageTabs.look)
  eq(st.controls.bgAlpha.buttons[1].selected, true, "96 % -> 100 %")
end)

test("reset_button", function()
  local ns, st = open()
  click(st.pageTabs.look)
  click(st.controls.margins.buttons[1])
  click(st.reset)
  eq(ns.Themes.Look("margins"), "normal")
  ok(st.memo:GetText():find("Forever"), "memorise pour le theme Forever")
end)

test("ellesmere_auto_choice", function()
  EllesmereUI = {}
  ShammyPowerDB = { welcomed = true, theme = "ellesmere" }
  local ns, st = open()
  click(st.pageTabs.look)
  eq(st.controls.bgAlpha.buttons[1].value, "auto")
  eq(st.controls.bgAlpha.buttons[1].label:GetText(), "EllesmereUI")
  eq(st.controls.bgAlpha.buttons[1].selected, true)
  eq(shown(st.controls.bgAlpha.buttons), 6)
end)

test("font_dropdown", function()
  stub.lsm.font["Arial Narrow"] = "Fonts\\ARIALN.TTF"
  stub.lsm.font["Morpheus"] = "Fonts\\MORPHEUS.TTF"
  local ns, st = open()
  click(st.pageTabs.look)
  eq(st.font.label:GetText(), "Police du jeu")
  click(st.font)
  local list = ShammyPowerFontList
  eq(list:IsShown(), true)
  eq(list.entries[2].label:GetText(), "Arial Narrow")
  eq(list.entries[2].label.fontPath, "Fonts\\ARIALN.TTF", "chaque police s'affiche dans sa police")
  click(list.entries[2])
  eq(ns.Themes.Look("font"), "Arial Narrow")
  eq(list:IsShown(), false)
  eq(st.font.label:GetText(), "Arial Narrow")
end)

test("font_dropdown_flare_label", function()
  FlareUI2_DB = { profileKeys = {}, profiles = {} }
  local ns, st = open()
  click(st.pageTabs.look)
  eq(st.font.label:GetText(), "Police de FlareUI")
end)

test("font_list_scrolls", function()
  for i = 1, 30 do stub.lsm.font["Font " .. string.format("%02d", i)] = "Fonts\\F" .. i .. ".TTF" end
  local ns, st = open()
  click(st.pageTabs.look)
  click(st.font)
  local list = ShammyPowerFontList
  eq(list.entries[2].label:GetText(), "Font 01")
  list:GetScript("OnMouseWheel")(list, -1)
  eq(list.entries[2].label:GetText(), "Font 04", "la molette fait defiler")
  list:GetScript("OnMouseWheel")(list, 10)
  eq(list.entries[1].label:GetText(), "Police du jeu", "retour en haut")
end)

test("custom_border_color_opens_picker", function()
  ShammyPowerDB = { welcomed = true, theme = "vanilla" }
  local opened
  ColorPickerFrame = { SetupColorPickerAndShow = function(_, info) opened = info end, GetColorRGB = function() return 1, 0, 0 end }
  local ns, st = open()
  click(st.pageTabs.look)
  click(st.controls.borderColor.buttons[3])
  ok(opened, "selecteur de couleur ouvert")
  opened.swatchFunc()
  eq(ns.Themes.Look("borderHex"), "ff0000")
  eq(ns.Themes.Look("borderColor"), "custom")
end)

test("window_height_follows_page", function()
  local ns, st = open()
  local h1 = ShammyPowerOptions:GetHeight()
  click(st.pageTabs.look)
  local h2 = ShammyPowerOptions:GetHeight()
  ok(h2 ~= h1, "la fenetre suit la page affichee")
  ok(st.reset:IsShown())
  click(st.pageTabs.general)
  eq(st.reset:IsShown(), false)
end)

return T
