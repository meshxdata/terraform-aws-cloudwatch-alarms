locals {
  # Critical alarms page; warning alarms go to the default topic.
  # When no critical topic is set, everything goes to the default topic.
  warning_topic_arn  = aws_sns_topic.ec2_alerts.arn
  critical_topic_arn = var.critical_alert_sns_topic == null ? aws_sns_topic.ec2_alerts.arn : aws_sns_topic.critical[0].arn

  runbook = var.runbook_url == null ? "" : " Runbook: ${var.runbook_url}"
}

#trivy:ignore:AWS-0136 The AWS managed SNS key is allowed by default. Pass kms_key_id to use a customer managed key.
resource "aws_sns_topic" "ec2_alerts" {
  #checkov:skip=CKV_AWS_26:The topic is encrypted with kms_key_id when set, and with the AWS managed key (alias/aws/sns) otherwise.
  name              = var.ec2_alert_sns_topic.name
  kms_master_key_id = coalesce(var.kms_key_id, "alias/aws/sns")
  tags              = var.tags
}

resource "aws_sns_topic_subscription" "alerts_email" {
  for_each = toset(var.ec2_alert_sns_topic.emails)

  topic_arn = aws_sns_topic.ec2_alerts.arn
  protocol  = "email"
  endpoint  = each.value
}

#trivy:ignore:AWS-0136 The AWS managed SNS key is allowed by default. Pass kms_key_id to use a customer managed key.
resource "aws_sns_topic" "critical" {
  #checkov:skip=CKV_AWS_26:The topic is encrypted with kms_key_id when set, and with the AWS managed key (alias/aws/sns) otherwise.
  count = var.critical_alert_sns_topic == null ? 0 : 1

  name              = var.critical_alert_sns_topic.name
  kms_master_key_id = coalesce(var.kms_key_id, "alias/aws/sns")
  tags              = var.tags
}

resource "aws_sns_topic_subscription" "critical_email" {
  for_each = var.critical_alert_sns_topic == null ? toset([]) : toset(var.critical_alert_sns_topic.emails)

  topic_arn = aws_sns_topic.critical[0].arn
  protocol  = "email"
  endpoint  = each.value
}

resource "aws_sns_topic_subscription" "critical_https" {
  for_each = var.critical_alert_sns_topic == null ? toset([]) : toset(var.critical_alert_sns_topic.https_endpoints)

  topic_arn = aws_sns_topic.critical[0].arn
  protocol  = "https"
  endpoint  = each.value
}

# Classic Load Balancers

