resource "google_monitoring_alert_policy" "cpu_alert" {
  display_name = "GKE CPU Usage Alert"
  combiner     = "OR"
  conditions {
    display_name = "CPU usage > 80%"
    condition_threshold {
      filter     = "resource.type = \"k8s_container\" AND metric.type = \"kubernetes.io/container/cpu/request_utilization\""
      duration   = "60s"
      comparison = "COMPARISON_GT"
      threshold_value = 0.2
    }
  }
}