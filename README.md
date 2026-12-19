# Poly Strike — Godot 3.5 (GLES2)

Тактический FPS + банихоп в духе CS:GO на **Godot 3.5.3**: рендерер **GLES2**
(OpenGL 2.1), работает на TrixiePup32-Retro / AMD E-450 / Radeon HD 6320.
Никакого C, SDL, apt и компиляторов на Puppy: GitHub Actions собирает готовый
32-битный бинарник, а он же лежит в репозитории для прямой raw-ссылки.

## Запуск на TrixiePup32-Retro

Скачай один файл по прямой raw-ссылке (без редиректов GitHub Releases):

```sh
curl -fL -O https://raw.githubusercontent.com/kirilltitov777z-dotcom/poly_strike_godot/main/polystrike_godot
chmod +x polystrike_godot
./polystrike_godot
```

Или через wget:

```sh
wget -O polystrike_godot https://raw.githubusercontent.com/kirilltitov777z-dotcom/poly_strike_godot/main/polystrike_godot
chmod +x polystrike_godot
./polystrike_godot
```

Если старый файл уже был — удали его перед скачиванием: `rm -f polystrike_godot`.
Если интернет есть, но `raw.githubusercontent.com` не резолвится, пропиши DNS:
`echo "nameserver 1.1.1.1" > /etc/resolv.conf`.

### Быстрое скачивание (в 8-10 раз быстрее)

Обычный `wget`/`curl` качает одним потоком ~50 КБ/с (около 13 минут).
Скрипт `get_fast.sh` тянет тот же raw-файл 24 потоками по диапазонам байт,
докачивает только битые куски при повторе и проверяет точный размер:

```sh
rm -f polystrike_godot
curl -fL -o get_fast.sh https://raw.githubusercontent.com/kirilltitov777z-dotcom/poly_strike_godot/main/get_fast.sh
# если curl нет: wget -O get_fast.sh https://raw.githubusercontent.com/kirilltitov777z-dotcom/poly_strike_godot/main/get_fast.sh
sh get_fast.sh
./polystrike_godot
```

Скорость на канале ~400 КБ/с: весь бинарник за ~75-90 секунд вместо 13 минут.
Можно поднять число потоков: `PARTS=32 sh get_fast.sh`. Если `curl` нет, а `wget`
BusyBox (не умеет Range) — скрипт сам скачает одним потоком и проверит размер.
Запасной вариант
(клон + скрипт):

```sh
git clone https://github.com/kirilltitov777z-dotcom/poly_strike_godot.git
cd poly_strike_godot
chmod +x get.sh
./get.sh
```

`apt` не вызывается вообще. Бинарник в репозитории обновляется после каждой
сборки workflow (папка `build/` не нужна, PCK встроен в ELF).

## Управление

| Клавиша | Действие |
|---|---|
| WASD | движение (Quake friction / accelerate / air-strafe) |
| Мышь | обзор (pointer lock) |
| Space | прыжок / банихоп / Wall-Kick у стены; в BUY — старт раунда |
| Shift | идти медленнее |
| ЛКМ | огонь / удар ножом |
| ПКМ | прицел AWP (FOV 35 + снайперский прицел) |
| 1–8 | купить или взять: 1 USP-S, 2 Desert Eagle, 3 MP5-SD, 4 AK-47, 5 M4A4, 6 AWP, 7 Knife, 8 Kevlar ($650) |
| B | подсказка меню закупки |
| R | перезарядка (магазин вынимается и вставляется в viewmodel) |
| E | держать на точке A/B — закладка C4 (3.2 с) |
| Колесо мыши | переключение купленного оружия |
| Tab | таблица счёта |
| Esc | пауза и освобождение мыши; клик — продолжить |

Покупка работает в фазе BUY или в T-спавне (x -12..12, z -62..-40).
Стартовые деньги $800, кевлар $650 поглощает половину урона.

## Что внутри

