if SERVER then
    CreateConVar("zb_dev", 0, FCVAR_ARCHIVE)
end

if (CLIENT) then
    --sw и sh как глобальные переменные
    sw, sh = ScrW(), ScrH()

    hook.Add( "OnScreenSizeChanged", "sw_sh_globals", function()
        sw, sh = ScrW(), ScrH()
    end)

    --светящийся текст

    surface._zbOldCreateFont = surface._zbOldCreateFont or surface.CreateFont
    surface._zbFontCache = surface._zbFontCache or {}

    local oldCreateFont = surface._zbOldCreateFont
    local cache = surface._zbFontCache
    local header = "glow_text_"

    surface.madefonts = surface.madefonts or {}
    local made = surface.madefonts

    function surface.CreateFont(name, info)
        made[name] = nil

        if istable(info) then
            cache[name] = table.Copy(info)
        end

        oldCreateFont(name, info)
    end

    zb = zb or {}

    function zb.GetFontTable(name)
        return cache[name]
    end

    ZB_GetFontTable = zb.GetFontTable

    function draw.GlowingText(text, font, x, y, col, colglow, colglow2, align, align2)
        align = align or TEXT_ALIGN_LEFT
        align2 = align2 or align or TEXT_ALIGN_CENTER

        local bfont1 = header .. font
        local bfont2 = header .. font .. "2"

        if not made[font] then
            local baseData = zb.GetFontTable(font)

            if not baseData then
                draw.SimpleText(text, font, x, y, col, align, align2)

                return
            end

            local fontData1 = table.Copy(baseData)
            fontData1.blursize = 4
            surface.CreateFont(bfont1, fontData1)

            local fontData2 = table.Copy(baseData)
            fontData2.blursize = 20
            surface.CreateFont(bfont2, fontData2)

            made[font] = true
        end

        draw.SimpleText(text, bfont1, x, y, colglow or ColorAlpha(col, 150), align, align2)
        draw.SimpleText(text, bfont2, x, y, colglow2 or colglow and ColorAlpha(colglow, 50) or ColorAlpha(col, 50), align, align2)
        draw.SimpleText(text, font, x, y, col, align, align2)
    end
end