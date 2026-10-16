output "sns_topic_arn" {
  description = "ARN of the default alerts SNS topic."
  value       = aws_sns_topic.ec2_alerts.arn
}

output "critical_sns_topic_arn" {
  description = "ARN of the critical alerts SNS topic, or null when critical alarms use the default topic."
  value       = try(aws_sns_topic.critical[0].arn, null)
}

output "alarm_names" {
  description = "Names of all alarms created, grouped by resource type."
  value = {
    clb_unhealthy_hosts = [for a in aws_cloudwatch_metric_alarm.clb_unhealthy_hosts : a.alarm_name]
    clb_latency         = [for a in aws_cloudwatch_metric_alarm.clb_latency_monitoring : a.alarm_name]
    clb_server_errors   = [for a in aws_cloudwatch_metric_alarm.clb_server_error_monitoring : a.alarm_name]
    ec2_cpu             = [for a in aws_cloudwatch_metric_alarm.ec2_cpu_high : a.alarm_name]
    asg_cpu             = [for a in aws_cloudwatch_metric_alarm.asg_cpu_high : a.alarm_name]
    rds_freeable_memory = [for a in aws_cloudwatch_metric_alarm.rds_freeable_memory_low : a.alarm_name]
    rds_free_storage    = [for a in aws_cloudwatch_metric_alarm.rds_low_storage : a.alarm_name]
  }
}
