output "public_ip" {
  description = "Verejna IP adresa EC2 instancie"
  value       = aws_instance.minikube.public_ip
}

output "app_url" {
  description = "Adresa aplikacie TaskList"
  value       = "http://${aws_instance.minikube.public_ip}:${var.app_port}"
}

output "ssh" {
  description = "Prikaz na pripojenie cez SSH"
  value       = "ssh -i ${local_sensitive_file.ssh_key.filename} ubuntu@${aws_instance.minikube.public_ip}"
}