resource "aws_cloudwatch_metric_alarm" "clb_unhealthy_hosts" {
  for_each = toset(var.classic_load_balancers)

  alarm_name          = "ELB-${var.unhealthy_host_monitoring.metric_name}-${each.key}"
  comparison_operator = var.unhealthy_host_monitoring.comparison_operator
  evaluation_periods  = var.unhealthy_host_monitoring.evaluation_periods
  metric_name         = var.unhealthy_host_monitoring.metric_name
  namespace           = "AWS/ELB"
  period              = var.unhealthy_host_monitoring.period
  statistic           = var.unhealthy_host_monitoring.statistic
  threshold           = var.unhealthy_host_monitoring.threshold
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancerName = each.key
  }

  alarm_description = "Classic load balancer ${each.key}: ${var.unhealthy_host_monitoring.metric_name} ${var.unhealthy_host_monitoring.comparison_operator} ${var.unhealthy_host_monitoring.threshold} over ${var.unhealthy_host_monitoring.evaluation_periods} x ${var.unhealthy_host_monitoring.period}s.${local.runbook}"
  alarm_actions     = [local.critical_topic_arn]
  ok_actions        = [local.critical_topic_arn]

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "clb_latency_monitoring" {
  for_each = toset(var.classic_load_balancers)

  alarm_name          = "ELB-${var.latency_monitoring.metric_name}-${each.key}"
  comparison_operator = var.latency_monitoring.comparison_operator
  evaluation_periods  = var.latency_monitoring.evaluation_periods
  metric_name         = var.latency_monitoring.metric_name
  namespace           = "AWS/ELB"
  period              = var.latency_monitoring.period
  statistic           = var.latency_monitoring.statistic
  threshold           = var.latency_monitoring.threshold
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancerName = each.key
  }

  alarm_description = "Classic load balancer ${each.key}: ${var.latency_monitoring.metric_name} ${var.latency_monitoring.comparison_operator} ${var.latency_monitoring.threshold} seconds over ${var.latency_monitoring.evaluation_periods} x ${var.latency_monitoring.period}s.${local.runbook}"
  alarm_actions     = [local.warning_topic_arn]
  ok_actions        = [local.warning_topic_arn]

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "clb_server_error_monitoring" {
  for_each = toset(var.classic_load_balancers)

  alarm_name          = "ELB-${var.server_error_monitoring.metric_name}-${each.key}"
  comparison_operator = var.server_error_monitoring.comparison_operator
  evaluation_periods  = var.server_error_monitoring.evaluation_periods
  metric_name         = var.server_error_monitoring.metric_name
  namespace           = "AWS/ELB"
  period              = var.server_error_monitoring.period
  statistic           = var.server_error_monitoring.statistic
  threshold           = var.server_error_monitoring.threshold
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancerName = each.key
  }

  alarm_description = "Classic load balancer ${each.key}: ${var.server_error_monitoring.metric_name} ${var.server_error_monitoring.comparison_operator} ${var.server_error_monitoring.threshold} over ${var.server_error_monitoring.evaluation_periods} x ${var.server_error_monitoring.period}s.${local.runbook}"
  alarm_actions     = [local.critical_topic_arn]
  ok_actions        = [local.critical_topic_arn]

  tags = var.tags
}

# Application Load Balancers (use the ARN suffix, for example app/name/0123456789abcdef)

resource "aws_cloudwatch_metric_alarm" "alb_target_5xx" {
  for_each = toset(var.application_load_balancers)

  alarm_name          = "ALB-target-5xx-${each.key}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.alb_monitoring.evaluation_periods
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = var.alb_monitoring.period
  statistic           = "Sum"
  threshold           = var.alb_monitoring.target_5xx_threshold
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = each.key
  }

  alarm_description = "Application load balancer ${each.key}: more than ${var.alb_monitoring.target_5xx_threshold} target 5XX responses over ${var.alb_monitoring.evaluation_periods} x ${var.alb_monitoring.period}s.${local.runbook}"
  alarm_actions     = [local.critical_topic_arn]
  ok_actions        = [local.critical_topic_arn]

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "alb_target_response_time" {
  for_each = toset(var.application_load_balancers)

  alarm_name          = "ALB-target-response-time-${each.key}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.alb_monitoring.evaluation_periods
  metric_name         = "TargetResponseTime"
  namespace           = "AWS/ApplicationELB"
  period              = var.alb_monitoring.period
  statistic           = "Average"
  threshold           = var.alb_monitoring.target_response_time_seconds
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = each.key
  }

  alarm_description = "Application load balancer ${each.key}: average target response time above ${var.alb_monitoring.target_response_time_seconds} seconds over ${var.alb_monitoring.evaluation_periods} x ${var.alb_monitoring.period}s.${local.runbook}"
  alarm_actions     = [local.warning_topic_arn]
  ok_actions        = [local.warning_topic_arn]

  tags = var.tags
}

# Network Load Balancers

resource "aws_cloudwatch_metric_alarm" "nlb_unhealthy_hosts" {
  for_each = toset(var.network_load_balancers)

  alarm_name          = "NLB-unhealthy-hosts-${each.key}"
  comparison_operator = var.nlb_unhealthy_host_monitoring.comparison_operator
  evaluation_periods  = var.nlb_unhealthy_host_monitoring.evaluation_periods
  metric_name         = "UnHealthyHostCount"
  namespace           = "AWS/NetworkELB"
  period              = var.nlb_unhealthy_host_monitoring.period
  statistic           = var.nlb_unhealthy_host_monitoring.statistic
  threshold           = var.nlb_unhealthy_host_monitoring.threshold
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = each.key
  }

  alarm_description = "Network load balancer ${each.key}: unhealthy targets ${var.nlb_unhealthy_host_monitoring.comparison_operator} ${var.nlb_unhealthy_host_monitoring.threshold} over ${var.nlb_unhealthy_host_monitoring.evaluation_periods} x ${var.nlb_unhealthy_host_monitoring.period}s.${local.runbook}"
  alarm_actions     = [local.critical_topic_arn]
  ok_actions        = [local.critical_topic_arn]

  tags = var.tags
}

