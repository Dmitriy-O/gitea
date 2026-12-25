locals {
  dashboard_widgets = [
    for index, key in sort(keys(local.metrics)) : {
      type   = "metric"
      x      = (index % 2) * 12
      y      = 12 + floor(index / 2) * 6
      width  = 12
      height = 6

      properties = {
        title   = local.metrics[key].title
        region  = local.region
        view    = "timeSeries"
        stacked = false
        period  = local.metrics[key].period
        stat    = local.metrics[key].statistic

        metrics = [
          concat(
            [
              local.metrics[key].namespace,
              local.metrics[key].metric
            ],
            flatten([
              for name, value in local.metrics[key].dimensions :
              [name, value]
            ])
          )
        ]

        annotations = {
          horizontal = [
            {
              label = "Alarm threshold"
              value = local.metrics[key].threshold
              color = "#d62728"
            }
          ]
        }
      }
    }
  ]
}

resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = "${local.name_prefix}-operations"

  dashboard_body = jsonencode({
    start          = "-PT6H"
    periodOverride = "inherit"
    widgets        = concat(local.overview_widgets, local.dashboard_widgets)
  })
}
