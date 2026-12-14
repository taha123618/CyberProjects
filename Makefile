# Cybersecurity Home Lab and Practical Security Engineering Platform

.PHONY: help validate validate-soc validate-pentest clean smoke backup restore lab-of-the-day export-results prefetch

help:
	@echo "Targets:"
	@echo "  validate         Run all SOC and Penetration Testing lab validators"
	@echo "  validate-soc     Run SOC lab validators (17 labs)"
	@echo "  validate-pentest Run penetration testing lab validators (11 domains)"
	@echo "  clean            Stop all labs and remove Docker volumes"
	@echo "  smoke            Start a small lab (LAB=suricata-lab) and verify health"
	@echo "  backup           Back up Docker volumes to ./lab-volumes-backup.tar.gz"
	@echo "  restore          Restore Docker volumes from ./lab-volumes-backup.tar.gz"
	@echo "  lab-of-the-day   Pick a random lab and print its start command"
	@echo "  export-results   Archive lab evidence folders into ./lab-results.tar.gz"
	@echo "  prefetch         Pre-pull shared base images for offline use"

validate: validate-soc validate-pentest

validate-soc:
	bash SOC-Labs/scripts/validate-all.sh

validate-pentest:
	bash Penetration-Testing-Labs/scripts/validate-pentest-labs.sh

clean:
	bash scripts/clean-all.sh

smoke:
	bash scripts/smoke-test.sh $(LAB)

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
