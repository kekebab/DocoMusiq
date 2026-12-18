# Tests de DocoMusiq

Deux types de tests :

- **Simulateur (automatique)** : les tests Swift Testing du dossier `DocoMusiqTests`. Codemagic les lance sur un simulateur d'iPhone à chaque envoi sur `main`. Ils vérifient la logique : import, sauvegarde, file de lecture, reprise.
- **iPhone réel (à la main)** : ce que le simulateur ne peut pas vérifier, comme l'écran verrouillé, la lecture longue en arrière-plan, les AirPods, les appels et le son lui-même.

## Préparation sur l'iPhone

1. Installer le dernier `.ipa` de Codemagic avec Sideloadly.
2. Mettre au moins trois fichiers audio dans l'app Fichiers. Plusieurs façons de faire :
   - les envoyer sur iCloud Drive depuis icloud.com ;
   - passer par OneDrive ;
   - se les envoyer par e-mail, puis choisir « Enregistrer dans Fichiers ».

   Les MP3 de test sont dans `DocoMusiqTests/Resources` : « Test A » et « Test B » durent 30 s, « Test longue durée » dure 10 min.
3. Activer le mode silencieux : la musique doit quand même s'entendre.

Pour chaque test, noter le résultat : OK, ou KO avec ce qui s'est passé.

## Les 12 tests obligatoires

### 1. Importer un fichier MP3
- **Simulateur :**
  - `LibraryTests` : `importCopiesFilesAndReadsTags`, `rejectsInvalidAudio` ;
  - `TrackMetadataTests` : `readsTagsAndArtwork`.
- **iPhone :** Bibliothèque, bouton +, « Depuis Fichiers », puis choisir les trois MP3.
- **Attendu :**
  - une barre « x sur 3 » pendant l'import ;
  - puis trois morceaux avec titre, « Artiste · Album » et pochette.
- **Résultat iPhone :**

### 2. Lire le fichier
- **Simulateur :** chargement du fichier vérifié (`PlayerSessionTests`). Le son lui-même ne peut pas être vérifié sur Codemagic.
- **iPhone :** toucher « Test A ».
- **Attendu :**
  - le son sort, même en mode silencieux ;
  - le mini-lecteur affiche le titre ;
  - la barre de progression avance.
- **Résultat iPhone :**

### 3 et 4. Verrouiller l'iPhone pendant la lecture, la musique continue
- **Simulateur :** non.
- **iPhone :** lancer « Test longue durée », puis appuyer sur le bouton latéral.
- **Attendu :**
  - la musique continue ;
  - l'écran verrouillé affiche titre, artiste, pochette et progression.
- **Résultat iPhone :**

### 5 et 6. Écran éteint plusieurs minutes, la musique continue
- **Simulateur :** non.
- **iPhone :** écran éteint, attendre 5 minutes sans toucher l'iPhone.
- **Attendu :** toujours en lecture au bout de 5 minutes.
- **Variante :** toucher « Test A » dans la Bibliothèque, puis verrouiller. À la fin des 30 s, « Test B » doit démarrer seul.
- **Résultat iPhone :**

### 7. Commandes de l'écran verrouillé
- **Simulateur :** non.
- **iPhone :** sur l'écran verrouillé, puis dans le Centre de contrôle, essayer :
  - pause, puis lecture ;
  - suivant, puis précédent ;
  - glisser la barre de progression.
- **Attendu :**
  - chaque action agit tout de suite ;
  - le temps affiché reste juste ;
  - en rouvrant l'app, le lecteur montre le même état.
- **Résultat iPhone :**

### 8. Commandes des AirPods (si disponibles)
- **Simulateur :** non.
- **iPhone :**
  - une pression sur la tige : lecture ou pause ;
  - deux pressions : suivant ;
  - trois pressions : précédent ;
  - puis ranger les AirPods dans le boîtier pendant la lecture.
- **Attendu :**
  - chaque geste agit ;
  - quand les AirPods se déconnectent, la musique se met en pause au lieu de passer sur le haut-parleur.
- **Résultat iPhone :**

### 9. Passer d'une app à une autre
- **Simulateur :** non.
- **iPhone :** pendant la lecture, ouvrir Safari puis Messages, puis revenir dans DocoMusiq.
- **Attendu :**
  - la musique ne s'arrête pas ;
  - au retour, le bon morceau et la bonne position sont affichés.
  - Lancer une vidéo dans une autre app arrête DocoMusiq : c'est normal. Le bouton lecture relance la musique.
- **Résultat iPhone :**

