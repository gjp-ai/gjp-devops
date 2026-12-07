
current_dir=$(pwd)

cd "$(dirname "$0")/../../../gjp-lab/gjp-lab-web-react"

rm -rf dist

npm run build

cd $current_dir

#tail -f /var/log/nginx/error.log /var/log
ansible-playbook ./playbook/deploy_gjp_lab_web_react.yml -i ~/.ansible/inventory/hosts -l ubuntu_server   