.DEFAULT_GOAL := help

export PYTHON ?= python3
export ANSIBLE_CONFIG := $(CURDIR)/ansible.cfg

ANSIBLE_PLAYBOOK := .venv/bin/ansible-playbook
ANSIBLE_ARGS ?=
ANSIBLE_HOST := $(ANSIBLE_PLAYBOOK) \
	-i localhost, -c local ansible/host.yml

.PHONY: help all bootstrap validate check preflight host clean-bootstrap

help:
	@printf '\nUsage: make <target>\n\n'
	@printf '  %-20s %s\n' \
		'help' 'Display available targets' \
		'all' 'Execute the current bootstrap pipeline' \
		'bootstrap' 'Prepare the local Ansible runtime' \
		'validate' 'Validate project syntax' \
		'check' 'Preview host configuration changes' \
		'preflight' 'Validate host prerequisites' \
		'host' 'Provision host dependencies' \
		'clean-bootstrap' 'Remove local Ansible runtime'
	@printf '\n'

all: bootstrap

bootstrap:
	@sh scripts/bootstrap.sh

validate:
	@sh -n scripts/bootstrap.sh
	@$(ANSIBLE_HOST) --syntax-check $(ANSIBLE_ARGS)

check:
	@$(ANSIBLE_HOST) --check $(ANSIBLE_ARGS)

preflight:
	$(ANSIBLE_HOST) --tags preflight $(ANSIBLE_ARGS)

host:
	$(ANSIBLE_HOST) $(ANSIBLE_ARGS)

clean-bootstrap:
	rm -rf .venv .ansible
