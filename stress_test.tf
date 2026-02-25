data "google_client_config" "default" {}

provider "kubernetes" {
  host                   = "https://${module.kubernetes.endpoint}"
  token                  = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(module.kubernetes.ca_certificate)
}

resource "kubernetes_pod" "stress_test" {
  metadata {
    name = "radek-automated-stress"
  }
  spec {
    container {
      name  = "stress"
      image = "polinux/stress-ng"
      resources {
        requests = {
          cpu = "10m" 
        }
      }
      args = ["--cpu", "4", "--timeout", "1000s"]
    }
  }
}