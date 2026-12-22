--!nonstrict
-- 狐狸的电台（Fox Radio）· 点歌台 + 顶部歌词字幕（VISE Luau mod）
--
-- 用法：
--   * 在载具里打开电台轮盘，选中 "狐狸的电台" -> 自动播放，并显示歌词。
--   * 按 F2（或手柄 LB + 十字键左）打开点歌台，选择歌曲 / 停止播放。
--   * 内置歌单/歌词在 scripts/lib/radio_data.luau 里改；自己的音乐放进 VODKA 根目录的 FoxRadioMusic 文件夹。
--
-- 电台后台持续轮播：切台、关电台、下车只会静音；再次选中电台上车后接着放，
-- 不会从头开始。只有第一次启动电台或 F2 点歌才会从某首歌的开头开始。
--
-- 依赖：VISE 0.9.7+（支持 packages）/ 共享 scripts/lib/ui_kit*.luau

local UI = require("ui_kit")
local Data = require("@/radio_data")

local TRACKS = Data.tracks
local STATION_LABEL = Data.station_label

-- 用户自己的音乐（FoxRadioMusic 文件夹由 Add-Music.cmd 扫描后生成）
local user_ok, user_tracks = pcall(require, "@/user_music")
if user_ok and type(user_tracks) == "table" then
    for _, user_track in ipairs(user_tracks) do
        TRACKS[#TRACKS + 1] = user_track
    end
end

-- VISE 的文本钩子哈希区：自定义电台在轮盘里使用这段范围内的 station key。
local TEXT_HASH_FIRST = 0x4C415251
local TEXT_HASH_LAST = TEXT_HASH_FIRST + 255
local POLL_INTERVAL = 0.25
local HUD_MARGIN_TOP = 46
local LYRIC_IMAGE_W = 2000
local LYRIC_HALF_H = 150
local LYRIC_SHOW_W = 1200
local AUDIO_VOLUME = 0.4
local AUDIO_SILENT_OFFSET = 100.0 -- 远离监听点，空间音频增益为 0

local function parse_lrc(text)
    local out = {}
    for line in string.gmatch(text, "[^\r\n]+") do
        local mm, ss, rest = string.match(line, "^%[(%d+):(%d+%.?%d*)%](.*)$")
        if mm ~= nil then
            local t = tonumber(mm) * 60 + tonumber(ss)
            local main, rest2 = string.match(rest, "^(.-)||(.*)$")
            if main == nil then
                main = rest
                rest2 = ""
            end
            local trans, img = string.match(rest2, "^(.-)||(.*)$")
            if trans == nil then
                trans = rest2
                img = ""
            end
            out[#out + 1] = { t = t, main = main, trans = trans, img = img }
        end
    end
    return out
end

for _, track in ipairs(TRACKS) do
    track._lyrics = parse_lrc(track.lrc)
    local lyrics = track._lyrics
    for i, line in ipairs(lyrics) do
        local next_t = if lyrics[i + 1] ~= nil then lyrics[i + 1].t else nil
        local gap = if next_t ~= nil then next_t - line.t else -1.0
        if gap <= 0.05 or gap > 8.0 then
            gap = 1.4 + #line.main * 0.07
            if gap < 1.2 then
                gap = 1.2
            elseif gap > 6.0 then
                gap = 6.0
            end
        end
        line.dur = gap
    end
    track._starts = {}
    local t = 0.0
    for i, chunk in ipairs(track.chunks) do
        track._starts[i] = t
        t = t + chunk.len
    end
    track.duration = t
end

local state = {
    playing = false, -- 是否 audible（听到）+ 显示歌词
    source = nil, -- "station" | "menu"
    stream_active = false, -- 电台后台轮播是否已经启动（静音时也继续走）
    track_index = 1,
    selected = 1,
    time = 0.0,
    chunk_index = 1,
    audio_track = nil,
    audio_chunk = nil,
    last_clock = nil,
    sound_id = nil,
    muted_vehicle = nil,
    station_seen = false,
    station_added = false,
    station_tries = 0,
    next_station_try = 0.0,
    poll_timer = 0.0,
    cur_img = "",
    line_progress = 1.0,
    hide_ui = false,
    retuning = false,
    radio_was_on = false,
    ears_set = false,
    spatial_ok = false,
    lyric_pic = nil,
    lyric_pic_path = "",
    lyric_load_counter = 0,
    warned = {},
}

local function log_once(key, message)
    if state.warned[key] then
        return
    end
    state.warned[key] = true
    vise.log("狐狸的电台: " .. tostring(message))
end

local function native(name, sig, ...)
    local results = table.pack(pcall(vise.native.call, name, sig, ...))
    if not results[1] then
        log_once("native:" .. name, name .. " 调用失败: " .. tostring(results[2]))
        return nil
    end
    return table.unpack(results, 2, results.n)
end

local function valid_handle(h)
    return h ~= nil and vise.native.handle_valid(h) == true
end

local function station_hash()
    local h = native("AUDIO::_GET_PLAYER_RADIO_STATION_HASH", "->u32")
    if type(h) == "number" then
        return h
    end
    return nil
end

local function vehicle_radio_is_on(veh)
    if veh == nil then
        return false
    end
    return native("AUDIO::_GET_ENTITY_RADIO_IS_ON", "h,b->b", veh, true) == true
end

local function radio_is_retuning()
    return native("AUDIO::IS_RADIO_RETUNING", "->b") == true
end

-- 电台轮盘是按住 LB / L1（VODKA 默认键盘 Tab）打开的；IS_RADIO_RETUNING
-- 只在换台的那一下为 true，不能用来判断轮盘整个打开期间。
local function radio_wheel_held()
    local input = vise.input
    if type(input) ~= "table" then
        return false
    end
    if type(input.is_down) == "function" and input.is_down("TAB") then
        return true
    end
    if type(input.pad_is_down) == "function" and input.pad_is_down("LB") then
        return true
    end
    return false
end

local function current_vehicle()
    local ped = native("PLAYER::PLAYER_PED_ID", "->h")
    if not valid_handle(ped) then
        return nil
    end
    local veh = native("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    if valid_handle(veh) then
        return veh
    end
    return nil
end

local function set_radio_volume(veh, volume)
    if valid_handle(veh) then
        native("AUDIO::_SET_ENTITY_RADIO_VOLUME", "h,f32,b->b", veh, volume, true)
    end
end

local function is_custom_hash(h)
    return type(h) == "number" and h >= TEXT_HASH_FIRST and h <= TEXT_HASH_LAST
end

local function current_source()
    local veh = current_vehicle()
    if vehicle_radio_is_on(veh) and is_custom_hash(station_hash()) and veh ~= nil then
        return "station"
    end
    return "menu"
end

local function ensure_audio_ears()
    if state.ears_set then
        return
    end
    state.ears_set = true
    if type(vise.audio) == "table" and type(vise.audio.listener) == "function" then
        local ok = pcall(vise.audio.listener, 0.0, 0.0, 0.0, 0.0)
        state.spatial_ok = ok == true
        if not ok then
            vise.log("狐狸的电台: audio.listener 不可用，后台续播会退化为停止")
        end
    end
end

-- 真实时间（不受游戏暂停/地图 UI 影响）；没有这个 API 时退回 tick 的 dt。
local function wall_clock()
    local t = vise.time
    if type(t) == "table" and type(t.clock) == "function" then
        local ok, value = pcall(t.clock)
        if ok and type(value) == "number" then
            return value
        end
    end
    return nil
end

local function stop_sound()
    if state.sound_id ~= nil then
        pcall(vise.audio.stop, state.sound_id)
        state.sound_id = nil
    end
    state.audio_track = nil
    state.audio_chunk = nil
end

local function place_sound()
    if state.sound_id ~= nil and state.spatial_ok then
        local x = if state.playing then 0.0 else AUDIO_SILENT_OFFSET
        pcall(vise.audio.move, state.sound_id, x, 0.0, 0.0)
    end
end

local function release_lyric_picture()
    if state.lyric_pic ~= nil then
        pcall(vise.gameui.picture_release, state.lyric_pic.key)
        state.lyric_pic = nil
        state.lyric_pic_path = ""
    end
end

local function get_lyric_picture(path)
    if state.lyric_pic ~= nil and state.lyric_pic_path == path then
        return state.lyric_pic
    end
    release_lyric_picture()
    local g = vise.gameui
    if type(g) ~= "table" or type(g.picture_load) ~= "function" then
        return nil
    end
    state.lyric_load_counter = state.lyric_load_counter + 1
    local name = "foxlyric_" .. tostring(state.lyric_load_counter)
    local ok, key, why = pcall(g.picture_load, path, name)
    if not ok or type(key) ~= "string" then
        log_once("lyricpic:" .. path, "歌词图片加载失败: " .. path .. " (" .. tostring(why or key) .. ")")
        return nil
    end
    state.lyric_pic = { key = key, name = name, path = path }
    state.lyric_pic_path = path
    return state.lyric_pic
end

local function restore_vehicle_radio()
    if state.muted_vehicle ~= nil then
        set_radio_volume(state.muted_vehicle, 1.0)
        state.muted_vehicle = nil
    end
end

local function keep_muted()
    if state.playing then
        local veh = current_vehicle()
        if veh ~= state.muted_vehicle then
            restore_vehicle_radio()
            state.muted_vehicle = veh
            if veh ~= nil then
                set_radio_volume(veh, 0.0)
            end
        elseif veh ~= nil then
            set_radio_volume(veh, 0.0)
        end
    else
        restore_vehicle_radio()
    end
end

-- 静音（但后台继续播放/走时间）。没有空间音频时只能真的停掉。
local function silence_playback()
    state.playing = false
    state.source = nil
    state.cur_img = ""
    state.line_progress = 1.0
    if state.spatial_ok then
        if state.sound_id ~= nil then
            pcall(vise.audio.move, state.sound_id, AUDIO_SILENT_OFFSET, 0.0, 0.0)
        end
    else
        stop_sound()
        state.stream_active = false
    end
    restore_vehicle_radio()
end

local function play_chunk(track, index)
    stop_sound()
    local chunk = track.chunks[index]
    local ok, id = pcall(vise.audio.play_at, chunk.file, 0.0, 0.0, 0.0, {
        near = 5.0,
        far = 10.0,
        volume = AUDIO_VOLUME,
    })
    if not ok or id == nil then
        log_once("play:" .. chunk.file, "播放失败（文件缺失或解码失败）: " .. chunk.file)
        return false
    end
    state.sound_id = id
    state.chunk_index = index
    state.audio_track = state.track_index
    state.audio_chunk = index
    place_sound()
    return true
end

-- 从某首歌开头开始走；不改变 playing / source（由调用者决定）。
local function begin_track(index)
    if index < 1 or index > #TRACKS then
        index = 1
    end
    local track = TRACKS[index]
    state.track_index = index
    state.selected = index
    state.time = 0.0
    state.chunk_index = 1
    state.cur_img = ""
    state.line_progress = 1.0
    state.stream_active = true
    play_chunk(track, 1)
end

-- 不从头开始：恢复后台轮播里当前的歌曲/进度。
local function resume_playback(source)
    if not state.stream_active then
        begin_track(state.selected)
    end
    state.playing = true
    state.source = source or "menu"
    if state.sound_id ~= nil and state.spatial_ok then
        pcall(vise.audio.move, state.sound_id, 0.0, 0.0, 0.0)
    end
end

local function update_lyrics(track)
    if not state.playing then
        state.cur_img = ""
        state.line_progress = 1.0
        return
    end
    local cur = nil
    for _, line in ipairs(track._lyrics) do
        if line.t <= state.time then
            cur = line
        else
            break
        end
    end
    if cur ~= nil and (cur.img or "") ~= "" then
        state.cur_img = cur.img
        local p = (state.time - cur.t) / cur.dur
        if p < 0 then
            p = 0
        elseif p > 1 then
            p = 1
        end
        state.line_progress = p
    else
        state.cur_img = ""
        state.line_progress = 1.0
    end
end

-- 不管是否 audible，只要后台轮播还在走，时间和歌曲都会继续前进。
-- dt 现在是 wall clock 经过的真实秒数，可以一次跨过多个 chunk/歌曲。
local function update_stream(dt)
    if not state.stream_active then
        return
    end
    local remaining = dt
    local guard = 0
    while remaining > 0.0 and state.stream_active and guard < 200 do
        guard += 1
        local track = TRACKS[state.track_index]
        local left = track.duration - state.time
        if remaining < left then
            state.time = state.time + remaining
            remaining = 0.0
        else
            remaining = remaining - math.max(left, 0.0)
            local next_index = state.track_index + 1
            if next_index > #TRACKS then
                next_index = 1
            end
            state.track_index = next_index
            state.selected = next_index
            state.time = 0.0
            state.cur_img = ""
            state.line_progress = 1.0
        end
    end
    local track = TRACKS[state.track_index]
    local want_chunk = 1
    for i = 1, #track.chunks do
        if state.time >= track._starts[i] then
            want_chunk = i
        end
    end
    if state.audio_track ~= state.track_index or state.audio_chunk ~= want_chunk or state.sound_id == nil then
        local chunk_start = track._starts[want_chunk] or 0.0
        -- tick 停了很久/切换整首歌时，不从头播整段导致音画错位：从当前 chunk 开头对齐
        if state.time > chunk_start + 0.25 then
            state.time = chunk_start
        end
        play_chunk(track, want_chunk)
    end
    update_lyrics(track)
end

local function try_add_station(dt)
    if state.station_added then
        return
    end
    if type(vise.gameui) ~= "table" or not vise.gameui.available() then
        return
    end
    state.next_station_try = state.next_station_try - dt
    if state.next_station_try > 0 then
        return
    end
    state.next_station_try = 2.0
    state.station_tries = state.station_tries + 1
    local picture = nil
    local ok_pic, pic = pcall(vise.gameui.picture_load, "@/assets/fox_radio.png", "fox_radio_tile")
    if ok_pic and type(pic) == "string" then
        picture = pic
    end
    local ok_add, id, err = pcall(vise.gameui.radio.station_add, STATION_LABEL, picture)
    if ok_add and type(id) == "number" then
        state.station_added = true
        vise.log("狐狸的电台: 电台已加入轮盘 (id=" .. tostring(id) .. ")")
        return
    end
    if state.station_tries <= 3 or state.station_tries % 15 == 0 then
        vise.log("狐狸的电台: 添加电台失败（第 " .. tostring(state.station_tries) .. " 次）: " .. tostring(err or id))
    end
    if state.station_tries >= 30 then
        state.station_added = true
    end
end

local function poll_radio(dt)
    state.poll_timer = state.poll_timer + dt
    if state.poll_timer < POLL_INTERVAL then
        return
    end
    state.poll_timer = 0.0
    local veh = current_vehicle()
    local hash = station_hash()
    local retuning = radio_is_retuning()
    local wheel_open = retuning or (veh ~= nil and radio_wheel_held())
    local on = vehicle_radio_is_on(veh)
    local was_on = state.radio_was_on
    state.radio_was_on = on
    state.retuning = retuning
    state.hide_ui = wheel_open
    -- 车载电台被关掉（从开到关）：无论音乐是电台触发还是 F2 手动播放，都静音
    if state.playing and was_on and not on and veh ~= nil then
        silence_playback()
    end
    -- 电台轮盘打开期间不切歌/不抢播，只隐藏歌词；关掉轮盘后再按最终选中的电台处理
    if wheel_open then
        keep_muted()
        return
    end
    local custom = is_custom_hash(hash) and on and veh ~= nil
    if custom and not state.station_seen then
        state.station_seen = true
        if not state.playing then
            resume_playback("station")
        elseif state.source == "menu" then
            state.source = "station"
        end
    elseif not custom then
        state.station_seen = false
        if state.playing and state.source == "station" then
            silence_playback()
        end
    end
    keep_muted()
end

local function tick(dt)
    ensure_audio_ears()
    -- 用真实时间推进播放/歌词：打开地图、暂停菜单、F2 菜单时游戏的 dt 可能变慢/停住，
    -- 但 VISE 音频还在按真实时间播放；继续用 game dt 会导致歌词越来越慢。
    local now = wall_clock()
    local elapsed = dt
    if now ~= nil then
        if state.last_clock ~= nil then
            local delta = now - state.last_clock
            if delta >= 0.0 then
                elapsed = delta
            end
        end
        state.last_clock = now
    end
    try_add_station(dt)
    update_stream(elapsed)
    poll_radio(dt)
    UI.tick(dt)
end

local function shutdown()
    stop_sound()
    state.stream_active = false
    state.playing = false
    state.source = nil
    state.cur_img = ""
    restore_vehicle_radio()
    release_lyric_picture()
end

-- 点歌台菜单（UI kit 只能画英文；中文歌词在上方字幕里显示）
local rows = {}
for i, track in ipairs(TRACKS) do
    local label = string.format("%d. %s", i, track.title)
    if track.artist ~= nil and track.artist ~= "" then
        label = label .. " — " .. track.artist
    end
    rows[#rows + 1] = UI.action(label, function(screen)
        local source = current_source()
        state.playing = true
        state.source = source
        begin_track(i)
        if screen ~= nil and screen.close ~= nil then
            screen:close()
        end
    end)
end
rows[#rows + 1] = UI.action("Resume playback", function(screen)
    resume_playback(current_source())
    if screen ~= nil and screen.close ~= nil then
        screen:close()
    end
end)
rows[#rows + 1] = UI.action("Stop playback", function(screen)
    silence_playback()
    if screen ~= nil and screen.close ~= nil then
        screen:close()
    end
end)

local menu = UI.menu("FOX RADIO · Request", rows, { footer = "Pick a song · F2" })
-- 不调用 UI.register：UI kit 的共享 Mods 页默认用 F7 / LB+RB，会抢走 VODKA 的
-- L1+R1 武器菜单和 F7 第一人称；点歌台用下面的 F2 直接打开即可。
UI.open_with(menu, { key = "F2", pad = { "LB", "DPAD_LEFT" } })

-- 顶部歌词字幕：只显示当前行，字体较小；未唱部分浅灰白，已唱部分从左到右显出迈阿密渐变
UI.hud(function()
    if not state.playing or state.hide_ui then
        return
    end
    if state.cur_img == "" then
        release_lyric_picture()
        return
    end
    local pic = get_lyric_picture(state.cur_img)
    if pic == nil then
        return
    end
    local sw = UI.draw.width()
    local img_w = math.min(sw - 160, LYRIC_SHOW_W)
    local img_h = img_w * LYRIC_HALF_H / LYRIC_IMAGE_W
    local x = (sw - img_w) / 2
    local y = HUD_MARGIN_TOP
    UI.draw.image(pic, x, y, img_w, img_h, nil, { 0, 0, 1, 0.5 })
    local p = state.line_progress
    if p > 0.001 then
        UI.draw.image(pic, x, y, img_w * p, img_h, nil, { 0, 0.5, p, 1 })
    end
end)

vise.on_tick(tick)
vise.on_unload(function()
    shutdown()
end)

-- 歌词未唱部分为中性灰，已唱部分彩色。
