# 狐狸的电台（Fox Radio）— VODKA 电台 MOD

**下载 / Download / ダウンロード / Скачать:** [Releases](https://github.com/foxking316/FoxRadio/releases/latest)

> 公开干净版：只自带一段自制台呼；**不包含任何商业歌曲或第三方歌词**。自己的音乐请放进 `FoxRadioMusic`。
>
> Public clean build: only a short self-made station jingle is bundled; **no commercial songs or third-party lyrics** are included. Add your own music through `FoxRadioMusic`.

[中文](#中文) | [English](#english) | [日本語](#日本語) | [Русский](#русский)

---

## 中文

### 这是什么

VODKA 的车载电台 MOD。它在电台轮盘里加入 **狐狸的电台**，先把自带的自制台呼播放一遍，然后把 `FoxRadioMusic` 里你放的音乐按文件名顺序循环播放。

### 安装

1. 确认 VODKA 目录里已经装好 **VISE 0.9.7**（本压缩包不含 VISE）。
2. 关闭游戏。
3. 解压 Release 里的 ZIP，把 `packages` 和 `FoxRadioMusic` 两个文件夹放到 **VODKA 根目录**（和 `vodka.exe`、`vise.ini` 同一层）。
4. 启动游戏。VISE 会自动加载 `packages\FoxRadio`，**不需要**往 `scripts` 里复制脚本。

> 旧的平铺版要卸载：删除 `scripts\custom_radio.luau`、`scripts\lib\vodka_radio_data.luau`、`scripts\custom_radio\`。

### 使用

- **F2**（手柄：LB + 十字键左）：打开点歌台。
  - 选歌 = 从这首歌开头播放。
  - `Resume playback` = 接着后台当前歌曲继续。
  - `Stop playback` = 静音。
- 在车里按住 **LB / L1**（VODKA 默认键盘是 **Tab**）打开电台轮盘，选择 **狐狸的电台**。
- 打开电台轮盘时歌词隐藏。
- 换台、关掉电台、下车：只是静音；同一次游戏内回来会接着放。
- VISE 修改菜单：**Insert** 或 **F4**。

### 放自己的歌

1. 把 mp3 / flac / m4a / aac / wav / ogg / opus 放进根目录的 `FoxRadioMusic` 文件夹。
2. 关闭游戏，双击 `FoxRadioMusic\Add-Music.cmd`（需要 PATH 里有 ffmpeg 和 ffprobe）。
3. 重新启动游戏。你的歌会排在内置台呼后面一起循环。

注意：
- 你自己加的歌**没有歌词**，只有声音。
- 文件名是中文/日文时，F2 菜单里可能显示成 `?`，但能正常播放。
- 重启游戏后歌单从第一首重新开始；续播只在同一次游戏内有效。

### 许可证 / 内容说明

代码可以用于个人使用和修改；本仓库不包含任何商业音乐或第三方歌词，详细见 [NOTICE.md](NOTICE.md)。

---

## English

### What it is

A radio mod for VODKA. It adds **狐狸的电台 (Fox Radio)** to the in-car radio wheel, first plays the bundled self-made jingle, then loops the music you put in `FoxRadioMusic` in filename order.

### Install

1. Make sure **VISE 0.9.7** is installed in your VODKA folder (VISE is not included in this ZIP).
2. Close the game.
3. Extract the ZIP from the Release and copy the `packages` and `FoxRadioMusic` folders into the **VODKA root** (the folder containing `vodka.exe` and `vise.ini`).
4. Start the game. VISE auto-loads `packages\FoxRadio`; you do **not** copy anything into `scripts`.

> Uninstalling an older flat version: delete `scripts\custom_radio.luau`, `scripts\lib\vodka_radio_data.luau` and the `scripts\custom_radio\` folder.

### Use

- **F2** (or pad LB + D-pad Left): song menu.
  - Pick a song: plays it from the start.
  - `Resume playback`: continues the current background song.
  - `Stop playback`: mutes.
- In a vehicle, hold **LB / L1** (default keyboard: **Tab**) to open the radio wheel and choose **狐狸的电台**.
- Lyrics are hidden while the radio wheel is open.
- Changing stations, turning the radio off, or leaving the car only mutes; within the same game session, coming back resumes at the current position.
- VISE menu: **Insert** or **F4**.

### Add your own music

1. Put mp3 / flac / m4a / aac / wav / ogg / opus files into `FoxRadioMusic` in the VODKA root.
2. Close the game and run `FoxRadioMusic\Add-Music.cmd` (ffmpeg and ffprobe must be in PATH).
3. Start the game. Your songs are appended after the bundled jingle and join the loop.

Notes:
- Your tracks have **no lyrics** (audio only).
- Non-Latin filenames may appear as `?` in the F2 menu, but playback still works.
- Restarting the game resets the rotation to the first track; resume only works within one game session.

### License / content

The code is intended for personal use and modification; this repository contains no commercial music or third-party lyrics. See [NOTICE.md](NOTICE.md).

---

## 日本語

### これは何

VODKA のカーラジオ用 MOD です。ラジオホイールに **狐狸的电台（Fox Radio）** を追加し、付属の自作ジングルを流したあと、`FoxRadioMusic` に入れた曲をファイル名順にループ再生します。

### インストール

1. VODKA フォルダに **VISE 0.9.7** がインストールされていることを確認してください（この ZIP に VISE は含まれません）。
2. ゲームを終了します。
3. Release の ZIP を解凍し、`packages` と `FoxRadioMusic` を **VODKA のルート**（`vodka.exe` と `vise.ini` があるフォルダ）に置きます。
4. ゲームを起動します。VISE が `packages\FoxRadio` を自動で読み込みます。`scripts` にスクリプトをコピーする必要はありません。

> 旧フラット版を削除する場合：`scripts\custom_radio.luau`、`scripts\lib\vodka_radio_data.luau`、`scripts\custom_radio\` を削除してください。

### 使い方

- **F2**（パッド：LB + 十字キー左）：選曲メニュー。
  - 曲を選ぶ：その曲の最初から再生。
  - `Resume playback`：現在のバックグラウンド再生を続ける。
  - `Stop playback`：消音。
- 車内で **LB / L1**（キーボード既定は **Tab**）を押すとラジオホイールが開きます。**狐狸的电台** を選択してください。
- ラジオホイールを開いている間は歌詞が非表示になります。
- 局変更・ラジオ OFF・降車は消音だけで、同じゲームセッション内なら戻ったときに続きから再生されます。
- VISE メニュー：**Insert** または **F4**。

### 自分の音楽を追加

1. mp3 / flac / m4a / aac / wav / ogg / opus を VODKA ルートの `FoxRadioMusic` に入れます。
2. ゲームを終了し、`FoxRadioMusic\Add-Music.cmd` を実行します（PATH に ffmpeg と ffprobe が必要）。
3. ゲームを再起動すると、付属ジングルの後にあなたの曲が追加され、同じループに入ります。

注意：
- 追加した曲には**歌詞がありません**（音声のみ）。
- ファイル名が日本語や中国語の場合、F2 メニューでは `?` と表示されることがありますが、再生はできます。
- ゲームを再起動すると最初の曲からになります。続き再生は同じゲームセッション内のみ有効です。

### ライセンス / 内容について

コードは個人利用と改変を想定しています。このリポジトリに商業楽曲や第三者の歌詞は含まれていません。詳細は [NOTICE.md](NOTICE.md) を参照してください。

---

## Русский

### Что это

Радио-мод для VODKA. Добавляет станцию **狐狸的电台 (Fox Radio)** в меню радио в автомобиле: сначала играет встроенный самодельный джингл, затем по кругу воспроизводит музыку из папки `FoxRadioMusic` в порядке имён файлов.

### Установка

1. Убедитесь, что в папке VODKA установлен **VISE 0.9.7** (в этот ZIP VISE не входит).
2. Закройте игру.
3. Распакуйте ZIP из раздела Releases и положите папки `packages` и `FoxRadioMusic` в **корень VODKA** (туда, где находятся `vodka.exe` и `vise.ini`).
4. Запустите игру. VISE автоматически загрузит `packages\FoxRadio`; копировать что-либо в `scripts` не нужно.

> Удаление старой плоской версии: удалите `scripts\custom_radio.luau`, `scripts\lib\vodka_radio_data.luau` и папку `scripts\custom_radio\`.

### Использование

- **F2** (или LB + крестовина влево на геймпаде): меню песен.
  - Выбор песни: воспроизведение с начала.
  - `Resume playback`: продолжить текущую фоновую песню.
  - `Stop playback`: выключить звук.
- В машине зажмите **LB / L1** (по умолчанию на клавиатуре — **Tab**), откройте меню радио и выберите **狐狸的电台**.
- Пока меню радио открыто, текст песни скрыт.
- Смена станции, выключение радио или выход из машины только отключают звук; в рамках одного запуска игры при возврате воспроизведение продолжится с того же места.
- Меню VISE: **Insert** или **F4**.

### Своя музыка

1. Положите файлы mp3 / flac / m4a / aac / wav / ogg / opus в папку `FoxRadioMusic` в корне VODKA.
2. Закройте игру и запустите `FoxRadioMusic\Add-Music.cmd` (нужны ffmpeg и ffprobe в PATH).
3. Запустите игру: ваши треки добавятся после встроенного джингла и будут играть в том же цикле.

Примечания:
- У добавленных треков **нет текста** (только звук).
- Если имя файла не на латинице, в меню F2 оно может отображаться как `?`, но воспроизведение работает.
- После перезапуска игры список начинается с первого трека; продолжение работает только в пределах одного запуска.

### Лицензия / содержимое

Код предназначен для личного использования и изменения. В этом репозитории нет коммерческой музыки и сторонних текстов песен. Подробности — в [NOTICE.md](NOTICE.md).
