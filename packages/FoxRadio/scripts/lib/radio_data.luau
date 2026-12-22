-- 狐狸的电台（Fox Radio）内置歌单（公开干净版）
-- 公开版不包含任何商业歌曲或第三方歌词，只保留自制的 Fox Radio Jingle 台呼。
-- 用户自己的音乐由 FoxRadioMusic/Add-Music.cmd 生成 scripts/lib/user_music.luau。
-- 歌词行格式：[时间]原词||翻译||@/assets/lyrics/xxx.png
return {
    station_label = "狐狸的电台",
    tracks = {
        {
            title = "Fox Radio Jingle",
            artist = "FOX Radio",
            chunks = {
                { file = "@/assets/audio/vodka_fm_jingle.opus", len = 24.0065 },
            },
            lrc = [==[
[00:00.50]狐狸的电台||Fox Radio||@/assets/lyrics/jingle_01.png
[00:03.00]欢迎收听狐狸的电台，你的专属点歌台。||Welcome to Fox Radio — your personal request station.||@/assets/lyrics/jingle_02.png
[00:10.00]想听什么，就点什么。||Request anything you like.||@/assets/lyrics/jingle_03.png
[00:15.00]夜色正好，把喜欢的歌，调到最大声。||The night is young — turn your favorite songs up loud.||@/assets/lyrics/jingle_04.png
]==],
        },
    },
}
