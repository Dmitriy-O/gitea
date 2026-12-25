.DEFAULT_GOAL := help
PYTHON ?= python3
TASKS := verify status preflight build-ami deploy-dev configure-dev tunnel test-dev logs-dev shutdown-dev rollback-dev dns-check test-public retention check-access access-plan access-apply prepare-logs monitoring git-check
.PHONY: help $(TASKS)
help:
	@echo "Available: $(TASKS)"
$(TASKS):
	@$(PYTHON) ops/control.py $@
