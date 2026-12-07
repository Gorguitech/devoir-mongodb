# Devoir MongoDB - Olist

Master 2 SI, UADB. Travail individuel. Enseignant : Dr Diadié Sow.

Le devoir est réalisé avec MongoDB 8.0 dans un conteneur Docker, sans authentification, accessible uniquement sur `127.0.0.1:27017`. Les mesures `explain()` de la Partie 6 viennent de cette instance locale et varient d'une exécution à l'autre.

## Contenu du projet

- `devoir_olist.ipynb` : notebook contenant tout le travail (Parties 0 à 6), avec code, résultats et interprétations.
- `docker-compose.yml` : lancement du serveur MongoDB 8.0 accessible uniquement sur `127.0.0.1:27017`.
- `scripts/01_import.sh` : import reproductible des neuf CSV dans `olist_db`.
- `requirements.txt` : dépendances Python du notebook.
- `Devoir_maison_MongoDB.pdf` : sujet du devoir.
- `rapport_devoir_mongodb.pdf` : rapport final des résultats.
- `.env.example` : modèle du fichier `.env` (variables de connexion).
- `data/` : dossier où placer les CSV (non remis, voir l'étape 2).

## Prérequis

- macOS avec Docker Desktop (commande `docker compose`)
- Python 3 (version utilisée : à indiquer avec `python3 --version`)
- VS Code avec l'extension Python/Jupyter, ou JupyterLab

## Démarrage complet depuis zéro

### 1. Récupérer le projet

```bash
git clone https://github.com/Gorguitech/devoir-mongodb.git
cd devoir-mongodb
```

### 2. Récupérer les données (dossier `data/`)

Les CSV ne sont pas dans le dépôt (ils pèsent plus de 100 Mo et le sujet demande de ne pas les remettre). Ils s'obtiennent ainsi :

- les fichiers fournis avec le devoir, ou
- le jeu public **Brazilian E-Commerce Public Dataset by Olist** sur Kaggle : <https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce> (bouton *Download*, puis décompresser l'archive).

Placer les **9 fichiers CSV** directement dans `data/` :

```
data/
├── olist_customers_dataset.csv
├── olist_geolocation_dataset.csv
├── olist_order_items_dataset.csv
├── olist_order_payments_dataset.csv
├── olist_order_reviews_dataset.csv
├── olist_orders_dataset.csv
├── olist_products_dataset.csv
├── olist_sellers_dataset.csv
└── product_category_name_translation.csv
```

### 3. Créer l'environnement virtuel Python

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
python -m ipykernel install --user --name devoir-mongodb --display-name "Python (.venv)"
```

Si l'environnement existe déjà, il suffit de l'activer avec `source .venv/bin/activate` (et `deactivate` pour le quitter).

### 4. Créer le fichier `.env`

Copier le modèle fourni, sans rien modifier (aucun mot de passe n'est nécessaire) :

```bash
cp .env.example .env
```

Contenu de `.env.example` :

```dotenv
MONGO_CONTAINER=mongo-olist
MONGO_PORT=27017
DB_NAME=olist_db
MONGODB_URI=mongodb://localhost:27017
```

Le fichier `.env` est ignoré par Git ; seul `.env.example` est dans le dépôt.

### 5. Démarrer MongoDB avec Docker

```bash
docker compose down
docker compose up -d
docker compose ps
```

Le conteneur doit être dans l'état `Up`. Vérifier la connexion :

```bash
docker exec mongo-olist mongosh --quiet \
  --eval 'print("MongoDB:", db.version())'
```

### 6. Importer les neuf fichiers CSV

Cette étape est exécutée automatiquement par le notebook (Partie 1). Elle peut aussi être lancée à la main depuis la racine du projet :

```bash
chmod +x scripts/01_import.sh
./scripts/01_import.sh
docker exec mongo-olist mongosh olist_db --quiet \
  --eval 'print(db.listCollectionNames().sort())'
```

Le script copie les CSV dans le conteneur (`docker cp`), puis lance `mongoimport --type csv --headerline --drop`, une fois par fichier. Les champs d'origine sont conservés et aucun fichier n'est fusionné.

| Fichier CSV | Collection |
|---|---|
| olist_orders_dataset.csv | orders |
| olist_order_items_dataset.csv | order_items |
| olist_customers_dataset.csv | customers |
| olist_products_dataset.csv | products |
| olist_sellers_dataset.csv | sellers |
| olist_order_reviews_dataset.csv | reviews |
| olist_order_payments_dataset.csv | payments |
| product_category_name_translation.csv | category_translation |
| olist_geolocation_dataset.csv | geolocation |

Aucune exclusion : les neuf fichiers sont importés, sans ligne rejetée. Les CSV ne doivent pas être remis avec le devoir.

## Conversion des types

Après l'import, les champs temporels sont des chaînes. Le notebook (Partie 1, section 1.4) applique une mise à jour par collection (`update_many` avec un pipeline `$set`).

| Collection | Champs | Type cible | Outil |
|---|---|---|---|
| orders | order_purchase_timestamp, order_approved_at, order_delivered_carrier_date, order_delivered_customer_date, order_estimated_delivery_date | Date | `$dateFromString` |
| order_items | shipping_limit_date | Date | `$dateFromString` |
| order_items | price, freight_value | double | `$convert` |
| order_items | order_item_id | int | `$convert` |
| payments | payment_value | double | `$convert` |
| payments | payment_sequential, payment_installments | int | `$convert` |
| reviews | review_creation_date, review_answer_timestamp | Date | `$dateFromString` |
| reviews | review_score | int | `$convert` |

- Format des dates : `%Y-%m-%d %H:%M:%S`.
- Valeurs vides ou invalides : transformées en `null` (`onError` et `onNull`). Valeurs `null` observées : 160 pour `order_approved_at`, 1 783 pour `order_delivered_carrier_date` et 2 965 pour `order_delivered_customer_date`, ce qui correspond aux commandes non livrées ou non terminées.
- Les dates ne sont converties que si le champ est encore une chaîne : la cellule est rejouable.
- Les champs non utilisés par les analyses (produits, clients, vendeurs, géolocalisation) ne sont pas convertis.
- `price` et `payment_value` sont déjà de type `double` après l'import ; la conversion garantit un type unique.
- L'option `--drop` de l'import remet les types d'origine : après un nouvel import, il faut relancer les conversions.

Les types BSON sont vérifiés avant et après conversion, puis sur trois documents.

## Exécution du notebook

Ouvrir `devoir_olist.ipynb` dans VS Code depuis la racine du projet, sélectionner le noyau **Python (.venv)**, puis exécuter toutes les cellules dans l'ordre, de la Partie 0 à la Partie 6.

Pour utiliser JupyterLab :

```bash
source .venv/bin/activate
jupyter lab
```

Pour vérifier PyMongo et la connexion :

```bash
.venv/bin/python -c "
import os
from dotenv import load_dotenv
from pymongo import MongoClient
load_dotenv('.env')
client = MongoClient(os.environ['MONGODB_URI'])
print(client.admin.command('ping'))
"
```

## Résultats matérialisés

La Partie 5 crée la collection `seller_monthly_stats` avec `$merge`, à raison d'un document par couple `(seller_id, mois)`. Pour contrôler les index et cette collection :

```bash
docker exec -it mongo-olist mongosh olist_db
```

```javascript
db.orders.getIndexes()
db.reviews.getIndexes()
db.seller_monthly_stats.findOne()
```

## Remarques

- Le chiffre d'affaires désigne la somme de `price`, hors `freight_value`.
- Les analyses de chiffre d'affaires sont limitées aux commandes `order_status = "delivered"`.
- Les commandes avec plusieurs lignes ou plusieurs avis sont dédupliquées avant les agrégations mensuelles ou d'avis.
- Les clients sont identifiés par `customer_unique_id` pour l'analyse des clients récurrents.