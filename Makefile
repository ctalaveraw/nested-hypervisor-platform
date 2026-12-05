.DEFAULT_GOAL := help

export PYTHON ?= python3
export ANSIBLE_CONFIG := $(CURDIR)/ansible.cfg
export VERBOSE ?= 0

ANSIBLE_PLAYBOOK := .venv/bin/ansible-playbook
ANSIBLE_ARGS ?=
ANSIBLE_HOST := $(ANSIBLE_PLAYBOOK)	-i localhost, -c local ansible/host.yml

.PHONY: help
help:
	@printf '\nUsage: make <target>\n\n'
	@printf '  %-20s %s\n' \
		'help' 'Display available targets' \
		'bootstrap' 'Prepare the local Ansible runtime' \
		'clean-bootstrap' 'Remove local Ansible runtime' \
		'validate' 'Validate project syntax' \
		'check' 'Preview host configuration changes' \
		'test-shell' 'Test shared shell functions' \
		'preflight' 'Validate host prerequisites' \
		'host' 'Provision host dependencies' \
		'image' 'Download and verify Ubuntu cloud image' \
		'runtime' 'Initialize deployment state and credentials'
	@printf '\n'

.PHONY: bootstrap clean-bootstrap
bootstrap:
	@sh scripts/bootstrap.sh
clean-bootstrap:
	@rm -rf .venv .ansible

.PHONY: validate check preflight test-shell
validate:
	@sh -n scripts/bootstrap.sh
	@sh -n scripts/fetch-image.sh
	@sh -n scripts/init-runtime.sh
	@sh -n scripts/tofu-outer.sh
	@sh -n scripts/lib/common.sh
	@sh -n tests/test-common.sh
	@$(ANSIBLE_HOST) --syntax-check $(ANSIBLE_ARGS)
check:
	@$(ANSIBLE_HOST) --check $(ANSIBLE_ARGS)
preflight:
	@$(ANSIBLE_HOST) --tags preflight $(ANSIBLE_ARGS)
test-shell:
	@sh tests/test-common.sh

.PHONY: host image runtime
host:
	@$(ANSIBLE_HOST) $(ANSIBLE_ARGS)
image:
	@sh scripts/fetch-image.sh
runtime:
	@sh scripts/init-runtime.sh

