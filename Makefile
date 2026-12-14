# Cybersecurity Home Lab and Practical Security Engineering Platform

.PHONY: validate validate-soc validate-pentest help

help:
	@echo "Targets:"
	@echo "  validate         Run all validators"
	@echo "  validate-soc     Run SOC lab validators"
	@echo "  validate-pentest Run penetration testing lab validators"

validate: validate-soc validate-pentest

validate-soc:
	bash SOC-Labs/scripts/validate-all.sh

validate-pentest:
	bash Penetration-Testing-Labs/scripts/validate-pentest-labs.sh

clean:
	bash scripts/clean-all.sh

smoke:
	bash scripts/smoke-test.sh

backup:
	bash scripts/backup-volumes.sh

restore:
	bash scripts/restore-volumes.sh

lab-of-the-day:
	bash scripts/lab-of-the-day.sh

export-results:
	bash scripts/export-results.sh

prefetch:
	bash scripts/prefetch-images.sh
