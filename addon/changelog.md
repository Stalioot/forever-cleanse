### 0.4.2

- Fix: with two or more debuffs on one member, the second icon was drawn a second time over the bottom-left piece.
- Fix: in battlegrounds, when the raid filled up, the squares got smaller but the icons kept their old size and overlapped. The game blocks changes to a debuff icon while it is on screen there, so the whole square is now scaled instead.
- With several debuffs, the pieces follow the order the debuffs landed in, and the first debuff's type symbol no longer shows behind the second one's.
- A + on the icon means the member has more than four debuffs you can remove.
- Names follow the roster during combat when someone leaves a raid and another player takes the place.
- In raids, a roster change updates the sound alert only for the players who joined or left.

### 0.4.1

- Fix: with the Everyone grid and the title bar Hidden, the frame's background and border stayed on screen. Now only the squares show; with On mouseover the background comes back together with the bar.

### 0.4.0

- Title bar option (under Grid): Shown, On mouseover (invisible until the mouse is on it) or Hidden. With Hidden and the Only afflicted grid, nothing is on screen until a debuff you can remove lands.
- Ctrl + right-click on a square opens the options and casts nothing (handy when the bar is hidden; `/fc` still works).

### 0.3.0

- Ten languages: English, Deutsch, Español, Français, Italiano, Português, Русский, 한국어, 简体中文, 繁體中文. The first time, the addon follows your game client; change it in the options.
- Works on every game client: spells are found by ID and cast with your client's own names (before, only the English client could cast).
- Debuff types and the preview's test debuffs use your client's words.

### 0.2.2

- The enemy buff box (Purge / Dispel Magic on your target) is gone: the game already shows your target's buffs you can remove.

### 0.2.1

- WoW: Forever's experience auras (Boosted Rest, the BONUS XP icon, and the other XP and rested auras) are always hidden: they are not debuffs to remove.
- Names in other alphabets (Russian, Korean, Chinese players) show with the game's fonts instead of empty boxes.

### 0.2.0

- Sound alert: the game itself plays a sound when a debuff you can remove lands, also in combat. Pick one of four game sounds (Flag, Ding, Bell, Ready) in the options; turn it off with the check box.
- Several debuffs on one member: up to four share the square, the icon is cut in one piece each in its own colour (half and half, then quarters). When one is removed the next one moves in.
- Preview: test debuffs now stack on members (add as many as you like), with a few different icons per type.

### 0.1.0

First beta.

- One square per group member (solo, party, raid), 5 per row in group order. A square lights up when that member has a debuff you can remove: border in the type colour, type symbol, debuff icon and duration. Works in combat.
- Click to remove: left button = first spell, right button = second spell (Mage, Druid, Priest, Paladin, Shaman), picked automatically from your class and known ranks. The bar shows your spell icons and the debuff types they remove.
- Options (gear on the bar, right-click, `/fc`) with a clickable live preview and an info page: grid mode, pulsing border, out-of-range fade, enemy buff box for Purge / Dispel Magic, size, bar opacity, lock, English / Italiano.
- Ignore list: by name or spell ID, or Browse every Curse, Poison, Disease and Magic debuff of WoW: Forever (spell tooltip on hover, all ranks added at once); Reset and Clear all.
