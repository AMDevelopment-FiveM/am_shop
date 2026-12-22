# AM Shop 2.3.1 – ox_target – FiveM / ESX / ox_inventory

Én resource med seks butikstyper. Samme indkøbskurv, træk og slip, søgning, kontantbetaling (item `money`) og kortbetaling (ESX `bank`) som tidligere. Alle varebilleder læses fra ox_inventory. De fire nye logoer er inkluderet.

## Installation (Windows / txAdmin)

1. Tag backup af den gamle `am_shop` og `ox_inventory/data/shops.lua`.
2. Erstat hele mappen `am_shop` med mappen fra ZIP-filen. Undgå dobbelt undermappe (`am_shop/am_shop`).
3. I `ox_inventory/data/shops.lua` skal du fjerne de fire eksisterende butikstabeller `Supermarked`, `Bilka`, `Elektronik` og `Vabenbutik` (hele tabellen, inklusive inventory, locations, blip og eventuelle targets). De er nu i am_shop. Behold alle øvrige shops, fx jobshops. Fjern ikke items eller våbendefinitioner fra ox_inventory. Det er vigtigt at fjerne selve de gamle shops og ikke kun deres blips, ellers er den gamle købsmulighed stadig aktiv.
4. Sørg for at `ElectronAC` (allerede i originalens manifest), ox_lib, es_extended og ox_inventory starter inden am_shop. Kræver OneSync.

```cfg
ensure ox_target
ensure am_shop
```

5. Genstart hele serveren via txAdmin, så ox_inventory genlæser sine butikker og klienterne får nye blips. Der kræves ingen SQL eller nye items.

## Config

Alt redigeres i `config.lua` under `Config.Shops`. Hver butik har `enabled`, `name`, `theme`, `blip`, `inventory` og `locations`.

| Nøgle | Tema | Placeringer |
|---|---|---:|
| Supermarked | market | 14 |
| Tankstation | gas | 5 |
| DollarPills | dollar | 1 |
| DigitalDen | digital | 1 |
| Vabenbutik | armory | 10 |
| DirtAndGrow | grow | 1 |

Alle 32 koordinater og grundpriser kommer fra den leverede ox-konfiguration. De fem almindelige LTD-placeringer er skilt ud fra supermarkederne. Andre placeringer, inklusive serverens custom koordinater, er beholdt som supermarkeder. Flyt en location mellem tabellerne hvis dit MLO bruger et andet brand. Tankstationen har som standard samme varer og grundpriser som supermarkedet, men har sin egen inventory-liste, som du frit kan ændre.

```lua
Config.Shops.DigitalDen.enabled = false -- eksempel, deaktiver butikstype
```

Ret `enabled = true` direkte i butikstabellen for at tænde/slukke. Hver placering arver tema, sortiment og blip fra sin butikstype. Tilføj flere placeringer som `{ pos = vec3(x, y, z), district = 'Bydel' }`. Item-navne matcher præcist ox_inventory. Ikke-eksisterende items vises ikke. `image` kan angives pr. vare, fx `image = 'phone.png'`; ellers bruges itemets ox-billede. `label` og `section` er valgfrie.

Priserne svarer til de tal, du gav i `price(...)`. Da definitionen af den gamle price-funktion ikke fulgte med, er `Config.PriceMultiplier` sat til 1.0; tilpas den hvis din gamle økonomi bruger en faktor.


## Blips

`Config.Blips = true` aktiverer alle butikkers blips. Hver butikstype har sit eget sprite-ID, farve, navn og skala, men alle er lagt i den fælles GTA-kategori `Butikker` via `Config.BlipCategory = { id = 1, name = 'Butikker' }`. Hvis en anden resource benytter kategori 12, så vælg et ledigt kategori-ID (12–133); GTA har begrænsninger på antallet af samtidige specialkategorier. Brug `id = 1`, hvis du foretrækker standardgruppering efter butikstype. `blip.enabled = false` skjuler kun blips for den pågældende type.

## NPC'er og ox_target

Hold venstre ALT nede og vælg **Åbn butik** på NPC'en. Markers, E og ox_lib TextUI er fjernet.

- Alle 32 placeringer har lokale NPC'er og deres egne ox_target-muligheder. NPC'er streames efter afstand og fjernes ved resource-stop.
- Ingen integration med andre butikssystemer er nødvendig. Hvis et andet script stadig spawner NPC'er samme sted, skal du deaktivere dets NPC'er for at undgå dubletter.
- `Config.Target` styrer label, ikon og targetafstand. `Config.Peds` styrer streaming.
- `pos` er kundens kasseposition. `ped.pos = vec4(x, y, z, heading)` er NPC'ens position og retning. Z følger spillerkoordinater; client.lua fratrækker 1.0 ved spawn. Standardplaceringerne er til GTA's normale butikker og kan tilpasses i dit MLO. Hvis en ny lokation ikke har `ped`, oprettes en standard-NPC ved `pos`.
- De 19 nye NPC-positioner er baseret på standardbutikkerne i [qb-shops](https://github.com/qbcore-fivem/qb-shops/blob/main/config.lua); alle lokationer skal kontrolleres i spillet.

## Test i spillet

1. Hold ALT på en 24/7-NPC i Strawberry. Kontrollér at der kun står én NPC, og at **Åbn butik** åbner den eksisterende NUI.
2. Test også LTD og de øvrige supermarkeder. Forlad området og kom tilbage; NPC og target skal genoprettes.
3. Test Dollar Pills, DigitalDen, våbenbutikker og Dirt & Grow. Ret eventuelt `ped.pos` i config.lua.
4. Test køb med kontanter og kort. Kontrollér at afstand, blips og øvrig funktionalitet er uændret.

Browserdemo: åbn `web/index-v22.html?demo=1&theme=market` i en browser. De øvrige temaer er `gas`, `dollar`, `digital`, `armory` og `grow`. Demo foretager ikke rigtige køb.

Teststatus: Lua-syntaks og ZIP-indhold kontrolleret. Live FiveM-test er ikke udført for denne version.

## Dirt & Grow

Ny butik med eget grønt tema, logo, NPC og blip. Kræver eksisterende ox_inventory-items `watering_can` og `fertilizer`. Startpriser 250 og 150 DKK. Placering og NPC-retning ved Grapeseed er foreløbige og ikke verificeret i spillet; ret i `Config.Shops.DirtAndGrow.locations`. Eksisterende shops og betalingskode er uændret.
