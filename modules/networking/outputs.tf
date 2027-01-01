output "vpc_id" {
  description = "ID of the created VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id

  depends_on = [
    aws_route.internet_access,
    aws_route_table_association.public
  ]
}
