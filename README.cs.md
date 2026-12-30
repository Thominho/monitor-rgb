<p align="center">
  <a href="README.md">English</a> · <b>Čeština</b>
</p>

<h1 align="center">monitor-rgb</h1>

<p align="center">
  <b>Koupili jste dobrý monitor, připojili ho k Macu a obraz je vybledlý a písmo divné?</b><br>
  Monitor za to nejspíš nemůže. Tohle to spraví jedním příkazem.
</p>

<p align="center">
  <a href="https://github.com/Thominho/monitor-rgb/releases/latest"><img src="https://img.shields.io/github/v/release/Thominho/monitor-rgb?label=verze&color=0a84ff" alt="Nejnovější verze"></a>
  <img src="https://img.shields.io/badge/Mac-Apple%20silicon-555?logo=apple&logoColor=white" alt="Mac s Apple silicon">
  <img src="https://img.shields.io/badge/sudo-nikdy-34c759" alt="Nikdy nepotřebuje sudo">
  <img src="https://img.shields.io/badge/na%20pozad%C3%AD-nic%20neb%C4%9B%C5%BE%C3%AD-34c759" alt="Na pozadí nic neběží">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/Thominho/monitor-rgb?label=licence&color=555" alt="Licence MIT"></a>
  <a href="https://github.com/Thominho/monitor-rgb/stargazers"><img src="https://img.shields.io/github/stars/Thominho/monitor-rgb?style=social" alt="Hvězdy na GitHubu"></a>
</p>

<p align="center">
  <img src="assets/pred-a-po.png" alt="Předtím: šedá černá a vybledlé barvy. Potom: černá je černá, barvy jsou plné a písmo hladší." width="840">
</p>
<p align="center"><sub>Písmo vykreslil macOS, zvětšeno 6×. Barvy vlevo ukazují, co udělá monitor, který si omezený rozsah vyloží jako plný.</sub></p>

## Spravte to

```bash
curl -fsSL https://raw.githubusercontent.com/Thominho/monitor-rgb/main/install.sh | bash
```

```bash
monitor-rgb
```

Hotovo. Monitor jednou blikne, a kdyby se nastavení restartem ztratilo, po přihlášení se samo obnoví. Nelíbí se vám to? `monitor-rgb zpet` vrátí, co bylo předtím.

## Co je vlastně špatně

Mac se s monitorem na způsobu přenosu obrazu domlouvá sám. Když vybere špatně, **v Nastavení to nepoznáte**:

| Co vidíte | Co se děje | Co udělá monitor-rgb |
|---|---|---|
| Černá je šedá, barvy vybledlé | Mac posílá **omezený rozsah** barev (YCbCr) | přepne na **RGB s plným rozsahem** |
| Všechno je mdlé a barevný text má rozmazané okraje | je zapnuté **HDR** a barvy jdou v poloviční přesnosti (4:2:2) | **vypne HDR** |
| Písmo je hrubé, na MacBooku přitom krásné | macOS na monitorech 1440p kreslí písmo **bez HiDPI** a v Nastavení ho nenabídne | zapne **skrytý režim HiDPI** ve stejné velikosti plochy |

Ten poslední řádek je nejlepší: režim v systému **už je**, macOS ho jen neukazuje. Žádný virtuální displej, žádný program na pozadí.

## Příkazy

| Příkaz | Co udělá |
|---|---|
| `monitor-rgb` | zapne obojí, barvy i hladké písmo |
| `monitor-rgb barvy` | jen barvy |
| `monitor-rgb pismo` | jen hladké písmo |
| `monitor-rgb stav` | ukáže, co do monitoru opravdu jde, nic nemění |
| `monitor-rgb zpet` | vrátí nastavení z doby před prvním spuštěním |
| `monitor-rgb aktualizuj` | stáhne novou verzi |
| `monitor-rgb autoupdate off` | vypne automatické aktualizace |
| `monitor-rgb autorestore off` | po přihlášení už nic neobnovuje |