- **Карта в духе de_mirage** (блочный ремейк): T spawn, Mid с дверями, Top Mid
  block и ящиками, Short/Catwalk, вертикальный Jungle, A site с Palace-платформой,
  ступенькой, колонной и ящиками, коридор T→A, B Apartments, B site с Van и
  лавкой, Connector, Market, CT spawn и коридоры CT→A / CT→B. 30 waypoint-точек.
- **7 оружий**: USP-S (стартовый, $0), Desert Eagle ($700), MP5-SD ($1500),
  AK-47 ($2700), M4A4 ($3100), AWP ($4750, зум), Knife ($0). У каждого своя
  скорострельность, магазин, запас, урон, разброс, звук и viewmodel; AWP
  снимается со скопа после выстрела.
- **Хедшоты x4**, хитмаркер (белый / красный на голову), киллфид.
- **4 бота CT** (Alpha, Bravo, Charlie, Delta): синие гуманоиды из боксов
  (голова/бронежилет/руки/ноги/шлем/винтовка), капсульный коллайдер, маршруты
  по waypoints, проверка линии видимости raycast, стрейф и стрельба, дефьюз C4.
- **Разрушаемые ящики**: 4 попадания — ящик исчезает, +стиль.
- **Раунды**: BUY 15 с → LIVE 115 с → закладка C4 (40 с таймер) → дефьюз 5 с →
  ROUND_END 4 с. Победа T: все CT мертвы или C4 взорвалась. Победа CT: игрок
  убит, время вышло или C4 разминирована.
- **Экономика**: +$300 за убийство, +$3000 за раунд, +$1400 за проигрыш,
  +$150 за каждые 100 очков стиля (хедшоты, банихоп, wall-kick, нож, ящики).
  Щит поглощает 50% урона, пока не кончится.
- **HUD в стиле CS:GO** (полностью рисуется кодом, шрифт ASCII): прицел,
  верхняя панель CT/T + таймер/C4, радар с картой, точками A/B, ботами и
  стрелкой игрока, киллфид, деньги/HP/броня/стиль/FPS/скорость, оружие,
  магазин/запас, полоса перезарядки, меню закупки, таблица счёта, снайперский
  прицел AWP, вспышки урона/взрыва, экран паузы.
- **Всё процедурное**: 9 текстур (sand, wall, brick, wood, concrete, metal,
  door, site, grass) генерируются кодом 64x64, звуки (22 шт.) — 8-битный PCM в
  памяти. Внешних ассетов нет.

## Оптимизация под AMD E-450 / Radeon HD 6320

- Рендерер **GLES2**: `[rendering] quality/driver/driver_name="GLES2"` в
  `project.godot` — OpenGL 2.1, без GLES3/PBR.
- Разрешение **800x600**, жёсткий кап **60 FPS** (`Engine.target_fps = 60`),
  vsync выключен.
- Тени выключены полностью: `sun.shadow_enabled = false`, у мешей
  `cast_shadow = SHADOW_CASTING_SETTING_OFF`.
- Материалы — только albedo-текстура, `roughness = 1`, `metallic = 0`,
  `SPECULAR_DISABLED`, `DIFFUSE_LAMBERT`.
- Статическая геометрия мира склеена в один ArrayMesh на материал (9 draw
  calls вместо сотен коробок); коллизии — отдельные BoxShape.
- Дальность камеры 160, туман 38–130; 4 бота, по одному raycast LOS на бота в
  тик, ИИ на 60 Гц.
- Звук — фиксированный пул из 14 AudioStreamPlayer, без создания нод на выстрел.

## Сборка

Workflow `.github/workflows/release.yml` на каждом пуше в `main`:

1. качает Godot 3.5.3 headless и export templates;
2. экспортирует пресет `Linux/X11 32` (`binary_format/64_bits=false`,
   `binary_format/embed_pck=true`), бинарник не стрипается — секция `pck`
   должна остаться на месте;
3. проверяет наличие непустой ELF-секции `pck`;
4. публикует `polystrike_godot` в релиз `latest` (ассет ~40 МБ).
