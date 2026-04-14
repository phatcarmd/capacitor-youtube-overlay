# capacitor-youtube-overlay

[English](README.md) | [Français](README.fr.md) | [Tiếng Việt](README.vi.md) | [日本語](README.ja.md)

<p align="left">
  <img src="https://img.shields.io/badge/Capacitor-5.x-blue?style=flat-square" alt="Capacitor 5.x" />
  <img src="https://img.shields.io/badge/Platforms-iOS-28A745?style=flat-square" alt="Platforms: iOS" />
  <img src="https://img.shields.io/badge/License-MIT-E1AD01?style=flat-square" alt="License: MIT" />
</p>

Plugin Capacitor pour iOS qui affiche un lecteur vidéo YouTube natif WKWebView en superposition sur l'emplacement d'une iframe web. Résout la fameuse Erreur 153 d'iOS (Lecture multimédia non autorisée / restriction cross-origin dans WKWebView) lors de l'intégration de YouTube.

Sur Android et le Web, ce plugin se termine immédiatement (no-op), permettant à votre `<iframe>` de repli standard de fonctionner parfaitement.

## Installation

Comme ce plugin est construit localement :

```bash
npm install /path/to/capacitor-youtube-overlay
npx cap sync
```

## How It Works

1. Vous créez un `<iframe>` ou un `<div>` dans votre HTML qui servira d'espace réservé (placeholder).
2. Vous passez le résultat de `getBoundingClientRect()` de cet élément au plugin.
3. **Sur iOS** : Le plugin crée une `WKWebView` native contenant le lecteur YouTube et la place exactement sur votre espace réservé. Les événements de défilement (scroll) et de redimensionnement (resize) sont synchronisés.
4. **Sur Android/Web** : Le plugin ne fait rien. Vous utilisez simplement votre `<iframe>` YouTube habituel à cet emplacement.

## Usage in Ionic (Angular / React / Vue)

Nous fournissons une fonction utilitaire pratique `showAndSync` prête à l'emploi.

### Example (Angular / Vue / Vanilla JS)

```html
<!-- Espace réservé (The placeholder). 
     Sur iOS, la vue native viendra le recouvrir.
     Sur Android/Web, cette iframe fonctionnera normalement. -->
<iframe 
  #youtubeIframe
  id="yt-placeholder"
  width="100%" 
  height="300" 
  src="https://www.youtube.com/embed/dQw4w9WgXcQ?autoplay=1&mute=1&playsinline=1" 
  frameborder="0" 
  allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture" 
  allowfullscreen>
</iframe>
```

```typescript
import { Component, AfterViewInit, OnDestroy, ElementRef, ViewChild } from '@angular/core';
import { Capacitor, PluginListenerHandle } from '@capacitor/core';
import { 
  showAndSync, 
  YoutubeOverlay, 
  PlayerStateEvent, 
  PlayerErrorEvent 
} from 'capacitor-youtube-overlay';

@Component({
  selector: 'app-youtube',
  templateUrl: './youtube.component.html'
})
export class YoutubeComponent implements AfterViewInit, OnDestroy {
  @ViewChild('youtubeIframe') iframeRef!: ElementRef<HTMLElement>;
  
  private stopSyncFn?: () => void;
  public videoId = 'dQw4w9WgXcQ';
  
  // Conserver les références des écouteurs pour pouvoir les supprimer
  private stateListener?: PluginListenerHandle;
  private errorListener?: PluginListenerHandle;
  private readyListener?: PluginListenerHandle;

  async ngAfterViewInit() {
    // Superposition uniquement sur iOS. Android et le Web gèrent l'iframe très bien.
    if (Capacitor.getPlatform() === 'ios') {
      
      // 1. Initialiser les écouteurs avant l'affichage
      await this.setupYouTubeListeners();
      
      const el = this.iframeRef.nativeElement;
      
      // 2. showAndSync configure automatiquement les polling de scroll/resize
      // pour que l'overlay natif reste ancré sur votre élément HTML.
      this.stopSyncFn = await showAndSync(el, this.videoId, {
        autoplay: true,
        mute: true, // Recommandé sur iOS si autoplay est activé
        cornerRadius: 12, // Belles bordures arrondies
      });
    }
  }

  private async setupYouTubeListeners() {
    this.stateListener = await YoutubeOverlay.addListener('stateChange', (event: PlayerStateEvent) => {
      console.log('Player state changed to:', event.state, 'Code:', event.code);
    });

    this.errorListener = await YoutubeOverlay.addListener('playerError', (event: PlayerErrorEvent) => {
      console.error('YouTube Error:', event.code, event.message);
    });

    this.readyListener = await YoutubeOverlay.addListener('ready', () => {
      console.log('Native YouTube Player is Ready!');
    });
  }

  async ngOnDestroy() {
    if (Capacitor.getPlatform() === 'ios') {
      // 1. Arrêter la boucle d'écoute de synchronisation de position
      if (this.stopSyncFn) this.stopSyncFn();
      
      // 2. Retirer tous les listeners pour éviter les fuites de mémoire
      if (this.stateListener) await this.stateListener.remove();
      if (this.errorListener) await this.errorListener.remove();
      if (this.readyListener) await this.readyListener.remove();
      
      // 3. Masquer et détruire complètement l'overlay natif
      await YoutubeOverlay.hide();
    }
  }
  
  // Optionnel: Vous pouvez contrôler le lecteur natif programmatiquement
  async playVideo() {
    await YoutubeOverlay.play();
  }
}
```

