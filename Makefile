.DEFAULT_GOAL := help

export PYTHON ?= python3
export ANSIBLE_CONFIG := $(CURDIR)/ansible.cfg
export VERBOSE ?= 0

ANSIBLE_PLAYBOOK := .venv/bin/ansible-playbook
ANSIBLE_ARGS ?=
ANSIBLE_HOST := $(ANSIBLE_PLAYBOOK)	-i localhost, -c local ansible/host.yml
TOFU_OUTER := sh scripts/tofu-outer.sh

##@ General
.PHONY: help
help:
	@printf '\nUsage: make <target>\n'
	@printf '\nGeneral:\n'
	@printf '  %-25s %s\n' 'help' 'Display available targets'
	@printf '\nEnvironment & Testing:\n'
	@printf '  %-25s %s\n' \
		'bootstrap' 'Prepare the local Ansible runtime' \
		'validate' 'Validate project syntax' \
		'check' 'Preview host configuration changes' \
		'test-shell' 'Test shared shell functions'
	@printf '\nHost & Runtime Setup:\n'
	@printf '  %-25s %s\n' \
		'preflight' 'Validate host prerequisites' \
		'host' 'Provision host dependencies' \
		'image' 'Download and verify Ubuntu cloud image' \
		'runtime' 'Initialize deployment state and credentials'
	@printf '\nOuter Infrastructure:\n'
	@printf '  %-25s %s\n' \
		'outer-init' 'Initialize outer infrastructure runtime' \
		'outer-fmt' 'Format outer infrastructure source files' \
		'outer-validate' 'Validate outer infrastructure' \
		'outer-plan' 'Preview outer infrastructure changes' \
		'outer-apply' 'Provision the outer hypervisor' \
		'outer-status' 'Inspect outer hypervisor status' \
		'outer-console' 'Connect to outer serial console'
	@printf '\nTeardown & Cleanup:\n'
	@printf '  %-25s %s\n' \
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

##@ Outer Infrastructure
.PHONY: outer-init outer-fmt outer-validate outer-plan outer-apply outer-status outer-console
outer-init: runtime
	@$(TOFU_OUTER) init -input=false -lockfile=readonly	
outer-fmt:
	@$(TOFU_OUTER) fmt -recursive
outer-validate: outer-init
	@$(TOFU_OUTER) fmt -check -recursive
	@$(TOFU_OUTER) validate
outer-plan: outer-init image
	@$(TOFU_OUTER) validate
	@$(TOFU_OUTER) plan -input=false
outer-apply: outer-init image
	@$(TOFU_OUTER) validate
	@$(TOFU_OUTER) apply
outer-status:
	@name=$$($(TOFU_OUTER) output -raw hypervisor_name) && \
		virsh -c qemu:///system dominfo "$$name" && \
		virsh -c qemu:///system domifaddr "$$name" --source lease
outer-console:
	@name=$$($(TOFU_OUTER) output -raw hypervisor_name) && \
		virsh -c qemu:///system console "$$name"

##@ Teardown & Cleanup
.PHONY: clean-bootstrap
clean-bootstrap:
	@rm -rf .venv .ansible
