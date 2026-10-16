module "alarms" {
  source = "../../"

  ec2_alert_sns_topic = {
    name   = "platform-alerts"
    emails = ["oncall@example.com"]
  }

  classic_load_balancers = ["example-elb"]
  ec2_instance_ids       = ["i-0123456789abcdef0"]
  asg_names              = ["example-asg"]
  rds_instance_ids       = ["example-db"]

  tags = {
    Environment = "dev"
  }
}
