# TTSavely – TikTok Sound Saver & Spotify-Style Player (iOS)

Eine iOS-App (SwiftUI), mit der du Sounds aus TikTok speichern und anschließend offline wie bei Spotify abspielen kannst.

## Features
- **TikTok-Sounds speichern**: TikTok-Link einfügen (automatische Zwischenablage-Erkennung) und direkt als Audio speichern.
- **Lokaler Video/Audio-Import**: Gespeicherte TikTok-Videos aus der **Fotos-App** oder **Dateien-App** importieren – die App extrahiert automatisch die Audiospur (`.m4a`).
- **Spotify-Design & Player**:
  - **Start**, **Suche** und **Bibliothek** Tabs
  - Persistenter **Mini-Player** über der Tab-Leiste
  - **Full-Screen Player** mit Cover, Scrubbing-Slider, Shuffle, Repeat (Aus / Alle / 1), Wiedergabegeschwindigkeit (0.75x – 2x) und Warteschlange
  - **Playlists** & **Lieblingssounds**
- **Hintergrund-Wiedergabe & Sperrbildschirm**: Läuft weiter, wenn das iPhone gesperrt ist, inkl. Steuerung im Control Center & Sperrbildschirm.

## `.ipa` über GitHub Actions bauen

1. Erstelle ein neues Repository auf GitHub und lade alle Dateien dieses Ordners hoch (inkl. dem versteckten `.github/`-Ordner).
2. Öffne auf GitHub den Tab **Actions**.
3. Wähle den Workflow **Build Unsigned IPA** (startet automatisch bei jedem Push auf `main`/`master` oder manuell über **Run workflow**).
4. Nach ca. 2–3 Minuten findest du unten unter **Artifacts** die Datei `TTSavely-iOS-IPA` (`TTSavely.ipa`).
5. Lade die `TTSavely.ipa` herunter und installiere sie auf deinem iPhone mit **SideStore**, **AltStore**, **Sideloadly** oder **TrollStore**.
