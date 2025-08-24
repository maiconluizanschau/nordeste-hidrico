
#!/usr/bin/env bash
set -euo pipefail

# Uso:
# METABASE_URL=http://localhost:3000 \
# METABASE_EMAIL=admin@local \
# METABASE_PASSWORD=senha \
# DB_ID=2 \
# ./metabase_seed.sh
#
# DB_ID é o ID do banco Postgres configurado no Metabase (veja em Admin > Databases).

: "${METABASE_URL:?Defina METABASE_URL}"
: "${METABASE_EMAIL:?Defina METABASE_EMAIL}"
: "${METABASE_PASSWORD:?Defina METABASE_PASSWORD}"
: "${DB_ID:?Defina DB_ID (id do Postgres no Metabase)}"

PAYLOAD_FILE="${1:-metabase_payload.json}"
if [ ! -f "$PAYLOAD_FILE" ]; then
  echo "Arquivo $PAYLOAD_FILE não encontrado"; exit 1
fi

# Login
SESSION=$(curl -s -X POST "$METABASE_URL/api/session" \
  -H 'Content-Type: application/json' \
  -d "{\"username\":\"$METABASE_EMAIL\",\"password\":\"$METABASE_PASSWORD\"}" \
  | jq -r '.id')
if [ "$SESSION" = "null" ] || [ -z "$SESSION" ] ; then
  echo "Falha ao autenticar no Metabase"; exit 1
fi

# Cria cards
CARD_IDS=()
LEN=$(jq '.cards | length' "$PAYLOAD_FILE")
for ((i=0; i<LEN; i++)); do
  NAME=$(jq -r ".cards[$i].name" "$PAYLOAD_FILE")
  DESC=$(jq -r ".cards[$i].description" "$PAYLOAD_FILE")
  SQL=$(jq -r ".cards[$i].query" "$PAYLOAD_FILE")
  DISPLAY=$(jq -r ".cards[$i].display" "$PAYLOAD_FILE")

  BODY=$(jq -n --arg name "$NAME" --arg desc "$DESC" --arg sql "$SQL" --argjson db_id "$DB_ID" --arg display "$DISPLAY" '{
    "name": $name,
    "description": $desc,
    "dataset_query": {
      "type": "native",
      "native": {"query": $sql},
      "database": $db_id
    },
    "display": $display,
    "visualization_settings": {}
  }')

  CID=$(curl -s -X POST "$METABASE_URL/api/card" \
    -H "X-Metabase-Session: $SESSION" \
    -H 'Content-Type: application/json' \
    -d "$BODY" | jq -r '.id')
  if [ "$CID" = "null" ] || [ -z "$CID" ]; then
    echo "Falha ao criar card $NAME"; exit 1
  fi
  echo "Card criado: $NAME (id=$CID)"
  CARD_IDS+=("$CID")
done

# Cria dashboard
DASH_NAME=$(jq -r '.dashboard.name' "$PAYLOAD_FILE")
DASH_DESC=$(jq -r '.dashboard.description' "$PAYLOAD_FILE")
DASH_ID=$(curl -s -X POST "$METABASE_URL/api/dashboard" \
  -H "X-Metabase-Session: $SESSION" \
  -H 'Content-Type: application/json' \
  -d "{\"name\":\"$DASH_NAME\",\"description\":\"$DASH_DESC\"}" | jq -r '.id')
if [ "$DASH_ID" = "null" ] || [ -z "$DASH_ID" ]; then
  echo "Falha ao criar dashboard"; exit 1
fi
echo "Dashboard criado: $DASH_NAME (id=$DASH_ID)"

# Adiciona cards no dashboard conforme layout
LAYOUT_LEN=$(jq '.dashboard.layout | length' "$PAYLOAD_FILE")
for ((i=0; i<LAYOUT_LEN; i++)); do
  CARD_INDEX=$(jq -r ".dashboard.layout[$i].card_index" "$PAYLOAD_FILE")
  CID="${CARD_IDS[$CARD_INDEX]}"
  COL=$(jq -r ".dashboard.layout[$i].col" "$PAYLOAD_FILE")
  ROW=$(jq -r ".dashboard.layout[$i].row" "$PAYLOAD_FILE")
  SX=$(jq -r ".dashboard.layout[$i].size_x" "$PAYLOAD_FILE")
  SY=$(jq -r ".dashboard.layout[$i].size_y" "$PAYLOAD_FILE")

  ADD_BODY=$(jq -n --argjson cardId "$CID" --argjson col "$COL" --argjson row "$ROW" --argjson size_x "$SX" --argjson size_y "$SY" '{
    "cardId": $cardId,
    "row": $row,
    "col": $col,
    "sizeX": $size_x,
    "sizeY": $size_y,
    "parameter_mappings": []
  }')

  curl -s -X POST "$METABASE_URL/api/dashboard/$DASH_ID/cards" \
    -H "X-Metabase-Session: $SESSION" \
    -H 'Content-Type: application/json' \
    -d "$ADD_BODY" >/dev/null
  echo "Card $CID adicionado ao dashboard (col=$COL,row=$ROW,$SXx$SY)"
done

echo "Seed concluído com sucesso! Abra o Metabase e veja o dashboard: $DASH_NAME"
