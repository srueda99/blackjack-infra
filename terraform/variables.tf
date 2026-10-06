variable "region" {
  type    = string
  default = "us-east-1"
}

variable "vpc_cidr" {
  type    = string
  default = "10.11.0.0/16"
}

variable "priv_subnet_1_cidr" {
  type    = string
  default = "10.11.1.0/24"
}

variable "priv_subnet_2_cidr" {
  type    = string
  default = "10.11.2.0/24"
}

variable "priv_subnet_3_cidr" {
  type    = string
  default = "10.11.3.0/24"
}

variable "pub_subnet_1_cidr" {
  type    = string
  default = "10.11.10.0/24"
}

variable "pub_subnet_2_cidr" {
  type    = string
  default = "10.11.11.0/24"
}

variable "pub_subnet_3_cidr" {
  type    = string
  default = "10.11.12.0/24"
}

variable "db_username" {
  type = string
}