# Ansible: Ubuntu web server (Vultr)

Installs software on the Vultr server created by
[`../../terraform/vultr`](../../terraform/vultr). Terraform only creates the
server; everything installed on it is done here.

| Server | Value |
|---|---|
| Name | `gjp-web-prod-web` |
| IPv4 | `207.148.125.100` |
| OS | Ubuntu 26.04 LTS |
| Login | `root` with your SSH key (`~/.ssh/id_rsa`), only from your IP |

## Files

```
ansible.cfg                       settings (uses inventory/hosts.ini, no -i needed)
inventory/hosts.ini               the server and the SSH key (~/.ssh/id_rsa)
playbook/1-install-nginx.yml      step 1: install and start Nginx, open 22/80/443 in ufw
playbook/2-deploy-ssl.yml         step 2: SSL cert + key
playbook/3-deploy-site.yml        step 3: website files + site config, enable site
playbook/update-nginx-conf.yml    any time: re-send the Nginx site config
files/nginx/...                   files copied to the server, same paths as on the server
scripts/                          one script per playbook, plus ping.sh and login.sh
```

Not in git (see the root `.gitignore`), so they must exist on your computer:
`files/nginx/etc/nginx/ssl/` (cert and private key) and `.well-known/` (SSL validation files).

## One-time setup

```bash
brew install ansible
cd gjp-servers/web-servers/ansible/ubuntu
```

The SSH key is set in `inventory/hosts.ini` (`ansible_ssh_private_key_file=~/.ssh/id_rsa`);
change it there if you use another key.

If the server is ever re-created, update the IP in `inventory/hosts.ini`
(`terraform output -raw ansible_inventory` in the Terraform folder prints the line).

## Set up a new server

Run the steps in order. Add `--check` to any script for a dry run.

```bash
./scripts/ping.sh               # check Ansible can log in ("pong")
./scripts/1-install-nginx.sh    # install Nginx, start it, enable on boot, open ufw ports
./scripts/2-deploy-ssl.sh       # SSL cert and key
./scripts/3-deploy-site.sh      # website files, site config, enable the site
```

| Step | What it does |
|---|---|
| 1-install-nginx | Installs the `nginx` package, starts it, opens ports 22/80/443 in the ufw firewall (Vultr's image allows only SSH), checks port 80 answers. It never enables ufw or changes its default policy. |
| 2-deploy-ssl | Copies `{domain}.crt` (0644) and `{domain}.key` (0600) to `/etc/nginx/ssl/`. |
| 3-deploy-site | Copies `files/nginx/var/www/{domain}/` to `/var/www/{domain}/` (skips `.DS_Store`) and `nginx.conf` to `/etc/nginx/sites-available/{domain}.conf`, removes Ubuntu's default site, links the site into `sites-enabled`. |

Step 3 needs step 2 first: the site config uses the cert and key. If they are
missing, `nginx -t` fails and Nginx is not reloaded, so the running site is safe.

Every step is safe to run again: only files that changed are copied. Whenever the
Nginx config changes, `nginx -t` runs first and Nginx is only reloaded if it passes,
so a bad config never takes the running site down.

## Day-to-day changes

| Change | Run |
|---|---|
| Edited `nginx.conf` | `./scripts/update-nginx-conf.sh` |
| Renewed SSL cert (replace the files in `files/nginx/etc/nginx/ssl/`) | `./scripts/2-deploy-ssl.sh` |
| New or changed website / `.well-known` files | `./scripts/3-deploy-site.sh` |

## Log in to the server

To open a shell on the server: `./scripts/login.sh` (or `./scripts/login.sh uptime`
to run one command). It reads the host, user and key from `inventory/hosts.ini`.