# EKS (Container Insights). Requires the CloudWatch observability add-on on the cluster.

resource "aws_cloudwatch_metric_alarm" "eks_node_cpu" {
  for_each = toset(var.eks_clusters)

  alarm_name          = "EKS-node-cpu-${each.key}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.eks_thresholds.evaluation_periods
  metric_name         = "node_cpu_utilization"
  namespace           = "ContainerInsights"
  period              = var.eks_thresholds.period
  statistic           = "Average"
  threshold           = var.eks_thresholds.node_cpu_percent
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = each.key
  }

  alarm_description = "EKS cluster ${each.key}: average node CPU above ${var.eks_thresholds.node_cpu_percent}% over ${var.eks_thresholds.evaluation_periods} x ${var.eks_thresholds.period}s.${local.runbook}"
  alarm_actions     = [local.warning_topic_arn]
  ok_actions        = [local.warning_topic_arn]

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "eks_node_memory" {
  for_each = toset(var.eks_clusters)

  alarm_name          = "EKS-node-memory-${each.key}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.eks_thresholds.evaluation_periods
  metric_name         = "node_memory_utilization"
  namespace           = "ContainerInsights"
  period              = var.eks_thresholds.period
  statistic           = "Average"
  threshold           = var.eks_thresholds.node_memory_percent
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = each.key
  }

  alarm_description = "EKS cluster ${each.key}: average node memory above ${var.eks_thresholds.node_memory_percent}% over ${var.eks_thresholds.evaluation_periods} x ${var.eks_thresholds.period}s.${local.runbook}"
  alarm_actions     = [local.warning_topic_arn]
  ok_actions        = [local.warning_topic_arn]

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "eks_failed_nodes" {
  for_each = toset(var.eks_clusters)

  alarm_name          = "EKS-failed-nodes-${each.key}"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "cluster_failed_node_count"
  namespace           = "ContainerInsights"
  period              = var.eks_thresholds.period
  statistic           = "Maximum"
  threshold           = var.eks_thresholds.failed_nodes
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = each.key
  }

  alarm_description = "EKS cluster ${each.key}: at least ${var.eks_thresholds.failed_nodes} node(s) failed.${local.runbook}"
  alarm_actions     = [local.critical_topic_arn]
  ok_actions        = [local.critical_topic_arn]

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "eks_pod_restarts" {
  for_each = toset(var.eks_clusters)

  alarm_name          = "EKS-pod-restarts-${each.key}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.eks_thresholds.evaluation_periods
  metric_name         = "pod_number_of_container_restarts"
  namespace           = "ContainerInsights"
  period              = var.eks_thresholds.period
  statistic           = "Sum"
  threshold           = var.eks_thresholds.pod_restarts
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = each.key
  }

  alarm_description = "EKS cluster ${each.key}: more than ${var.eks_thresholds.pod_restarts} container restarts over ${var.eks_thresholds.evaluation_periods} x ${var.eks_thresholds.period}s.${local.runbook}"
  alarm_actions     = [local.warning_topic_arn]
  ok_actions        = [local.warning_topic_arn]

  tags = var.tags
}

# EC2, Auto Scaling groups, and RDS

