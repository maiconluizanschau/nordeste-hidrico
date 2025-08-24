
# Plataforma de Dados — Nordeste Hídrico

Projeto para integrar dados de chuva, açudes e impacto agrícola no Nordeste.

## Estrutura

- `etl/` → scripts de ingestão (Python)
- `dwh/` → modelos SQL (Postgres)
- `dashboards/` → exemplos de queries e painéis
- `metabase_seed/` → seed automático de dashboard/cards

## Como rodar localmente

1. Crie ambiente Python 3.10+ e instale deps:
```bash
pip install -r requirements.txt
```

2. Suba Postgres (docker-compose incluso):
```bash
docker-compose up -d
```

3. Rode ingestão:
```bash
python etl/inmet_pipeline.py
python etl/ana_pipeline.py
```

4. Veja tabelas no Postgres (db `dwh`).

5. Configure Metabase apontando para o Postgres.

---

## Seed do Metabase

Para criar cards e dashboard automaticamente:

```bash
cd metabase_seed
chmod +x metabase_seed.sh
METABASE_URL=http://localhost:3000 METABASE_EMAIL=seu-email@local METABASE_PASSWORD=sua-senha DB_ID=2 ./metabase_seed.sh
```

Isso irá criar 4 cards (chuva, reservatórios, seca, agricultura) e o dashboard
**“Hídrico Nordeste — Visão Geral”**.


---
## Seed do Metabase (cards + dashboard)
Requisitos: `curl` e `jq` instalados.

```bash
cd metabase_seed
chmod +x metabase_seed.sh
METABASE_URL=http://localhost:3000 METABASE_EMAIL=seu-email@local METABASE_PASSWORD=sua-senha DB_ID=2 ./metabase_seed.sh
```
> **DB_ID**: o ID do Postgres dwh no Metabase (Admin → Databases).


---
## Passo a passo (tudo local)

### 1) Subir infraestrutura
```bash
docker compose up -d
```

### 2) Ambiente Python
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -U pip
pip install -r requirements.txt
cp .env.example .env
```

### 3) Rodar pipelines
```bash
python -m hydro_platform.flows.flow_inmet --uf PE --days 30
python -m hydro_platform.flows.flow_inmet --uf CE --days 30
python -m hydro_platform.flows.flow_inmet --uf RN --days 30

python -m hydro_platform.flows.flow_sidra_pam --produto milho
python -m hydro_platform.flows.flow_sidra_pam --produto feijao
python -m hydro_platform.flows.flow_sidra_pam --produto mandioca

python -m hydro_platform.flows.flow_monitor_secas
```

### 4) Criar tabelas e views
```bash
python -m hydro_platform.models.create_tables
python -m hydro_platform.models.materialize_views
```

### 5) Metabase (seed automático)
```bash
cd metabase_seed
chmod +x metabase_seed.sh
METABASE_URL=http://localhost:3000 METABASE_EMAIL=SEU_EMAIL METABASE_PASSWORD=SUA_SENHA DB_ID=ID_DO_POSTGRES_NO_METABASE ./metabase_seed.sh
```

### 6) Atalho (script único)
```bash
./scripts/run_all.sh
```
> Ele sobe o Docker, prepara o Python, roda os fluxos e cria as views. Depois basta fazer o seed do Metabase.


### Instalar o pacote (corrige `ModuleNotFoundError`)
> Requer Python 3.9+ (recomendado 3.10/3.11). Seu log mostra 3.8.9 — atualize a versão do Python do seu venv.

```bash
# no diretório do projeto
python -m pip install -e .
```

Agora você pode executar:
```bash
# via módulo (flows diretos)
python -m hydro_platform.flows.flow_inmet --uf PE --days 30
python -m hydro_platform.flows.flow_sidra_pam --produto milho
python -m hydro_platform.flows.flow_monitor_secas

# ou via CLI agregada
python -m hydro_platform.cli inmet --uf PE --days 30
python -m hydro_platform.cli sidra --produto feijao
python -m hydro_platform.cli secas --year 2024 --month 7
```

Se preferir não instalar, use `PYTHONPATH` (Linux/macOS):
```bash
export PYTHONPATH=$(pwd)/src
python -m hydro_platform.flows.flow_inmet --uf PE --days 30
```

No Windows (PowerShell):
```powershell
$env:PYTHONPATH = (Get-Location).Path + "\src"
python -m hydro_platform.flows.flow_inmet --uf PE --days 30
```
