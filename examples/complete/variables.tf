variable "location" {
  description = "Azure region of the example resources."
  type        = string
  default     = "westeurope"
}

variable "app_url" {
  description = "Public URL of the application that the availability test checks."
  type        = string
  default     = "https://app.example.com/"
}

variable "oncall_email" {
  description = "Email address that receives alerts."
  type        = string
  default     = "oncall@example.com"
}
