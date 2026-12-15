requirements:
	ansible-galaxy install -r requirements.yml

setup:
	ansible-playbook playbook.yml

test:
	ansible all -m ping