Podle jazyka systému mluví česky, nebo anglicky.

## Je to bezpečné?

- **Vybírá jen z režimů, které pro váš monitor nabízí sám macOS.** Nic si nevymýšlí a po každé změně ověří, že se opravdu provedla.
- **Bez sudo, bez úprav systému, bez sledování.** K internetu se připojuje jen kvůli aktualizacím na GitHubu: jednou denně se na chvilku spustí, zkontroluje novou verzi a skončí. Po přihlášení zkontroluje monitor a taky skončí.
- **Podepsané certifikátem Apple Developer ID.** Instalace i aktualizace odmítnou soubor, který nepodepsal stejný vývojář.
- **Jeden čitelný soubor:** [`monitor-rgb.swift`](monitor-rgb.swift).

## Časté otázky

<details>
<summary><b>Bude písmo stejně ostré jako na MacBooku?</b></summary>

Ne. MacBook má přes 250 pixelů na palec, 32" monitor 1440p asi 93 a program pixely nepřidá. Písmo ale bude hladší a rovnoměrnější, protože se vykreslí ve dvojnásobném rozlišení a pak zmenší.
</details>

<details>
<summary><b>Zpomalí to Mac?</b></summary>

Barvy ne. Hladké písmo znamená, že grafika kreslí čtyřikrát víc bodů, například 5120 × 2880 místo 2560 × 1440. Při běžné práci to na M1 Pro nevadí. Kvůli hrám ho můžete vypnout přes `monitor-rgb zpet`.
</details>

<details>
<summary><b>Po přepnutí se ztrácejí detaily ve stínech</b></summary>

Monitor pořád čeká omezený rozsah. V jeho menu přepněte rozsah HDMI (HDMI/RGB Range, Black Level) na Auto nebo Full.
</details>

<details>
<summary><b>Vypne to HDR. Co když ho chci?</b></summary>

Pak pro vás monitor-rgb není. HDR a hladké písmo dohromady nejdou, hladký režim na vyzkoušeném monitoru HDR vůbec nenabízí. Původní stav vrátí `monitor-rgb zpet`.
</details>

<details>
<summary><b>Proč ne BetterDisplay?</b></summary>

[BetterDisplay](https://betterdisplay.pro) je skvělý a umí mnohem víc. Pružné škálování HiDPI je ale [v placené verzi Pro](https://betterdisplay.pro/guide/licensing/free-and-pro-features/). monitor-rgb dělá jen dvě věci, zadarmo a jedním příkazem.
</details>

<details>
<summary><b>Na čem to je vyzkoušené?</b></summary>

Zatím na jedné sestavě: MacBook Pro M1 Pro, macOS 26.6.2, monitor MSI MAG 325QF (2560 × 1440, 144 Hz, HDMI). Používá nezdokumentované funkce macOS, takže ho velká aktualizace systému může rozbít. **Funguje vám to jinde, nebo naopak ne? [Dejte vědět](https://github.com/Thominho/monitor-rgb/issues/new) a přiložte výstup `monitor-rgb stav`.**
</details>

<details>
<summary><b>Jak to odinstaluju?</b></summary>

```bash
monitor-rgb zpet; monitor-rgb autoupdate off; monitor-rgb autorestore off; rm ~/.local/bin/monitor-rgb
rm -r ~/Library/Application\ Support/monitor-rgb
```
</details>

<details>
<summary><b>Chci to spustit bez instalace</b></summary>

Stačí mít Xcode nebo Command Line Tools:

```bash
git clone https://github.com/Thominho/monitor-rgb.git && ./monitor-rgb/monitor-rgb.swift
```
</details>

---

<p align="center">
  <b>Pomohlo to? Dejte ⭐, ať to najde i další člověk, který se chystá vrátit úplně dobrý monitor.</b>
</p>

<p align="center"><sub><a href="CHANGELOG.md">Změny</a> · <a href="LICENSE">Licence MIT</a></sub></p>