### 10. Interruptions audio
- **Simulateur :** non.
- **iPhone :** pendant la lecture, essayer chacune de ces interruptions :
  - recevoir un appel (par exemple un FaceTime audio depuis un autre appareil), décrocher puis raccrocher ;
  - déclencher un minuteur de l'app Horloge ;
  - parler à Siri.
- **Attendu :**
  - pause pendant l'interruption ;
  - reprise automatique ensuite quand iOS l'autorise, sinon le bouton lecture suffit ;
  - jamais de reprise si la musique était en pause avant.
- **Résultat iPhone :**

### 11. Passer à la musique suivante
- **Simulateur :**
  - `PlaybackQueueTests` : ordre, fin de file, répétition, aléatoire ;
  - `PlayerSessionTests` : `nextWhilePaused`.
- **iPhone :** bouton suivant dans l'app, puis sur l'écran verrouillé, puis fin naturelle d'un morceau de 30 s.
- **Attendu :**
  - le morceau suivant démarre tout de suite ;
  - en fin de file sans répétition, la lecture s'arrête sur le premier morceau.
- **Résultat iPhone :**

### 12. Lecture après relance de l'app
- **Simulateur :**
  - `PlayerSessionTests` : `restoresLastSession` ;
  - `LibraryTests` : `persistsAcrossLaunches`.
- **iPhone :**
  - lire « Test longue durée » jusqu'à 5:00 environ, puis mettre en pause ;
  - fermer l'app depuis le sélecteur d'apps (balayer vers le haut) ;
  - relancer l'app.
- **Attendu :**
  - bibliothèque et playlists intactes ;
  - même morceau, vers 5:00, en pause ;
  - le bouton lecture reprend à cet endroit.
- **Variante :** fermer l'app pendant la lecture, après au moins 10 s. La reprise se fait à 10 s près.
- **Résultat iPhone :**

## Autres vérifications

- **Import depuis un lien :**
  - simulateur : `LinkImporterTests`, avec un faux serveur (aucun accès réseau) ;
  - iPhone : bouton +, « Depuis un lien », puis coller un lien direct vers un MP3. Par exemple sur archive.org, rester appuyé sur le lien « MP3 » d'un morceau, puis « Copier le lien ». « Aperçu » affiche le nom, le format et la taille ; après « Télécharger », le morceau apparaît dans la Bibliothèque, puis il doit se lire en mode Avion : le fichier est bien stocké sur l'iPhone ;
  - coller un lien vers une page web : l'aperçu affiche « Aperçu impossible » et rien n'est ajouté.
- **Playlists :**
  - créer, renommer, ajouter des morceaux, les réordonner (bouton Modifier), en retirer ;
  - « Lire » lance la playlist dans l'ordre.
- **Tri :**
  - simulateur : `SortingTests` ;
  - iPhone : dans la Bibliothèque, bouton ⇅, essayer Titre, Artiste, Album et Date d'ajout ; toucher un morceau : la lecture suit l'ordre affiché ;
  - dans Playlists, bouton ⇅ : Nom et Date de création ;
  - fermer puis rouvrir l'app : le tri choisi est gardé.
- **Suppression :**
  - balayer un morceau vers la gauche dans la Bibliothèque, puis confirmer : il disparaît aussi des playlists ;
  - supprimer le morceau en cours : la lecture s'arrête.
- **Image de fond :**
  - simulateur : `AppBackgroundTests` ;
  - iPhone : onglet Réglages de DocoMusiq, « Choisir une image de fond », puis une photo : elle s'affiche derrière la Bibliothèque, les playlists et les réglages. iOS ne demande pas l'accès aux photos ;
  - essayer une photo très claire et une très sombre, en mode clair et en mode sombre : les titres, les boutons, les lignes et la barre d'onglets restent lisibles ; la Bibliothèque défile sans saccade ;
  - « Régler la taille et la position » : pincer, glisser, bouger le curseur, puis « Enregistrer » : le fond des listes est exactement celui de l'écran de réglage, aussi après avoir tourné l'iPhone. L'image remplit toujours l'écran. « Annuler » ne change rien ;
  - fermer puis rouvrir l'app : l'image et son réglage sont gardés. Choisir une autre image remet le réglage à zéro ;
  - « Retirer l'image de fond » : l'app reprend son apparence d'origine.
- **Sauvegarde iCloud :** dans Réglages, toucher votre nom, puis iCloud, puis Gérer le stockage, puis Sauvegardes, puis cet iPhone. DocoMusiq doit peser presque rien, même avec de la musique importée.
- **Apparence :** essayer en mode clair et en mode sombre. Avec un très grand texte (Réglages, Accessibilité, Affichage et taille du texte), rien ne doit être coupé ni illisible.
