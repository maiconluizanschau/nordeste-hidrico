
SHELL := /bin/bash

.PHONY: up down logs venv install env flows dwh seed all clean

up:
	docker compose up -d

down:
	docker compose down

logs:
	docker compose logs -f --tail=200

venv:
	python3 -m venv .venv

install: venv
	. .venv/bin/activate && pip install -U pip && pip install -r requirements.txt

env:
	@cp -n .env.example .env || true
	@echo ".env pronto (use valores padrão do docker local)."

flows:
	. .venv/bin/activate && \
	python -m hydro_platform.flows.flow_inmet --uf PE --days 30 && \
	python -m hydro_platform.flows.flow_inmet --uf CE --days 30 && \
	python -m hydro_platform.flows.flow_inmet --uf RN --days 30 && \
	python -m hydro_platform.flows.flow_sidra_pam --produto milho && \
	python -m hydro_platform.flows.flow_sidra_pam --produto feijao && \
	python -m hydro_platform.flows.flow_sidra_pam --produto mandioca && \
	python -m hydro_platform.flows.flow_monitor_secas

dwh:
	. .venv/bin/activate && \
	python -m hydro_platform.models.create_tables && \
	python -m hydro_platform.models.materialize_views

seed:
	@echo "Uso: make seed METABASE_URL=http://localhost:3000 METABASE_EMAIL=... METABASE_PASSWORD=... DB_ID=2"
	@cd metabase_seed && chmod +x metabase_seed.sh && \
	METABASE_URL=$${METABASE_URL} METABASE_EMAIL=$${METABASE_EMAIL} METABASE_PASSWORD=$${METABASE_PASSWORD} DB_ID=$${DB_ID} ./metabase_seed.sh

all: up install env flows dwh
	@echo "Infra subida, dependências instaladas e fluxos executados."
	@echo "-> Configure o Postgres no Metabase e rode: make seed METABASE_URL=... METABASE_EMAIL=... METABASE_PASSWORD=... DB_ID=..."

clean:
	rm -rf .venv
