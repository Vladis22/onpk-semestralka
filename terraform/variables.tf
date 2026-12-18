variable "region" {
  description = "AWS region"
  type        = string
  default     = "eu-north-1"
}

variable "name" {
  description = "Nazov projektu, pouzije sa v nazvoch zdrojov"
  type        = string
  default     = "tasklist"
}

variable "vpc_cidr" {
  description = "Rozsah IP adries VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Rozsah IP adries verejneho subnetu"
  type        = string
  default     = "10.0.1.0/24"
}

variable "instance_type" {
  description = "Typ EC2 instancie, minikube potrebuje aspon 2 vCPU a 4 GB RAM"
  type        = string
  default     = "c7i-flex.large"
}

variable "app_port" {
  description = "NodePort, na ktorom je vystaveny frontend"
  type        = number
  default     = 30080
}

variable "repo_url" {
  description = "Git repozitar s Helm chartmi"
  type        = string
  default     = "https://github.com/Vladis22/onpk-semestralka.git"
}

variable "app_version" {
  description = "Verzia aplikacie, tag image aj APP_VERSION"
  type        = string
  default     = "1.0.0"
}
