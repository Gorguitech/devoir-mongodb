#!/bin/bash
# Import : une collection par CSV, champs d'origine conservés.
# À lancer depuis devoir-mongodb/. Serveur = conteneur Docker.
set -a; source .env; set +a
C=${MONGO_CONTAINER:-mongo-olist}
DB=${DB_NAME:-olist_db}

docker exec $C mkdir -p /tmp/data
docker cp data/. $C:/tmp/data/

imp () {  # $1 = collection, $2 = fichier
  echo "=== $1 ==="
  docker exec $C mongoimport --db $DB --collection "$1" --drop \
    --type csv --headerline --file "/tmp/data/$2"
}

imp orders                olist_orders_dataset.csv
imp order_items           olist_order_items_dataset.csv
imp customers             olist_customers_dataset.csv
imp products              olist_products_dataset.csv
imp sellers               olist_sellers_dataset.csv
imp reviews               olist_order_reviews_dataset.csv
imp payments              olist_order_payments_dataset.csv
imp category_translation  product_category_name_translation.csv
imp geolocation           olist_geolocation_dataset.csv