## API

Tous les appels à `YoutubeOverlay` retournent une `Promise<void>`. Sur les plateformes non prises en charge (Android/Web), ces méthodes se résolvent immédiatement sans rien faire, permettant à votre fonctionnalité iframe de repli de fonctionner fidèlement. Le plugin n'exécute de la logique native que sur iOS.

### `show(options: ShowOptions)`
Initialise et affiche l'Overlay YouTube natif au-dessus de votre élément HTML.
- **Parameters (`options`)**: 
  - `videoId` (string): L'identifiant de la vidéo YouTube (le texte après `?v=`).
  - `rect` (OverlayRect): Coordonnées `{ x, y, width, height }` de l'élément HTML (récupéré par `getBoundingClientRect()`).
  - `webViewScrollY` / `webViewScrollX` (number): Poids de défilement actuels de la fenêtre. Généralement `window.scrollY`.
  - `autoplay` (boolean): Essayer de lancer la lecture automatique. (Note: iOS nécessite d'associer `mute: true` pour lire automatiquement sans interaction de l'utilisateur).
  - `mute` (boolean): Démarrer le lecteur en sourdine.
  - `startSeconds` (number): L'instant (en secondes) où la vidéo démarre.
  - `showControls` (boolean): Afficher le panneau de commande YouTube de base. (Défaut : true).
  - `loop` (boolean): Boucler automatiquement la vidéo à la fin. (Défaut : false).
  - `cornerRadius` (number): Le rayon des bords de la vue native (ex: 12).
  - `backgroundColor` (string): La couleur hexadécimale de la vue en arrière-plan pendant le chargement du lecteur. (Défaut : "#000000").
- **Returns**: `Promise<void>` (Résolu quand le rendu de la Vue Native est effectué. Rejeté s'il manque des paramètres obligatoires comme `videoId` ou `rect`).

---
### `updateRect(options: UpdateRectOptions)`
Met à jour le positionnement et les dimensions de la vue native lors des événements de défilement (scroll) ou de redimensionnement (resize). L'outil d'assistance intégré `showAndSync` exécute cela automatiquement en continu à 60fps.
- **Parameters**: `rect` (les nouvelles coordonnées), `webViewScrollY`, `animated` (S'il faut appliquer une petite animation pour le déplacement temporel).
- **Returns**: `Promise<void>`.

---
### `hide()`
Cache et détruit l'intégralité de la Vue Native pour libérer la mémoire interne.
- Toute diffusion vidéo en cours sera impérativement arrêtée.
- **Returns**: `Promise<void>`.

---
### Contrôles de lecture (Playback Controls): `play()`, `pause()`, `mute()`, `unMute()`
Contrôles simplifiés pour gérer la diffusion une fois prête. Appelés sans aucun argument.
- **Returns**: `Promise<void>`.

---
### `seekTo(options: { seconds: number; allowSeekAhead?: boolean })`
Déplace le minuteur du lecteur vers le moment demandé de la vidéo.
- **Parameters**: `seconds` (Le moment à rejoindre, en secondes).
- **Returns**: `Promise<void>`.

---
### `setVolume(options: { volume: number })`
Modifier le volume principal de la diffusion.
- **Parameters**: `volume` (Une valeur entre 0 à 100).
- **Returns**: `Promise<void>`.

---
### Écouteurs d'événements (Event Listeners)
Écouter activement les événements déclenchés par le lecteur Youtube natif intégré.
**Method**: `addListener(eventName, callback): Promise<PluginListenerHandle>`

1. **Event `stateChange`**: Ligne déclenchée à l'occasion du changement de statut de la lecture encodée. Renvoie `event.state` qui donne les chaînes possibles : `'unstarted'`, `'ended'`, `'playing'`, `'paused'`, `'buffering'`, `'cued'`.
2. **Event `playerError`**: Ligne déclenchée si le lecteur YouTube intercepte une erreur majeure (ex: le lecteur n'a pas les droits pour lire ce lien vidéo restrictif). Renvoie par événement code : `event.code` et le diagnostic total lié `event.message`.
3. **Event `ready`**: Déclenche au plus tôt dès que l'API de base contenue par le iFrame iOS se certifie totalement finalisée quant à accepter vos requêtes à venir.

#### `removeAllListeners()`
Détruit en masse vos abonnements aux listeners inscrits en mémoire. Vous vous devez impérativement d'en faire bon usage dans la routine de nettoyage pour couper les fuites mémoire persistantes.

## Author

**Phat Vuong** (`phatvuong.sm@gmail.com`)

## License

MIT
