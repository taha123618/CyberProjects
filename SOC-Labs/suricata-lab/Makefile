.PHONY: setup up down reset logs test validate

setup:
	bash scripts/setup.sh

up:
	bash scripts/up.sh

down:
	bash scripts/down.sh

reset:
	bash scripts/down.sh --clean

logs:
	docker compose logs -f --tail=100

test:
	SURICATA_LAB_AUTHORIZED=I_OWN_THIS_LAB bash scripts/simulate-attacks.sh --yes

validate:
	bash scripts/validate.sh
