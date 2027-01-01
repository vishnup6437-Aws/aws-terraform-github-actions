# IAM Role for EC2
resource "aws_iam_role" "ec2_role" {
  name = "GUVI-Project03-EC2-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "ec2.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })
}

# IAM Instance Profile for EC2
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "GUVI-Project03-EC2-Profile"
  role = aws_iam_role.ec2_role.name
}
