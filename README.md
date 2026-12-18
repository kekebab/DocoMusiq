# DocoMusiq

Lecteur de musique pour iPhone, écrit en SwiftUI. Il importe vos morceaux depuis l'app Fichiers ou un lien audio direct, et les lit hors ligne.

![iOS 17+](https://img.shields.io/badge/iOS-17%2B-black)
![Swift 6](https://img.shields.io/badge/Swift-6-orange)
[![Licence MIT](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)

> [!WARNING]
> Ce dépôt est la version publique de DocoMusiq, un projet personnel encore en développement. L'app ne fonctionne pas encore très bien : attendez-vous à des bugs, et [signalez-les](#contribution) si vous en trouvez.
>
> Il existe aussi un dépôt privé. Pour y avoir accès, envoyez-moi un message ou demandez-le simplement dans une [issue](https://github.com/kekebab/DocoMusiq/issues).

## Fonctionnalités

- **Import** de fichiers MP3, WAV, M4A, AAC et FLAC, depuis l'app Fichiers ou un lien direct, avec aperçu avant téléchargement.
- **Bibliothèque** : recherche et tri par titre, artiste, album ou date d'ajout.
- **Playlists** : création, renommage, réorganisation et tri.
- **Lecture** en arrière-plan, aléatoire ou en répétition, avec reprise au dernier morceau après relance.
- **Commandes** depuis l'écran verrouillé, le Centre de contrôle, un casque ou des AirPods.
- **Image de fond** au choix, avec réglage de la taille et de la position.

## Installation

Prérequis : un iPhone sous iOS 17 ou plus récent.

### Sans Mac, avec Codemagic

1. Créez un fork de ce dépôt et connectez-le à [Codemagic](https://codemagic.io).
2. Faites un push sur `main`. Le workflow `ios-unsigned` lance les tests et produit `DocoMusiq.ipa`, non signé.
3. Téléchargez ce fichier depuis Codemagic et installez-le sur l'iPhone avec [Sideloadly](https://sideloadly.io).

### Avec un Mac

Il faut [Homebrew](https://brew.sh) et une version de Xcode avec Swift 6.2 ou plus récent.

```bash
git clone https://github.com/kekebab/DocoMusiq.git
cd DocoMusiq
brew install xcodegen
xcodegen generate
open DocoMusiq.xcodeproj
```

Dans Xcode, choisissez votre équipe de signature, puis lancez l'app sur l'iPhone. Le projet n'a aucune dépendance externe.

## Configuration

L'app n'utilise ni variable d'environnement ni clé d'API.

| Fichier | Rôle |
| --- | --- |
| [`project.yml`](project.yml) | Définition du projet Xcode : version d'iOS, identifiant de l'app |
| [`codemagic.yaml`](codemagic.yaml) | Tests et construction du `.ipa` à chaque push sur `main` |

Le projet Xcode n'est pas versionné : relancez `xcodegen generate` après chaque modification de `project.yml` ou ajout de fichier. Pour ne pas resélectionner votre équipe à chaque fois, décommentez cette ligne de `project.yml` avec votre Team ID :

```yaml
DEVELOPMENT_TEAM: ABCDE12345
```

## Utilisation

- **Importer des fichiers** : Bibliothèque > **+** > **Depuis Fichiers**.
- **Importer un lien** : Bibliothèque > **+** > **Depuis un lien**, collez le lien, puis **Aperçu** et **Télécharger**.
- **Changer le fond** : Réglages > **Choisir une image de fond**.

Le lien doit commencer par `https://` et mener directement au fichier audio, par exemple `https://exemple.com/morceau.mp3`. Les pages web sont refusées. N'importez que des fichiers que vous avez le droit de copier.

La musique et les playlists restent sur l'iPhone et sont exclues de ses sauvegardes : gardez vos fichiers d'origine.

## Structure du projet

```text
DocoMusiq/
├── App/             Point d'entrée
├── Library/         Morceaux, playlists, imports et tri
├── Persistence/     Enregistrement des données sur l'iPhone
├── Playback/        Moteur audio et file de lecture
├── Resources/       Info.plist
├── SystemControls/  Écran verrouillé et Centre de contrôle
└── Views/           Interface SwiftUI
DocoMusiqTests/      Tests unitaires et sons de test
```

## Tests

Les tests unitaires tournent sur Codemagic à chaque push sur `main`. Pour les lancer sur un Mac, après `xcodegen generate`, cherchez l'identifiant d'un simulateur d'iPhone :

```bash
xcrun simctl list devices available
```

Puis remplacez `<UDID>` par cet identifiant :

```bash
xcodebuild test -project DocoMusiq.xcodeproj -scheme DocoMusiq -destination "id=<UDID>"
```

Ce que le simulateur ne peut pas vérifier (écran verrouillé, AirPods, appels) se teste à la main sur un iPhone, avec la grille de [TESTS.md](TESTS.md).

## Contribution

Pour signaler un problème ou proposer une modification, ouvrez une issue ou une pull request sur GitHub.

Codemagic ne teste que les push sur `main`, pas les pull requests : lancez d'abord les tests sur un Mac ou sur le `main` de votre fork.

## Licence

[MIT](LICENSE)
