# Inventaire

Application Flutter en français pour gérer le stock d'une droguerie sur une tablette Android, entièrement hors ligne. Le catalogue, les archives, le seuil d’alerte et l’historique sont conservés sur l’appareil.

## Utilisation

- **Produits** permet de créer une fiche et d’y associer un code-barres. Appuyer sur l’illustration pour la changer. Une catégorie saisie dans une fiche devient disponible dans les autres fiches.
- Les boutons **−** et **+** ajustent une unité. Appuyer sur le nombre pour saisir un total ou ajuster par dix.
- **Scanner** ouvre la quantité d'un produit connu. Pour un code inconnu, la fiche est préremplie (nom, marque, catégorie) avec le catalogue embarqué, sans Internet. Le lecteur revient après chaque article, jusqu'au bouton retour. La saisie au clavier reste disponible.
- Tous les prix sont hors taxes (HT). Le prix de vente est facultatif.
- Un produit du stock visé par un rappel officiel RappelConso est signalé dans sa fiche et dans **Alertes**. Seuls certains lots peuvent être concernés.
- La valeur du stock utilise les prix d’achat HT. Les archives sont exclues des totaux. Un produit à zéro est en rupture. De 1 jusqu’au seuil inclus, le stock est faible. Le seuil initial est de 5.
- L’historique affiche les 500 mouvements les plus récents. La sauvegarde inclut tous les mouvements.

## Inventaire PDF

Dans **Import et export**, **Inventaire PDF** produit un document A4 : produits groupés par rayon, code-barres, quantité, prix d'achat unitaire HT, valeur HT, sous-totaux, récapitulatif, total et zone de signature. Le fichier peut être enregistré ou imprimé. Le nom « Saint Roch Décoration » est affiché par défaut. L'adresse et le SIRET se renseignent dans **Paramètres**, **Mon commerce**. Les quantités sont celles du moment de l'export, quelle que soit la date choisie.

## Sauvegarde

Dans **Import et export**, choisir **Créer une sauvegarde** et conserver le JSON sur un autre support local. Pour changer de tablette, transférer ce fichier puis choisir **Restaurer une sauvegarde**. La restauration remplace les fiches et l’historique après confirmation. Le CSV est destiné aux tableurs. Importer la colonne code-barres comme texte pour conserver les zéros initiaux.

La désinstallation et l’effacement des données Android peuvent supprimer la base locale. La version GitHub d’origine gardait ses données en mémoire uniquement. Recopier tout stock encore à l’écran dans cette version avant de la fermer. L’APK conserve l’identifiant Android du dépôt et utilise la clé de développement locale. Une mise à jour par-dessus une installation existante nécessite la même signature.

## Développement

Version testée avec Flutter 3.41.2, Dart 3.11, JDK 17, Android SDK 36 et Gradle 8.14. Sélectionner un JDK 17 pour Gradle si Android Studio utilise Java 25. Android 7.0 (API 24) minimum.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

La version Android commence avec un inventaire vide. Le modèle de lecture des codes est embarqué. Le manifeste de la version release retire la permission Internet.

## Aperçu local

```sh
flutter build web --release --no-web-resources-cdn --dart-define=DEMO=true
python -m http.server 8731 --bind 127.0.0.1 --directory build/web
```

Ouvrir [l’aperçu téléphone et tablette](http://127.0.0.1:8731/apercu.html#telephone). Les trois formats présentent la même app Flutter. Les 21 exemples ne sont créés qu’à la première ouverture de la base de démo. Les essais sont enregistrés dans IndexedDB pour cette adresse et ce profil de navigateur. Éviter les modifications simultanées depuis plusieurs onglets. Pour un inventaire web vide, recompiler sans le paramètre DEMO.

## Catalogue hors ligne

Le dossier `assets/catalogue` contient environ 1,59 million de références de droguerie et 3 400 rappels de produits non alimentaires, en blocs compressés triés par code-barres. Les données sont figées à la date de construction. Pour les actualiser, télécharger les sources listées en tête de `tool/build_catalogue.py` dans un dossier, puis recompiler l'application :

```sh
pip install duckdb
python tool/build_catalogue.py DOSSIER
```

| Source | Contenu | Licence |
| --- | --- | --- |
| [Nudger](https://nudger.fr/opendata/gtin) | Noms et marques par code-barres | ODbL |
| [Open Products Facts](https://world.openproductsfacts.org) | Entretien, articles du quotidien | ODbL |
| [Open Beauty Facts](https://world.openbeautyfacts.org) | Hygiène et beauté | ODbL |
| [EU Ecolabel](https://data.europa.eu/data/datasets/eu-ecolabel-products) | Produits certifiés | CC BY 4.0 |
| [RappelConso](https://www.data.gouv.fr/datasets/rappelconso-v2-produits-tries-par-gtin) | Rappels officiels | Licence Ouverte 2.0 |

La base `assets/catalogue` dérivée de ces sources reste sous licence ODbL. Les photos ne sont pas incluses, car elles nécessitent Internet.

## Ressources locales

La police Inter et les glyphes Lucide utilisés sont dans le dossier `assets` avec leurs licences. Le lecteur web utilise la bibliothèque ZXing JS 0.21.3 et sa licence dans `web/vendor`. Les illustrations des produits sont dessinées par Flutter.
