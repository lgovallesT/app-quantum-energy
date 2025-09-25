#########################
# RDS (PostgreSQL)
#########################
resource "aws_cloudwatch_metric_alarm" "rds_high_cpu" {
  alarm_name          = "${local.name}-rds-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = var.rds_cpu_threshold
  alarm_description   = "RDS CPU > ${var.rds_cpu_threshold}% por 10 min"
  dimensions = {
    DBInstanceIdentifier = aws_db_instance.app.id
  }
  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
  tags          = local.tags
}

resource "aws_cloudwatch_metric_alarm" "rds_low_storage" {
  alarm_name          = "${local.name}-rds-low-storage"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  metric_name         = "FreeStorageSpace"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = var.rds_free_storage_bytes
  alarm_description   = "RDS storage < ${var.rds_free_storage_bytes} bytes"
  dimensions = {
    DBInstanceIdentifier = aws_db_instance.app.id
  }
  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
  tags          = local.tags
}

resource "aws_cloudwatch_metric_alarm" "rds_many_connections" {
  alarm_name          = "${local.name}-rds-many-connections"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "DatabaseConnections"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = var.rds_connections_threshold
  alarm_description   = "Conexiones RDS > ${var.rds_connections_threshold}"
  dimensions = {
    DBInstanceIdentifier = aws_db_instance.app.id
  }
  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
  tags          = local.tags
}

#########################
# ECS (Fargate Service)
#########################
resource "aws_cloudwatch_metric_alarm" "ecs_high_cpu" {
  alarm_name          = "${local.name}-ecs-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = 300
  statistic           = "Average"
  threshold           = var.ecs_cpu_threshold
  alarm_description   = "ECS CPU > ${var.ecs_cpu_threshold}% por 10 min"
  dimensions = {
    ClusterName = aws_ecs_cluster.app.name
    ServiceName = aws_ecs_service.app.name
  }
  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
  tags          = local.tags
}

resource "aws_cloudwatch_metric_alarm" "ecs_high_memory" {
  alarm_name          = "${local.name}-ecs-high-memory"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "MemoryUtilization"
  namespace           = "AWS/ECS"
  period              = 300
  statistic           = "Average"
  threshold           = var.ecs_mem_threshold
  alarm_description   = "ECS RAM > ${var.ecs_mem_threshold}% por 10 min"
  dimensions = {
    ClusterName = aws_ecs_cluster.app.name
    ServiceName = aws_ecs_service.app.name
  }
  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
  tags          = local.tags
}

# (Opcional) alarma si no hay tasks RUNNING
resource "aws_cloudwatch_metric_alarm" "ecs_running_zero" {
  alarm_name          = "${local.name}-ecs-running-zero"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  metric_name         = "RunningTaskCount"
  namespace           = "ECS/ContainerInsights"
  period              = 60
  statistic           = "Minimum"
  threshold           = 1
  alarm_description   = "ECS service sin tareas RUNNING"
  dimensions = {
    ClusterName = aws_ecs_cluster.app.name
    ServiceName = aws_ecs_service.app.name
  }
  # Container Insights debe estar activo para esta métrica
  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
  tags          = local.tags
}

#########################
# ALB
#########################
resource "aws_cloudwatch_metric_alarm" "alb_5xx" {
  alarm_name          = "${local.name}-alb-5xx"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  statistic           = "Sum"
  threshold           = var.alb_5xx_threshold
  alarm_description   = "Más de ${var.alb_5xx_threshold} respuestas 5XX (targets) en 5 min"
  dimensions = {
    LoadBalancer = aws_lb.app.arn_suffix
  }
  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
  tags          = local.tags
}

