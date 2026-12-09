.PHONY: up halt destroy verify ssh-srv1 ssh-cl1

up:        ## create and start both VMs
	vagrant up

halt:      ## stop both VMs (frees RAM, keeps disks)
	vagrant halt

destroy:   ## delete both VMs completely (rebuild with `make up`)
	vagrant destroy -f

# usage: make verify MODULE=0
verify:    ## run a module's checks on srv1
	vagrant ssh srv1 -c "sudo bash /vagrant/modules/$$(printf '%02d' $(MODULE))-*/verify.sh"

ssh-srv1:
	vagrant ssh srv1

ssh-cl1:
	vagrant ssh cl1

.PHONY: rebuild verify-all
rebuild:    ## destroy + recreate all VMs and apply every module (about 30 min)
	bash scripts/rebuild.sh

verify-all: ## run every verify script and print a summary
	bash scripts/verify-all.sh
