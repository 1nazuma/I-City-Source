# I-City Custom Voice Packs (`hg.VoicePacks`)

This guide explains how to create **zero-code Workshop Voice Packs** and **Lua-registered Voice Packs** for I-City-Source.

## 1. Zero-Code Workshop Folder Layout (Recommended)

Place audio files (`.wav`, `.mp3`, or `.ogg`) inside your addon under either:

- `sound/icity_voicepacks/<pack_id>/<slot>/`
- `sound/zcity_voicepacks/<pack_id>/<slot>/`

> Do **not** put `.json` files inside `sound/`. Garry's Mod Workshop `gmad.exe` rejects `.json` in `sound/`, so zero-code packs are discovered directly by directory structure.

Files placed directly inside `sound/icity_voicepacks/<pack_id>/` automatically map to the `idle` slot.

### Canonical Slot Folders & Aliases (17 Slots across 4 Groups)

| Group | Canonical Folder | Accepted Aliases | Trigger |
|---|---|---|---|
| `chatter` | `idle` | `normal`, `chatter`, `phrase`, `talk` | Manual speak key (`hg_phrase`) |
| `emotion` | `scared` | — | Emotion wheel: Scared |
| `emotion` | `yell` | — | Emotion wheel: Yell |
| `emotion` | `cheer` | — | Emotion wheel: Cheer |
| `emotion` | `satisfied` | — | Emotion wheel: Satisfied |
| `emotion` | `help` | `yell_for_help`, `need_help` | Emotion wheel: Yell for help |
| `emotion` | `someone_died` | `man_down`, `someonedied` | Emotion wheel: Someone died |
| `emotion` | `die` | `taunt`, `attack` | Emotion wheel: Die! |
| `tactical` | `kill` | `enemy_down`, `frag` | Killing a player |
| `tactical` | `teammate_death` | `ally_down`, `friendly_down`, `mandown` | Teammate dying nearby in LOS |
| `tactical` | `reload` | `reloading` | Reloading (25% chance, 3s CD) |
| `tactical` | `grenade_throw` | `grenade`, `frag_out`, `fire_in_the_hole` | Throwing a grenade |
| `trauma` | `pain_mid` | `pain`, `hurt`, `big_pain` | Pain > 60 speak / trauma cascade |
| `trauma` | `pain_heavy` | `moan`, `agony`, `severe_pain` | Pain > 100 / poison / internal pain |
| `trauma` | `burn` | `fire`, `burn_scream` | On fire burn scream |
| `trauma` | `laugh` | `berserk`, `insane_laugh` | Berserk state laugh |
| `trauma` | `mumble` | `braindead`, `concussion`, `slurred` | Brain damage >= 0.1 |
| `organism` | `breath` | `breathing`, `pant`, `breath_loop` | Heavy breathing loop |
| `organism` | `inhale` | `breath_in`, `hold_breath` | Hold-breath inhale / poison gasp |
| `organism` | `exhale` | `breath_out`, `release_breath` | Hold-breath exhale |
| `organism` | `cough` | `coughing` | Random event cough |
| `organism` | `cough_blood` | `blood_cough`, `choke_blood` | Blood cough / vomit choke |
| `organism` | `sneeze` | `sneezing` | Random event sneeze |
| `organism` | `wheeze` | `hypoxia_wheeze`, `gasp` | Hypoxia wheezing |
| `organism` | `drown` | `drowning`, `underwater_choke` | Underwater drowning gasp |
| `organism` | `freezing` | `shiver`, `cold_shiver` | Hypothermia shivering |

## 2. Optional Lua Registration (`lua/icity_voicepacks/<pack_id>.lua`)

Any `.lua` file inside `lua/icity_voicepacks/` is automatically `AddCSLuaFile`'d on Server and `include`'d on both Server and Client:

```lua
hg.VoicePacks.Register("my_pack", {
    Name = "My Voice Pack",
    Desc = "Short description shown in Voice Packs Studio",
    Author = "Your Name",
    Order = 50,
    LockPitch = false,     -- set true to always play at 100% original pitch
    DefaultPitch = 100,    -- default natural pitch in auto mode (85..115)
    BaseDirectory = "icity_voicepacks/my_pack",
    Slots = {
        -- Optional explicit paths (merged with BaseDirectory)
        idle = {
            "my_addon/vo/line1.ogg",
            "my_addon/vo/line2.ogg"
        }
    }
})
```

## 3. Server ConVars

- `hg_voicepack_enable` (default `1`): Master toggle for custom voice packs.
- `hg_voicepack_allow_builtin_tactical` (default `1`): Allow non-admin players to equip built-in tactical/faction packs (`zcity_swat`, `zcity_nationalguard`, `zcity_specops`, `zcity_terrorist`, `zcity_ghetto`).
- `hg_voicepack_override_human_classes` (default `0`): Allow custom voice packs to override human faction class voices (SWAT, National Guard, Commander Forces, Terrorist, Bloodz, Groove). Hard lore classes (`Gordon`, `headcrabzombie`, `Combine`, `Metrocop`) are always locked.

## 4. Client ConVars & Commands

- `hg_voicepack_selected` (default `"default"`): Global voice pack ID.
- `hg_voicepack_pitch_mode` (default `"auto"`): `"auto"` or `"custom"`.
- `hg_voicepack_pitch` (default `100`): Custom pitch (`85`..`115`).
- `hg_voicepacks`: Open Voice Packs Studio.
- `hg_voicepacks_rescan`: Rescan `sound/icity_voicepacks/` and `sound/zcity_voicepacks/`.
