# Cybersecurity Home Lab and Practical Security Engineering Platform

.PHONY: help validate validate-soc validate-pentest check-ports check-catalog grade preflight mitre pcap list up down status clean smoke backup restore lab-of-the-day export-results prefetch

help:
	@echo "Targets:"
	@echo "  validate         Run image-pinning, port-collision, catalog, SOC (20), and Pentest (16) validators"
	@echo "  validate-soc     Run SOC lab validators (20 labs)"
	@echo "  validate-pentest Run penetration testing lab validators (16 labs/ranges)"
	@echo "  check-ports      Verify zero :latest image tags and zero loopback port collisions"
	@echo "  check-catalog    Verify dashboard catalog, docs/ports.md, and README structure match the labs"
	@echo "  grade            Run offline self-grading scorecard across SOC and Pentest labs"
	@echo "  preflight        Check host RAM, disk, Docker daemon, and loopback port availability"
	@echo "  mitre            Regenerate docs/mitre-attack-layer.json and docs/mitre-coverage.md"
	@echo "  pcap             Generate synthetic training PCAP for Suricata, Zeek, Wireshark & SO"
	@echo "  list             List all 36 labs across SOC-Labs and Penetration-Testing-Labs"
	@echo "  up LAB=<name>    Validate and start any SOC or Pentest Docker lab"
	@echo "  down LAB=<name>  Stop a lab (pass CLEAN=--clean for SOC volume cleanup)"
	@echo "  status           Show running lab containers and loopback ports"
	@echo "  clean            Stop all labs and remove Docker volumes"
	@echo "  smoke            Start a small lab (LAB=suricata-lab) and verify health"
	@echo "  backup           Back up Docker volumes to ./lab-volumes-backup.tar.gz"
	@echo "  restore          Restore Docker volumes from ./lab-volumes-backup.tar.gz"
	@echo "  lab-of-the-day   Pick a random lab and print its start command"
	@echo "  export-results   Archive lab evidence folders into ./lab-results.tar.gz"
	@echo "  prefetch         Pre-pull shared base images for offline use"

validate: check-ports check-catalog validate-soc validate-pentest

check-ports:
	python3 scripts/check-ports-and-pinning.py

check-catalog:
	python3 scripts/check-catalog.py

grade:
	bash scripts/grade.sh

preflight:
	bash scripts/preflight.sh

mitre:
	python3 scripts/generate-mitre-matrix.py

pcap:
	python3 scripts/generate-sample-pcap.py

validate-soc:
	bash SOC-Labs/scripts/validate-all.sh

validate-pentest:
	bash Penetration-Testing-Labs/scripts/validate-pentest-labs.sh

list:
	bash scripts/lab.sh list

up:
	bash scripts/lab.sh up "$(LAB)"

down:
	bash scripts/lab.sh down "$(LAB)" $(CLEAN)

status:
	bash scripts/lab.sh status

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
