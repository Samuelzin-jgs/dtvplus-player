local mp = require "mp"
local options = require "mp.options"

local opts = {
    enabled = true,
    codecs = "vvc",
    filter_label = "lcevc-auto",
    filter_args = "lcevc",
    pipeline = "cpu",
}
options.read_options(opts, "lcevc-auto")

local pending = false

local function has_filter()
    for _, f in ipairs(mp.get_property_native("vf", {})) do
        if f.label == opts.filter_label then
            return true
        end
    end
    return false
end

local function remove_filter()
    if has_filter() then
        mp.commandv("vf", "remove", "@" .. opts.filter_label)
    end
end

local function stop_watching()
    pending = false
    mp.unobserve_property(on_out_params)
end

function on_out_params(_, out)
    if not pending or not out or not out.w or not out.h then
        return
    end
    local track = mp.get_property_native("current-tracks/video")
    if not track then
        return
    end
    local bw, bh = track["demux-w"], track["demux-h"]
    if not bw or not bh then
        return
    end
    stop_watching()
    if out.w > bw or out.h > bh then
        mp.msg.info(string.format("LCEVC ativo: %dx%d -> %dx%d", bw, bh, out.w, out.h))
        mp.osd_message(string.format("LCEVC: %dx%d -> %dx%d", bw, bh, out.w, out.h), 3)
    else
        mp.msg.info("Sem LCEVC neste video, filtro removido")
        remove_filter()
    end
end

local function codec_allowed(codec)
    for c in string.gmatch(opts.codecs, "[^,]+") do
        if c == codec then
            return true
        end
    end
    return false
end

mp.register_event("end-file", stop_watching)

mp.register_event("file-loaded", function()
    stop_watching()
    if not opts.enabled then
        return
    end
    local track = mp.get_property_native("current-tracks/video")
    if not track or track.image or track.albumart or not codec_allowed(track.codec) then
        return
    end
    if has_filter() then
        return
    end
    local filter = opts.filter_args
    if opts.pipeline and opts.pipeline ~= "" then
        filter = filter .. ":pipeline=" .. opts.pipeline
    end
    local _, err = mp.command_native({
        name = "vf", operation = "add",
        value = "@" .. opts.filter_label .. ":" .. filter,
    })
    if err then
        mp.msg.warn("Nao foi possivel adicionar o filtro lcevc: " .. err)
        return
    end
    pending = true
    mp.observe_property("video-out-params", "native", on_out_params)
end)
