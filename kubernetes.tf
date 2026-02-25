locals {
  region  = "us-central1"
}

resource "google_kms_crypto_key_iam_binding" "container-database-key" {
  crypto_key_id = google_kms_crypto_key.container-database-key.id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"

  members = [
    "serviceAccount:service-${data.google_project.project.number}@container-engine-robot.iam.gserviceaccount.com",
  ]
}

resource "google_kms_key_ring" "keyring" {
  name     = "monitoring-keyring"
  location = "us-central1"
}

resource "google_kms_crypto_key" "container-database-key" {
  name     = "monitoring-key"
  key_ring = google_kms_key_ring.keyring.id
}

data "google_project" "project" {}

module "kubernetes" {
  source     = "terraform-google-modules/kubernetes-engine/google//modules/beta-public-cluster"
  version    = "38.1.0"
  project_id = "global-calling-488012-r8"

  name     = "monitoring-cluster"
  regional = true
  region  = "us-central1"
  zones = ["us-central1-a"]

  network           = "default"
  subnetwork        = "default"
  ip_range_pods     = "" 
  ip_range_services = ""
  create_service_account      = true
  service_account_name        = "monitoring-gke-sa"
  deletion_protection         = true
  grant_registry_access       = true
  enable_secret_manager_addon = true
  remove_default_node_pool    = true
  gateway_api_channel         = "CHANNEL_STANDARD"

  node_pools = [
    {
      name            = "orchestrator-node-pool"
      total_min_count = 1
      total_max_count = 1
      initial_node_count = 0
      machine_type    = "e2-medium"
    },
    {
      name            = "gitlab-runner-node-pool"
      total_max_count = 3
      total_min_count = 0
      machine_type    = "n2-standard-8"
      spot = true
    }
  ]
  node_pools_tags = {
    orchestrator-node-pool = [
      "gitlab-runner-init"
    ]
    gitlab-runner-node-pool = [
      "gitlab-runner"
    ]
  }
  // kubernetes labels
  node_pools_labels = {
    orchestrator-node-pool = {
      role = "gitlab-runner-init"
    }
    gitlab-runner-node-pool = {
      role = "gitlab-runner"
    }
  }
  // standard labels
  node_pools_resource_labels = {
    orchestrator-node-pool = {
    }
  }

  node_pools_taints = {
    all = []

    orchestrator-node-pool = [
    ]
    gitlab-runner-node-pool = [
      {
        key    = "role"
        value  = "gitlab-runner"
        effect = "NO_SCHEDULE"
      }
    ]
  }

  database_encryption = [
    {
      state    = "ENCRYPTED",
      key_name = google_kms_crypto_key.container-database-key.id
    }
  ]
}

