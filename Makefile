.PHONY: requirements prepare deploy test vault-view vault-edit check

ANSIBLE_ARGS ?= 

requirements:
	ansible-galaxy install -r requirements.yml

prepare:
	ansible-playbook playbook.yml --tags setup

deploy:
	ansible-playbook playbook.yml --tags deploy $(ANSIBLE_ARGS)

test:
	ansible all -m ping

vault-view:
	ansible-vault view inventory/group_vars/webservers/vault.yml

vault-edit:
	ansible-vault edit inventory/group_vars/webservers/vault.yml

check:
	@cd scripts && ./check-release.sh "$(APP_URL)"