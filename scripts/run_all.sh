
#!/usr/bin/env bash
set -euo pipefail

echo "==> Subindo infraestrutura (Docker)..."
docker compose up -d

echo "==> Preparando ambiente Python (.venv) e instalando deps..."
python3 -m venv .venv
source .venv/bin/activate
pip install -U pip
pip install -r requirements.txt

echo "==> Preparando .env (se não existir)..."
cp -n .env.example .env || true

echo "==> Rodando fluxos (INMET, SIDRA, Monitor de Secas)..."
python -m hydro_platform.flows.flow_inmet --uf PE --days 30
python -m hydro_platform.flows.flow_inmet --uf CE --days 30
python -m hydro_platform.flows.flow_inmet --uf RN --days 30
python -m hydro_platform.flows.flow_sidra_pam --produto milho
python -m hydro_platform.flows.flow_sidra_pam --produto feijao
python -m hydro_platform.flows.flow_sidra_pam --produto mandioca
python -m hydro_platform.flows.flow_monitor_secas

echo "==> Criando tabelas e views no DW..."
python -m hydro_platform.models.create_tables
python -m hydro_platform.models.materialize_views

cat <<'MSG'

============================================================
Tudo pronto! Agora:
1) Abra o Metabase: http://localhost:3000
2) Cadastre um usuário e adicione o Postgres "dwh" (host: localhost, user: postgres, senha: postgres).
3) Rode o seed do dashboard:
   cd metabase_seed
   chmod +x metabase_seed.sh
   METABASE_URL=http://localhost:3000 \
   METABASE_EMAIL=SEU_EMAIL \
   METABASE_PASSWORD=SUA_SENHA \
   DB_ID=ID_DO_POSTGRES_NO_METABASE \
   ./metabase_seed.sh
4) Veja o dashboard "Hídrico Nordeste — Visão Geral".
============================================================
MSG
