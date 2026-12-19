# CloudSentinel - Splunk Enterprise Setup

## Objective

Deploy and configure Splunk Enterprise as the central
SIEM platform for CloudSentinel AWS security monitoring.

## Environment

- Splunk Enterprise: 10.9.0.3
- Operating system: Windows
- Deployment: Standalone local instance
- Splunk Add-on for AWS: 8.3.1
- Web interface: localhost:8000

## Indexes

- aws_cloudtrail
- aws_guardduty
- aws_cloudwatch
- cloudsentinel_test

## Validation

- Verified Splunk internal log ingestion.
- Verified SPL search functionality.
- Installed and enabled the AWS add-on.
- Successfully ingested three synthetic security events.
- Validated JSON field extraction.

## Security Detection

Implemented a threshold-based detection query for
potential brute-force authentication attempts.

- MITRE ATT&CK: T1110 - Brute Force
- Tactic: Credential Access
- Threshold: 5 failed attempts
- Evaluation interval: 5 minutes

### Testing Results

- Negative test: 1 failed attempt, 0 detections.
- Positive test: 6 simulated attempts, 1 detection.
- Both tests passed.

## Next Phase

Integrate AWS CloudTrail logs with Splunk using
Amazon S3, Amazon SQS and least-privilege IAM permissions.