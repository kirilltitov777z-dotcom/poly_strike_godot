# Poly Strike — Godot 3.5

Тактический FPS + банихоп на **Godot 3.5.3** (GLES2-рендерер, работает на
OpenGL 2.1 / Radeon HD 6320 / AMD E-450). Никакого C, SDL, apt и компиляторов
на Puppy — GitHub Actions собирает готовый 32-битный бинарник и кладёт его в
релиз `latest`.

## Запуск на TrixiePup32-Retro

Скачай один файл и запусти:

```sh
curl -fL -O https://github.com/kirilltitov777z-dotcom/poly_strike_godot/releases/download/latest/polystrike_godot
chmod +x polystrike_godot
./polystrike_godot
```

Или клон + готовый скрипт:

```sh
git clone https://github.com/kirilltitov777z-dotcom/poly_strike_godot.git
cd poly_strike_godot
chmod +x get.sh
./get.sh
```

`apt` не вызывается вообще. Если сети нет — возьми бинарник из релиза заранее.

## Управление

| Клавиша | Действие |
|---|---|
| WASD | движение |
| Мышь | обзор (pointer lock) |
| Space | прыжок / банихоп / Wall-Kick у стены |
| Shift | присед (медленнее, тише) / ускорение в воздухе |
| 1–6 | купить / выбрать оружие |
| R | перезарядка |
| E | заложить C4 на точке A |
| F | осмотр ножа (+ стиль) |
| ЛКМ / ПКМ | огонь / прицел |
| Esc | освободить мышь (клик — снова захватить) |

## Что внутри

- Quake-движение: friction, accelerate, air-strafe, банихоп, гравитация.
- Wall-Kick: Space у стены в воздухе отталкивает от неё и вверх.
- 5 ботов: waypoint-навигация, проверка линии sight, стрельба, defuse C4.
- 6 оружий: AK-47, M4A1-S, AWP, Desert Eagle, MP5, нож. Хедшот x3.
- Разрушаемые ящики (4 попадания).
- Раунды: закупка → бой → закладка/дефьюз → счёт и экономика.
- Шкала стиля: хедшоты, банихоп, Wall-Kick, нож — бонусные $150 за 100 очков.
- HUD: FPS, спидометр, HP/броня, патроны, деньги, счёт, радар, таймер C4.
- Звуки и геометрия генерируются кодом, внешних ассетов нет.

## Оптимизация под AMD E-450 / Radeon HD 6320

- Рендерер **GLES2** (`use_gles2=true`) — OpenGL 2.1 без GLES3/PBR.
- Разрешение **800x600**, жёсткий кап **60 FPS** (`Engine.target_fps = 60`).
- Тени выключены полностью, `DirectionalLight.cast_shadow = false`.
- Материалы — только albedo, `metallic=0`, `roughness=1`: шейдер GLES2 минимальный.
- Статика — 28 коробок, ~40 draw calls на кадр, без альфа-блендинга.
- Дальность камеры 120, туман 18–85 — грубое отсечение по глубине.
- 4 бота, по одному raycast LOS на бота в кадр, ИИ на 60 Гц.
- ВСО под 8-битный PCM генерируется в памяти, файлов нет.

## Сборка

Workflow `.github/workflows/release.yml` на каждом пуше в `main`:

1. качает Godot 3.5.3 headless и export templates;
2. экспортирует пресет `Linux/X11 32` (`binary_format/64_bits=false`);
3. публикует `polystrike_godot` в релиз `latest`.
