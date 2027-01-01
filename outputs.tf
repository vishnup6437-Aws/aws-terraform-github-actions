# VPC ID
output "vpc_id" {
  description = "ID of the created VPC"
  value       = module.networking.vpc_id
}

# EC2 Instance ID
output "instance_id" {
  description = "ID of the EC2 web server"
  value       = module.compute.instance_id
}

# Elastic IP
output "elastic_ip" {
  description = "Elastic IP address of the EC2 instance"
  value       = module.compute.elastic_ip
}

# Application URL
output "application_url" {
  description = "URL of the deployed web application"
  value       = module.compute.application_url
}

# S3 Bucket Name
output "s3_bucket_name" {
  description = "Name of the application S3 bucket"
  value       = aws_s3_bucket.app.bucket
}
