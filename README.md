# terraform-aws-cloudwatch-alarms

Creates an SNS topic with email subscriptions, and CloudWatch alarms for:

- Classic Load Balancers: unhealthy hosts, latency, and 5XX errors
- EC2 instances and Auto Scaling groups: CPU utilization
- RDS instances: freeable memory and free storage

Every alarm notifies the SNS topic on both ALARM and OK. Alarm descriptions are generated from the thresholds and windows you set.

## Usage

```hcl
module "alarms" {
  source  = "meshxdata/cloudwatch-alarms/aws"
  version = "~> 1.0"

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
```

See [examples/complete](examples/complete) for a full example.

## Defaults

| Alarm | Metric | Condition | Window |
|-------|--------|-----------|--------|
| Unhealthy hosts | `UnHealthyHostCount` | >= 1 | 1 x 60s |
| Latency | `Latency` | > 0.5 seconds | 1 x 60s |
| 5XX errors | `HTTPCode_ELB_5XX_Count` | > 0 | 1 x 300s |
| CPU | `CPUUtilization` | > 80% | 2 x 300s |
| Freeable memory | `FreeableMemory` | < 200 MB | 2 x 300s |
| Free storage | `FreeStorageSpace` | < 2 GB | 2 x 300s |

Each `*_monitoring` input replaces the whole object for its alarm type.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| ec2_alert_sns_topic | SNS topic to create: `name` and `emails`. | `object` | n/a | yes |
| kms_key_id | KMS key for the SNS topic. Null uses the AWS managed key. | `string` | `null` | no |
| classic_load_balancers | Classic Load Balancer names to monitor. | `list(string)` | `[]` | no |
| ec2_instance_ids | EC2 instance IDs to monitor for CPU. | `list(string)` | `[]` | no |
| asg_names | Auto Scaling group names to monitor for CPU. | `list(string)` | `[]` | no |
| rds_instance_ids | RDS instance identifiers to monitor. | `list(string)` | `[]` | no |
| unhealthy_host_monitoring | Alarm settings for unhealthy hosts. | `object` | see defaults | no |
| latency_monitoring | Alarm settings for ELB latency. | `object` | see defaults | no |
| server_error_monitoring | Alarm settings for ELB 5XX errors. | `object` | see defaults | no |
| cpu_utilization_monitoring | Alarm settings for EC2 and ASG CPU. | `object` | see defaults | no |
| freeable_memory_monitoring | Alarm settings for RDS freeable memory. | `object` | see defaults | no |
| free_storage_monitoring | Alarm settings for RDS free storage. | `object` | see defaults | no |
| tags | Tags applied to the topic and every alarm. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| sns_topic_arn | ARN of the alerts SNS topic. |
| alarm_names | Alarm names, grouped by resource type. |

## Checks

CI runs `terraform fmt`, `terraform validate`, Checkov, and Trivy on every push. The SNS topic uses the AWS managed key unless `kms_key_id` is set, and Trivy's AWS-0136 finding is ignored with that reason in `main.tf`.

## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.3 |
| aws | ~> 5.0 |
