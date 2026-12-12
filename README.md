<div align="center">
  <img src="icon.png" width="220" alt="Cocoleaks">
  <h1>Cocoleaks</h1>
  <p><b>aka MymyLeaks</b></p>
  <p>Лёгкий риппер карт/моделей и честный leak-checker для Roblox.<br>
  Без F-клавиш, без fly, FPS-буста и team-lock.</p>
</div>

## Запуск

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Gahaglet/cocoleaks/main/loader.luau"))()
```

Если raw GitHub тормозит — зеркало:

```lua
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/Gahaglet/cocoleaks@main/loader.luau"))()
```

Нужен executor с `saveinstance` (**Dex++ / UniversalSynSaveInstance**),
`writefile` и `loadstring`. `getcustomasset` желателен — без него будет
буквенный fallback `C`, но сам Cocoleaks работает.

## Что умеет

| Вкладка | Что делает |
|---|---|
| **Rip** | Сохраняет всё место, выбранные объекты или только скрипты в `.rbxl` / `.rbxm` |
| **Explorer** | Дерево как в Dex++: сервисы, дети, чекбоксы, поиск, свойства и атрибуты |
| **Leak Check** | Показывает загруженные скрипты, исходник/байткод, защиту, URL лоадеров и verdict |
| **About** | Версия, watermark, проверка обновлений, GitHub |

UI — старый тёмный Cocoleaks: Rip, Explorer, Leak Check и About отдельными
вкладками, без F-клавиш и лишних панелей.

Rip работает через `saveinstance`: binary/XML, decompile, safe mode,
ignore default properties, прогресс и отмена. Свой сериализатор не нужен.

## Куда сохраняет

Все пути считаются от папки executor'а (`workspace`):

```text
Cocoleaks/
  Rips/<Игра>/
    Place/<Игра>.rbxl
    Models/<Объект>/<Объект>.rbxm
    Scripts/<Игра>_Scripts.rbxl
  Leaks/<Игра>/
    Source/<Скрипт>.lua
    Bytecode/<Скрипт>.luac
  Leaks/_URLs/<дата>.lua
```

Полное место называется именем игры, выбранная модель — именем объекта.
Совпадения не перезаписываются: добавится `_2`, `_3`. Rip и Leak лежат
в разных папках и не смешиваются.

## Честно

- Cocoleaks не «взламывает» Luraph/Moonsec/VM. Если клиент не отдаёт код —
  Leak Check так и напишет: **«сорян братан»**.
- Серверные `Script` не появляются в клиенте магическим образом.
- `saveinstance` должен быть в executor'е. Без него Rip не работает.
- `getscriptsource` / `decompile` есть не везде. Где нет — будет байткод
  или честный отказ.
- `getcustomasset` есть не во всех executor'ах — тогда иконка векторная.

## Обновления

Лоадер при запуске проверяет `version.json`, сверяет размер и SHA-256,
пробует raw GitHub → jsDelivr → statically и кэширует последний удачный core.
Если всё недоступно — запускает кэш.

Иконка лежит **внутри лоадера** как base64: без Roblox asset ID и без
внешнего PNG. При запуске она декодируется в `Cocoleaks/icon.png` и
подключается через `getcustomasset`.

## Лицензия

Лоадер — MIT. Core — proprietary, без права редистрибуции и ребрендинга.
Подробности в [LICENSE](LICENSE).

Cocoleaks — неофициальный фанатский проект, не связан с Roblox Corporation.
Roblox является товарным знаком Roblox Corporation.