resource "aws_cloudwatch_metric_alarm" "ec2_cpu_high" {
  for_each = toset(var.ec2_instance_ids)

  alarm_name          = "EC2-${var.cpu_utilization_monitoring.metric_name}-${each.key}"
  comparison_operator = var.cpu_utilization_monitoring.comparison_operator
  evaluation_periods  = var.cpu_utilization_monitoring.evaluation_periods
  metric_name         = var.cpu_utilization_monitoring.metric_name
  namespace           = "AWS/EC2"
  period              = var.cpu_utilization_monitoring.period
  statistic           = var.cpu_utilization_monitoring.statistic
  threshold           = var.cpu_utilization_monitoring.threshold
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = each.key
  }

  alarm_description = "EC2 instance ${each.key}: ${var.cpu_utilization_monitoring.metric_name} ${var.cpu_utilization_monitoring.comparison_operator} ${var.cpu_utilization_monitoring.threshold} over ${var.cpu_utilization_monitoring.evaluation_periods} x ${var.cpu_utilization_monitoring.period}s.${local.runbook}"
  alarm_actions     = [local.warning_topic_arn]
  ok_actions        = [local.warning_topic_arn]

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "asg_cpu_high" {
  for_each = toset(var.asg_names)

  alarm_name          = "ASG-${var.cpu_utilization_monitoring.metric_name}-${each.key}"
  comparison_operator = var.cpu_utilization_monitoring.comparison_operator
  evaluation_periods  = var.cpu_utilization_monitoring.evaluation_periods
  metric_name         = var.cpu_utilization_monitoring.metric_name
  namespace           = "AWS/EC2"
  period              = var.cpu_utilization_monitoring.period
  statistic           = var.cpu_utilization_monitoring.statistic
  threshold           = var.cpu_utilization_monitoring.threshold
  treat_missing_data  = "notBreaching"

  dimensions = {
    AutoScalingGroupName = each.key
  }

  alarm_description = "Auto Scaling group ${each.key}: ${var.cpu_utilization_monitoring.metric_name} ${var.cpu_utilization_monitoring.comparison_operator} ${var.cpu_utilization_monitoring.threshold} over ${var.cpu_utilization_monitoring.evaluation_periods} x ${var.cpu_utilization_monitoring.period}s.${local.runbook}"
  alarm_actions     = [local.warning_topic_arn]
  ok_actions        = [local.warning_topic_arn]

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "rds_freeable_memory_low" {
  for_each = toset(var.rds_instance_ids)

  alarm_name          = "RDS-${var.freeable_memory_monitoring.metric_name}-${each.key}"
  comparison_operator = var.freeable_memory_monitoring.comparison_operator
  evaluation_periods  = var.freeable_memory_monitoring.evaluation_periods
  metric_name         = var.freeable_memory_monitoring.metric_name
  namespace           = "AWS/RDS"
  period              = var.freeable_memory_monitoring.period
  statistic           = var.freeable_memory_monitoring.statistic
  threshold           = var.freeable_memory_monitoring.threshold
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = each.key
  }

  alarm_description = "RDS instance ${each.key}: ${var.freeable_memory_monitoring.metric_name} ${var.freeable_memory_monitoring.comparison_operator} ${var.freeable_memory_monitoring.threshold} bytes over ${var.freeable_memory_monitoring.evaluation_periods} x ${var.freeable_memory_monitoring.period}s.${local.runbook}"
  alarm_actions     = [local.warning_topic_arn]
  ok_actions        = [local.warning_topic_arn]

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "rds_low_storage" {
  for_each = toset(var.rds_instance_ids)

  alarm_name          = "RDS-${var.free_storage_monitoring.metric_name}-${each.key}"
  comparison_operator = var.free_storage_monitoring.comparison_operator
  evaluation_periods  = var.free_storage_monitoring.evaluation_periods
  metric_name         = var.free_storage_monitoring.metric_name
  namespace           = "AWS/RDS"
  period              = var.free_storage_monitoring.period
  statistic           = var.free_storage_monitoring.statistic
  threshold           = var.free_storage_monitoring.threshold
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = each.key
  }

  alarm_description = "RDS instance ${each.key}: ${var.free_storage_monitoring.metric_name} ${var.free_storage_monitoring.comparison_operator} ${var.free_storage_monitoring.threshold} bytes over ${var.free_storage_monitoring.evaluation_periods} x ${var.free_storage_monitoring.period}s.${local.runbook}"
  alarm_actions     = [local.critical_topic_arn]
  ok_actions        = [local.critical_topic_arn]

  tags = var.tags
}
