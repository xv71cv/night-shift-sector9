# NIGHT SHIFT: SECTOR 9 (Roblox Co-op Korku / Kaçış MVP)

**Doors** ve **Lethal Company** tarzında, 1–4 kişilik co-op korku & kota (extraction) oyunu MVP'si.  
Harita, lobi, ışıklandırma, dolaplar, toplanabilir hurdalar, yaratık (The Stalker), HUD ve mağaza **tamamen kodla (prosedürel)** oluşturulur — Roblox Studio'ya aktarıp **Play**'e bastığın anda oynanabilir!

---

## Oyun Döngüsü (Core Loop)
1. **Lobi & Airlock**: Oyuncular yeşil **Airlock** platformuna çıkar (8 saniye geri sayım, tek kişi veya 4 kişiye kadar co-op başlar).
2. **Karanlık Tesis & Kota**: Her katta rastgele loot'lar (*Scrap Metal*, *Energy Cell*, *Encrypted Core*, *Sector-9 Artifact*) toplanır. Kota dolunca son odadaki **Extraction Gate** yeşile döner.
3. **The Stalker (Korku & Saklanma)**:
   - Işıklar titremeye başlar ve uyarı çıkar: **Dolaba (`E`) saklan!**
   - Saklanmayan oyuncuyu Stalker yakalar → Jumpscare + **Instant Revive** (Robux DevProduct) ekranı.
4. **Kalıcı İlerleme & Mağaza (`DataStore`)**:
   - Kazanılan **Credits** ve **BestFloor** otomatik kaydedilir.
   - Lobi'deki **Gear Shop**'tan kalıcı ekipmanlar (*Tactical Flashlight*, *Kinetic Boots*, *Entity Sensor*) alınabilir.

---

## Kontroller
- **`F`** — El fenerini aç / kapat
- **`Left Shift`** — Koş (Stamina harcar)
- **`E`** — Loot topla / Dolaba saklan ve çık / Extraction kapısını aç / Mağazayı aç

---

## Roblox Studio'ya Nasıl Aktarırsın?

### Yöntem 1: Rojo ile (Önerilen — 1 Dakika)
1. Roblox Studio'da boş bir **Baseplate** aç (mevcut `Baseplate` parçasını silebilirsin, lobi otomatik oluşur).
2. Terminalde bu klasörde `rojo serve` çalıştır.
3. Studio'da **Rojo** eklentisinden **Connect**'e tıkla ve **Play (F5)**'e bas.

### Yöntem 2: Manuel (Eklentisiz)
1. `ReplicatedStorage` içine `Shared` adında bir `Folder` aç:
   - `Config` (ModuleScript) ← `src/shared/Config.luau`
   - `Remotes` (ModuleScript) ← `src/shared/Remotes.luau`
2. `ServerScriptService` içine `Server` adında bir `Folder` aç:
   - `DataManager` (ModuleScript) ← `src/server/DataManager.luau`
   - `MapGenerator` (ModuleScript) ← `src/server/MapGenerator.luau`
   - `StalkerAI` (ModuleScript) ← `src/server/StalkerAI.luau`
   - `ShopManager` (ModuleScript) ← `src/server/ShopManager.luau`
   - `GameManager` (Script) ← `src/server/GameManager.server.luau`
3. `StarterPlayer` → `StarterPlayerScripts` içine `Client` adında bir `Folder` aç:
   - `HorrorClient` (LocalScript) ← `src/client/HorrorClient.client.luau`
   - `HUD` (LocalScript) ← `src/client/HUD.client.luau`
4. **Game Settings → Security → Enable Studio Access to API Services** ayarını aç (DataStore kaydı için; kapalıysa bile oyun hata vermeden test modunda çalışır).

---

## Monetizasyon (Robux Geliri) Nasıl Aktif Edilir?
`src/shared/Config.luau` içindeki `Config.Monetization` tablosuna kendi Roblox ürün ID'lerini yazman yeterli:
- `ReviveProductId`: Anında canlanma (önerilen: **29 Robux**) — `0` iken Studio'da ücretsiz test edilebilir.
- `DoubleCreditsPassId`: Kalıcı 2x Credits Gamepass (önerilen: **149 Robux**).
- `VipFlashlightPassId`: Ultra parlak VIP el feneri Gamepass (önerilen: **99 Robux**).

---

## Oyunu Viral Yapacak Sonraki Adımlar (v2 Yol Haritası)
1. **Ses Tasarımı (En Yüksek Etki)**: Işık titreme cızırtısı, kalp atışı, Stalker çığlığı ve dolap kapı sesi (`Sound` nesneleri) eklemek TikTok/YouTube kliplerini 5x güçlendirir.
2. **İkinci Yaratık ("The Mimic" veya "The Watcher")**: Bakınca duran ama arkanı dönünce gelen ikinci bir yaratık eklemek co-op iletişimini (sesli sohbette bağırışları) patlatır.
3. **Proximity Voice Chat**: Roblox'un dahili sesli sohbetini (Spatial Voice) aktif etmek Lethal Company hissini birebir verir.
4. **Günlük Görevler & Kozmetik Fener Skinleri**: Günlük geri dönüş (Day-1 / Day-7 retention) oranını ciddi artırır.
