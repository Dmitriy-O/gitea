output "budget_id" {
  description = "AWS Budget ID"
  value       = aws_budgets_budget.this.id
}

output "budget_name" {
  description = "AWS Budget name"
  value       = aws_budgets_budget.this.name
}

output "monthly_limit_usd" {
  description = "Monthly budget limit in USD"
  value       = tonumber(aws_budgets_budget.this.limit_amount)
}
