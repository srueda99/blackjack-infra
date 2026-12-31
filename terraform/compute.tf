# --- IAM ROLE ---

resource "aws_iam_role" "eks_admin" {
  name = "eks-admin"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        AWS = "arn:aws:iam::010258905019:user/srueda"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_eks_access_entry" "eks_admin" {
  cluster_name  = module.eks.cluster_name
  principal_arn = aws_iam_role.eks_admin.arn
}

resource "aws_eks_access_policy_association" "eks_admin" {
  cluster_name  = module.eks.cluster_name
  principal_arn = aws_iam_role.eks_admin.arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
  access_scope {
    type = "cluster"
  }
}

# --- EKS CLUSTER ---

module "eks" {
  source                          = "terraform-aws-modules/eks/aws"
  version                         = "~> 20.0"
  cluster_name                    = "blackjack-cluster"
  cluster_version                 = "1.35"
  cluster_endpoint_public_access  = true
  cluster_endpoint_private_access = true
  vpc_id                          = aws_vpc.blackjack_vpc.id
  subnet_ids                      = [aws_subnet.priv_subnet_1.id, aws_subnet.priv_subnet_2.id, aws_subnet.priv_subnet_3.id]
  cluster_addons = {
    eks-pod-identity-agent = {
      most_recent = true
    }
    aws-ebs-csi-driver = {
      most_recent = true
      pod_identity_association = [{
        role_arn        = aws_iam_role.ebs_csi.arn
        service_account = "ebs-csi-controller-sa"
      }]
    }
  }
  eks_managed_node_groups = {
    cluster_nodes = {
      min_size       = 3
      max_size       = 5
      desired_size   = 3
      instance_types = ["t3.medium"]
      capacity_type  = "ON_DEMAND"
    }
  }
  enable_cluster_creator_admin_permissions = true
  tags = {
    "Name"    = "blackjack-cluster"
    "Project" = "blackjack"
  }
}

# --- ECR REPO & OIDC ---

resource "aws_ecr_repository" "blackjack" {
  name         = "blackjack"
  force_delete = true
  image_scanning_configuration {
    scan_on_push = true
  }
}

resource "aws_iam_policy" "ecr_deployer_policy" {
  name = "ECRAppDeployerPolicy"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ECRAuthenticationToken"
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Sid    = "ECRImagePushAndPull"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "ecr:PutImage",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload"
        ]
        Resource = aws_ecr_repository.blackjack.arn
      }
    ]
  })
}

resource "aws_iam_role" "github_oidc_ecr_role" {
  name = "github-blackjack-app"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = "arn:aws:iam::010258905019:oidc-provider/token.actions.githubusercontent.com"
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          }
          StringLike = {
            "token.actions.githubusercontent.com:sub" = "repo:srueda99@83484384/blackjack-app@1406365111:ref:refs/heads/main"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "attach_ecr_policy" {
  role       = aws_iam_role.github_oidc_ecr_role.name
  policy_arn = aws_iam_policy.ecr_deployer_policy.arn
}

# --- RDS ---

resource "aws_db_subnet_group" "rds_subnet_group" {
  name       = "blackjack-rds-subnet-group"
  subnet_ids = [aws_subnet.priv_subnet_1.id, aws_subnet.priv_subnet_2.id, aws_subnet.priv_subnet_3.id]
  tags = {
    Name = "Blackjack RDS Subnet Group"
  }
}

resource "aws_db_instance" "db" {
  allocated_storage           = 10
  db_name                     = "blackjackbd"
  engine                      = "postgres"
  engine_version              = "17.2"
  instance_class              = "db.t3.micro"
  username                    = var.db_username
  manage_master_user_password = true
  parameter_group_name        = "default.postgres17"
  db_subnet_group_name        = aws_db_subnet_group.rds_subnet_group.name
  vpc_security_group_ids      = [aws_security_group.rds_sg.id]
  publicly_accessible         = false
  backup_retention_period     = 1
  skip_final_snapshot         = true
}

resource "aws_security_group" "rds_sg" {
  name        = "blackjack-rds-sg"
  description = "Permitir tráfico PostgreSQL únicamente desde el cluster de EKS"
  vpc_id      = aws_vpc.blackjack_vpc.id
  ingress {
    description     = "EKS"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [module.eks.node_security_group_id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = {
    Name = "blackjack-rds-sg"
  }
}

# --- OUTPUTS ---

output "cluster_endpoint" {
  description = "EKS Cluster Endpoint"
  value       = module.eks.cluster_endpoint
}

output "ecr_role_arn" {
  value = aws_iam_role.github_oidc_ecr_role.arn
}

output "rds_endpoint" {
  value = aws_db_instance.db.address
}

output "db_secret_arn" {
  value = aws_db_instance.db.master_user_secret[0].secret_arn
}

output "db_name" {
  value = aws_db_instance.db.db_name
}