requirements:
	ansible-galaxy install -r requirements.yml

setup:
	ansible-playbook playbook.yml --tags setup

deploy:
	ansible-playbook playbook.yml --tags deploy

test:
	ansible all -m ping

vault-edit:
	ansible-vault edit inventory/group_vars/webservers/vault.yml