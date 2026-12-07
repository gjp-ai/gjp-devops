
current_dir=$(pwd)

cd "$(dirname "$0")/../../../rubi/rubi-science-web"

rm -rf dist

pnpm build

cd $current_dir

#tail -f /var/log/nginx/error.log /var/log
ansible-playbook ./playbook/deploy_rubi_science_web.yml -i ~/.ansible/inventory/hosts -l ubuntu_server   