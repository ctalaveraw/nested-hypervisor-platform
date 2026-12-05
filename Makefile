.DEFAULT_GOAL := help

export PYTHON ?= python3
export ANSIBLE_CONFIG := $(CURDIR)/ansible.cfg
export VERBOSE ?= 0

ANSIBLE_PLAYBOOK := .venv/bin/ansible-playbook
ANSIBLE_ARGS ?=
ANSIBLE_HOST := $(ANSIBLE_PLAYBOOK)	-i localhost, -c local ansible/host.yml

.PHONY: help all bootstrap validate check preflight test-shell host image runtime clean-bootstrap

help:
	@printf '\nUsage: make <target>\n\n'
	@printf '  %-20s %s\n' \
		'help' 'Display available targets' \
		'all' 'Execute the current bootstrap pipeline' \
		'bootstrap' 'Prepare the local Ansible runtime' \
		'validate' 'Validate project syntax' \
		'check' 'Preview host configuration changes' \
		'test-shell' 'Test shared shell functions' \
		'preflight' 'Validate host prerequisites' \
		'host' 'Provision host dependencies' \
		'image' 'Download and verify Ubuntu cloud image' \
		'runtime' 'Initialize deployment state and credentials' \
		'clean-bootstrap' 'Remove local Ansible runtime'
	@printf '\n'

all: bootstrap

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

preflight:
	@$(ANSIBLE_HOST) --tags preflight $(ANSIBLE_ARGS)

test-shell:
	@sh tests/test-common.sh

host:
	@$(ANSIBLE_HOST) $(ANSIBLE_ARGS)

image:
	@sh scripts/fetch-image.sh

runtime:
	@sh scripts/init-runtime.sh

clean-bootstrap:
	@rm -rf .venv .ansible
