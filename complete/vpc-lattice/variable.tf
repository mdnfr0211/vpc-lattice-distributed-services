variable "region" {
  description = "AWS region where the provider will operate"
  type        = string
  default     = "ap-southeast-1"
}

variable "account_ids" {
  description = "List of allowed AWS account IDs to prevent you from mistakenly using an incorrect one"
  type        = list(number)
}

# variable "accepter_account_ids" {
#   description = "List of Account IDs for which the Service Network to be Shared"
#   type        = list(any)
# }
