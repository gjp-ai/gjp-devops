
current_dir=$(pwd)

cd "$(dirname "$0")/../../../gjp-tech/gjp-tech-web"

rm -rf dist

pnpm build

cd $current_dir

#tail -f /var/log/nginx/error.log /var/log
ansible-playbook ./playbook/deploy_gjp_tech_web.yml -i ~/.ansible/inventory/hosts -l ubuntu_server   