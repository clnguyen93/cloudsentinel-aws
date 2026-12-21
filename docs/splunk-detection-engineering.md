# CloudSentinel - Splunk Detection Engineering

## Overview

Phase 9 implements custom security detection rules and a centralized
SOC dashboard in Splunk Enterprise using AWS CloudTrail events.

## Data Source

- Index: aws_cloudtrail
- Sourcetype: aws:cloudtrail
- Environment: Splunk Enterprise on Windows
- Ingestion: CloudTrail, S3, SNS, SQS, IAM
- AWS infrastructure managed through Terraform

## Detection Rules

| ID | Detection | Severity |
|---|---|---|
| CS-001 | Failed console login | Medium |
| CS-002 | Repeated login failures | High |
| CS-003 | Unauthorized API activity | Medium |
| CS-004 | Root account activity | High |
| CS-005 | IAM user creation | Medium |
| CS-006 | IAM access key creation | High |
| CS-007 | IAM privilege changes | High |
| CS-008 | CloudTrail configuration tampering | Critical |

## Alerting Configuration

Event-based alerts are scheduled every 15 minutes.

- Cron: */15 * * * *
- Index-time search window: Previous 15 minutes
- Event-time range: All time
- Trigger condition: Number of results greater than zero
- Trigger action: Add to Triggered Alerts
- CS-002 is maintained as a threat-hunting report.

## SOC Dashboard

The CloudSentinel SOC dashboard provides visibility into:

- Total AWS API activity
- Unauthorized API requests
- Failed console logins
- Root account activity
- Sensitive IAM configuration changes
- CloudTrail configuration changes
- API activity over time
- Top AWS services and operations
- Recent security-relevant activity

Dashboard source: splunk/dashboards/cloudsentinel-soc.xml

## Validation Checklist

- [ ] Live CloudTrail events verified
- [ ] Eight SPL detection searches reviewed
- [ ] Repeated login failure positive test passed
- [ ] Repeated login failure negative test passed
- [ ] Unauthorized API filtering test passed
- [ ] Scheduled alert notification test passed
- [ ] SOC dashboard validated
- [ ] Terraform configuration drift checked

## Investigation Workflow

1. Review the detection.
2. Identify the associated AWS identity.
3. Investigate source addresses and API activity.
4. Establish an event timeline.
5. Determine whether the activity was authorized.
6. Document findings and recommended response.

## Known Limitations

- GuardDuty and CloudWatch ingestion into Splunk are not in scope.
- Detections require tuning to reduce false positives.
- Scheduled searches require an alert-capable Splunk license.
- The Windows workstation must remain online.
- Repeated login failures use fixed five-minute time buckets.
- Synthetic tests validate search logic, not actual AWS threats.
- Missed alert schedules and duplicate delivery require additional production reliability controls.
