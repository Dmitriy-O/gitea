locals {
  cache_memory_metrics = {
    for cluster_id in var.cache_cluster_ids :
    "valkey_memory_${cluster_id}" => {
      title       = "Valkey memory - ${cluster_id}"
      description = "Valkey memory usage is high."
      namespace   = "AWS/ElastiCache"
      metric      = "DatabaseMemoryUsagePercentage"
      statistic   = "Maximum"
      comparison  = "GreaterThanOrEqualToThreshold"
      threshold   = var.cache_memory_threshold
      period      = 300
      evaluations = 3
      datapoints  = 2

      dimensions = {
        CacheClusterId = cluster_id
        CacheNodeId    = "0001"
      }

      missing = "missing"
    }
  }

  cache_eviction_metrics = {
    for cluster_id in var.cache_cluster_ids :
    "valkey_evictions_${cluster_id}" => {
      title       = "Valkey evictions - ${cluster_id}"
      description = "Valkey is evicting cached keys."
      namespace   = "AWS/ElastiCache"
      metric      = "Evictions"
      statistic   = "Sum"
      comparison  = "GreaterThanOrEqualToThreshold"
      threshold   = 1
      period      = 300
      evaluations = 1
      datapoints  = 1

      dimensions = {
        CacheClusterId = cluster_id
        CacheNodeId    = "0001"
      }

      missing = "notBreaching"
    }
  }
}