resource "aws_cloudwatch_metric_alarm" "alb_target_rt_p95" {
  alarm_name          = "${local.name}-alb-target-rt-p95"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "TargetResponseTime"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  extended_statistic  = "p95"
  threshold           = var.alb_target_rt_p95_ms / 1000 # metric in seconds
  alarm_description   = "P95 TargetResponseTime > ${var.alb_target_rt_p95_ms} ms"
  dimensions = {
    LoadBalancer = aws_lb.app.arn_suffix
  }
  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
  tags          = local.tags
}
resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${local.name}-dashboard"

  dashboard_body = jsonencode({
    widgets = [
      # Fila 1: Estado general
      {
        "type": "text", "x": 0, "y": 0, "width": 24, "height": 2,
        "properties": { "markdown": "# ${local.name} – Overview\n**App**: ${local.name}\n**Env**: ${var.env}\n" }
      },

      # Fila 2: ALB 5XX + Latencia
      {
        "type": "metric", "x": 0, "y": 2, "width": 12, "height": 6,
        "properties": {
          "title": "ALB Target 5XX (Sum)",
          "metrics": [
            [ "AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", aws_lb.app.arn_suffix, { "stat": "Sum" } ]
          ],
          "region": var.region,
          "view": "timeSeries",
          "stacked": false,
          "period": 300
        }
      },
      {
        "type": "metric", "x": 12, "y": 2, "width": 12, "height": 6,
        "properties": {
          "title": "ALB TargetResponseTime p95 (s)",
          "metrics": [
            [ { "expression": "P95", "label": "p95", "id": "e1", "region": var.region } ],
            [ "AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", aws_lb.app.arn_suffix, { "stat": "p95", "id": "P95" } ]
          ],
          "region": var.region,
          "yAxis": { "left": { "min": 0 } },
          "view": "timeSeries",
          "period": 300
        }
      },

      # Fila 3: ECS CPU/Mem
      {
        "type": "metric", "x": 0, "y": 8, "width": 12, "height": 6,
        "properties": {
          "title": "ECS CPU Utilization (%)",
          "metrics": [
            [ "AWS/ECS", "CPUUtilization", "ClusterName", aws_ecs_cluster.app.name, "ServiceName", aws_ecs_service.app.name, { "stat": "Average" } ]
          ],
          "region": var.region,
          "view": "timeSeries",
          "period": 300
        }
      },
      {
        "type": "metric", "x": 12, "y": 8, "width": 12, "height": 6,
        "properties": {
          "title": "ECS Memory Utilization (%)",
          "metrics": [
            [ "AWS/ECS", "MemoryUtilization", "ClusterName", aws_ecs_cluster.app.name, "ServiceName", aws_ecs_service.app.name, { "stat": "Average" } ]
          ],
          "region": var.region,
          "view": "timeSeries",
          "period": 300
        }
      },

      # Fila 4: RDS CPU + Storage + Connections
      {
        "type": "metric", "x": 0, "y": 14, "width": 8, "height": 6,
        "properties": {
          "title": "RDS CPU (%)",
          "metrics": [
            [ "AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", aws_db_instance.app.id, { "stat": "Average" } ]
          ],
          "region": var.region,
          "view": "timeSeries",
          "period": 300
        }
      },
      {
        "type": "metric", "x": 8, "y": 14, "width": 8, "height": 6,
        "properties": {
          "title": "RDS FreeStorage (GB)",
          "metrics": [
            [ { "expression": "m1/1073741824", "label": "FreeStorage GB", "id": "e1" } ],
            [ "AWS/RDS", "FreeStorageSpace", "DBInstanceIdentifier", aws_db_instance.app.id, { "stat": "Average", "id": "m1" } ]
          ],
          "region": var.region,
          "view": "timeSeries",
          "yAxis": { "left": { "min": 0 } },
          "period": 300
        }
      },
      {
        "type": "metric", "x": 16, "y": 14, "width": 8, "height": 6,
        "properties": {
          "title": "RDS Connections",
          "metrics": [
            [ "AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", aws_db_instance.app.id, { "stat": "Average" } ]
          ],
          "region": var.region,
          "view": "timeSeries",
          "period": 300
        }
      }
    ]
  })
}

resource "aws_sns_topic" "alerts" {
  name = "${local.name}-alerts"
  tags = local.tags
}

# Suscripciones por email (confirma el email desde tu inbox)
resource "aws_sns_topic_subscription" "alerts_emails" {
  for_each  = toset(var.alert_emails)
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = "ovalles.gabriel@gmail.com"
}
