[mongodb]
%{ for i, node in nodes ~}
mongo${i + 1} ansible_host=${node.public_ip} private_ip=${node.private_ip}
%{ endfor ~}

[mongodb:vars]
ansible_user=ubuntu
ansible_ssh_private_key_file=../infrastructure/${key_name}.pem
ansible_ssh_common_args='-o StrictHostKeyChecking=no'
