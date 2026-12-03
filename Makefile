.DEFAULT_GOAL := all

export PYTHON ?= python3
export PATH := $(CURDIR)/.venv/bin:$(PATH)
export ANSIBLE_CONFIG := $(CURDIR)/ansible.cfg

.PHONY: all bootstrap clean-bootstrap

all: bootstrap

bootstrap:
	@sh scripts/bootstrap.sh

clean-bootstrap:
	rm -rf .venv .ansible
