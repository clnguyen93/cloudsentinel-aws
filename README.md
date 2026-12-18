# cloudsentinel-aws
Cloud-native security monitoring and incident detection platform built using AWS, Terraform and Python.
### AWS CloudTrail – Security Auditing

Implemented multi-region AWS CloudTrail logging using Terraform to capture read and write management events across the AWS environment.

**Security features:**

- Centralized audit log delivery to encrypted Amazon S3 storage.
- Global AWS service event monitoring.
- Log file integrity validation.
- Restricted S3 bucket permissions using service principals and SourceArn conditions.
- Automated log retention through S3 lifecycle policies.
- Foundation for future Splunk SIEM integration.


### Amazon GuardDuty – Threat Detection

Implemented Amazon GuardDuty using Terraform to identify suspicious activity, unauthorized access, and potential security threats within the AWS environment.

**Security features:**

- Continuous monitoring of foundational AWS security data sources.
- Intelligent threat detection and anomaly analysis.
- Configured finding publication frequency for security event notifications.
- Managed optional protection plans using Terraform for cost optimization.
- Generated and investigated sample security findings to validate functionality.
- Established the foundation for automated alerting and Splunk SIEM integration.