.DEFAULT_GOAL := help

export PYTHON ?= python3
export ANSIBLE_CONFIG := $(CURDIR)/ansible.cfg
export VERBOSE ?= 0

ANSIBLE_PLAYBOOK := .venv/bin/ansible-playbook
ANSIBLE_ARGS ?=
ANSIBLE_HOST := $(ANSIBLE_PLAYBOOK)	-i localhost, -c local ansible/host.yml

##@ General
.PHONY: help
help:
	@printf '\nUsage: make <target>\n'
	@printf '\nGeneral:\n'
	@printf '  %-20s %s\n' 'help' 'Display available targets'
	@printf '\nEnvironment & Testing:\n'
	@printf '  %-20s %s\n' \
		'bootstrap' 'Prepare the local Ansible runtime' \
		'validate' 'Validate project syntax' \
		'check' 'Preview host configuration changes' \
		'test-shell' 'Test shared shell functions'
	@printf '\nHost & Runtime Setup:\n'
	@printf '  %-20s %s\n' \
		'preflight' 'Validate host prerequisites' \
		'host' 'Provision host dependencies' \
		'image' 'Download and verify Ubuntu cloud image' \
		'runtime' 'Initialize deployment state and credentials'
	@printf '\nTeardown & Cleanup:\n'
	@printf '  %-20s %s\n' \
		'clean-bootstrap' 'Remove local Ansible runtime'
	@printf '\n'

##@ Environment & Testing
.PHONY: bootstrap validate check test-shell
bootstrap:
	@sh scripts/bootstrap.sh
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
test-shell:
	@sh tests/test-common.sh

##@ Host & Runtime Setup
.PHONY: preflight host image runtime
preflight:
	@$(ANSIBLE_HOST) --tags preflight $(ANSIBLE_ARGS)
host:
	@$(ANSIBLE_HOST) $(ANSIBLE_ARGS)
image:
	@sh scripts/fetch-image.sh
runtime:
	@sh scripts/init-runtime.sh

##@ Teardown & Cleanup
.PHONY: clean-bootstrap
clean-bootstrap:
	@rm -rf .venv .ansible