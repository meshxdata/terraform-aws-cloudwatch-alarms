variable "ec2_alert_sns_topic" {
  type = object({
    name   = string
    emails = list(string)
  })
  description = "SNS topic to create for alarm notifications: its name and the email addresses to subscribe."

  validation {
    condition     = length(var.ec2_alert_sns_topic.name) > 0 && length(var.ec2_alert_sns_topic.name) <= 256
    error_message = "ec2_alert_sns_topic.name must be between 1 and 256 characters."
  }
}

variable "critical_alert_sns_topic" {
  type = object({
    name            = string
    emails          = optional(list(string), [])
    https_endpoints = optional(list(string), [])
  })
  description = "Optional separate topic for critical alarms that page, with email and HTTPS (for example PagerDuty or Opsgenie) subscriptions. When null, critical alarms go to ec2_alert_sns_topic."
  default     = null

  validation {
    condition     = var.critical_alert_sns_topic == null || alltrue([for u in var.critical_alert_sns_topic.https_endpoints : can(regex("^https://", u))])
    error_message = "critical_alert_sns_topic.https_endpoints must all start with https://."
  }
}

variable "runbook_url" {
  type        = string
  description = "Optional runbook link added to every alarm description and to the alarm's runbook_url."
  default     = null
}

variable "application_load_balancers" {
  type        = list(string)
  description = "Application Load Balancers to monitor, as ARN suffixes such as app/name/0123456789abcdef."
  default     = []
}

variable "network_load_balancers" {
  type        = list(string)
  description = "Network Load Balancers to monitor, as ARN suffixes such as net/name/0123456789abcdef."
  default     = []
}

variable "eks_clusters" {
  type        = list(string)
  description = "EKS cluster names to monitor with Container Insights. The cluster needs the CloudWatch observability add-on."
  default     = []
}

variable "alb_monitoring" {
  type = object({
    target_5xx_threshold         = number
    target_response_time_seconds = number
    period                       = number
    evaluation_periods           = number
  })
  description = "Thresholds for Application Load Balancer target errors and response time."
  default = {
    target_5xx_threshold         = 10
    target_response_time_seconds = 1
    period                       = 300
    evaluation_periods           = 1
  }
}

variable "nlb_unhealthy_host_monitoring" {
  type = object({
    comparison_operator = string
    evaluation_periods  = number
    period              = number
    statistic           = string
    threshold           = number
  })
  description = "Thresholds for unhealthy targets on Network Load Balancers."
  default = {
    comparison_operator = "GreaterThanOrEqualToThreshold"
    evaluation_periods  = 1
    period              = 60
    statistic           = "Average"
    threshold           = 1
  }
}

variable "eks_thresholds" {
  type = object({
    period              = number
    evaluation_periods  = number
    node_cpu_percent    = number
    node_memory_percent = number
    failed_nodes        = number
    pod_restarts        = number
  })
  description = "Thresholds for EKS node CPU and memory, failed nodes, and pod restarts."
  default = {
    period              = 300
    evaluation_periods  = 2
    node_cpu_percent    = 80
    node_memory_percent = 85
    failed_nodes        = 1
    pod_restarts        = 5
  }
}

variable "kms_key_id" {
  type        = string
  description = "KMS key ID or ARN to encrypt the SNS topic. Null uses the AWS managed key."
  default     = null
}

variable "classic_load_balancers" {
  type        = list(string)
  description = "Classic Load Balancer names to monitor for unhealthy hosts, latency and 5XX errors."
  default     = []
}

variable "ec2_instance_ids" {
  type        = list(string)
  description = "EC2 instance IDs to monitor for CPU utilization."
  default     = []
}

variable "asg_names" {
  type        = list(string)
  description = "Auto Scaling group names to monitor for CPU utilization."
  default     = []
}

variable "rds_instance_ids" {
  type        = list(string)
  description = "RDS DB instance identifiers to monitor for freeable memory and free storage."
  default     = []
}

variable "unhealthy_host_monitoring" {
  type = object({
    comparison_operator = string
    evaluation_periods  = number
    metric_name         = string
    period              = number
    statistic           = string
    threshold           = number
  })
  description = "Alarm settings for unhealthy hosts on Classic Load Balancers."
  default = {
    comparison_operator = "GreaterThanOrEqualToThreshold"
    evaluation_periods  = 1
    metric_name         = "UnHealthyHostCount"
    period              = 60
    statistic           = "Average"
    threshold           = 1
  }
}

variable "latency_monitoring" {
  type = object({
    comparison_operator = string
    evaluation_periods  = number
    metric_name         = string
    period              = number
    statistic           = string
    threshold           = number
  })
  description = "Alarm settings for Classic Load Balancer latency, in seconds."
  default = {
    comparison_operator = "GreaterThanThreshold"
    evaluation_periods  = 1
    metric_name         = "Latency"
    period              = 60
    statistic           = "Average"
    threshold           = 0.5
  }
}

variable "server_error_monitoring" {
  type = object({
    comparison_operator = string
    evaluation_periods  = number
    metric_name         = string
    period              = number
    statistic           = string
    threshold           = number
  })
  description = "Alarm settings for 5XX errors from Classic Load Balancers."
  default = {
    comparison_operator = "GreaterThanThreshold"
    evaluation_periods  = 1
    metric_name         = "HTTPCode_ELB_5XX_Count"
    period              = 300
    statistic           = "Sum"
    threshold           = 0
  }
}

variable "cpu_utilization_monitoring" {
  type = object({
    comparison_operator = string
    evaluation_periods  = number
    metric_name         = string
    period              = number
    statistic           = string
    threshold           = number
  })
  description = "Alarm settings for EC2 instance and Auto Scaling group CPU utilization, in percent."
  default = {
    comparison_operator = "GreaterThanThreshold"
    evaluation_periods  = 2
    metric_name         = "CPUUtilization"
    period              = 300
    statistic           = "Average"
    threshold           = 80
  }
}

variable "freeable_memory_monitoring" {
  type = object({
    comparison_operator = string
    evaluation_periods  = number
    metric_name         = string
    period              = number
    statistic           = string
    threshold           = number
  })
  description = "Alarm settings for RDS freeable memory, in bytes."
  default = {
    comparison_operator = "LessThanThreshold"
    evaluation_periods  = 2
    metric_name         = "FreeableMemory"
    period              = 300
    statistic           = "Average"
    threshold           = 200000000
  }
}

variable "free_storage_monitoring" {
  type = object({
    comparison_operator = string
    evaluation_periods  = number
    metric_name         = string
    period              = number
    statistic           = string
    threshold           = number
  })
  description = "Alarm settings for RDS free storage space, in bytes."
  default = {
    comparison_operator = "LessThanThreshold"
    evaluation_periods  = 2
    metric_name         = "FreeStorageSpace"
    period              = 300
    statistic           = "Average"
    threshold           = 2000000000
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to the SNS topic and every alarm."
  default     = {}
}
