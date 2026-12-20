# CloudSentinel — AWS-to-Splunk Integration

## 1. Overview

This phase extends the CloudSentinel AWS Security Monitoring
Platform by integrating AWS CloudTrail with Splunk Enterprise.

The integration provides centralized collection, indexing, and
analysis of AWS management events using an event-driven
architecture provisioned through Terraform.

### Objectives

- Collect real AWS CloudTrail security events.
- Automate log collection using S3, SNS, and SQS.
- Implement least-privilege IAM access.
- Improve ingestion reliability using a dead-letter queue.
- Enable security investigations using Splunk SPL.
- Maintain infrastructure through Infrastructure as Code (IaC).

## 2. Architecture

```mermaid
flowchart TD
    A[AWS API Activity] --> B[AWS CloudTrail]
    B --> C[Amazon S3]
    C --> D[S3 Event Notification]
    D --> E[Amazon SNS]
    E --> F[Amazon SQS]
    F --> G[Splunk Enterprise]
    F --> H[Dead-Letter Queue]
    C -->|Log File Retrieval| G
    I[IAM User and Policy] -.-> G
    G --> J[CloudSentinel AWS Index]
```

### Data Flow

1. AWS API activity generates CloudTrail events.
2. CloudTrail delivers compressed JSON log files to S3.
3. S3 detects newly created CloudTrail log files.
4. S3 publishes event notifications to Amazon SNS.
5. SNS delivers notifications to the subscribed SQS queue.
6. Splunk polls the SQS queue for notifications.
7. Splunk retrieves the corresponding log files from S3.
8. Splunk processes and indexes the CloudTrail events.
9. Successfully processed notifications are deleted from SQS.
10. Repeatedly unsuccessful messages can be moved to the DLQ.

SNS and SQS transport notifications containing information
about the S3 objects rather than the complete CloudTrail logs.

## 3. Technology Stack

| Technology | Purpose |
|---|---|
| AWS CloudTrail | AWS API activity logging |
| Amazon S3 | Centralized security log storage |
| Amazon SNS | Event notification distribution |
| Amazon SQS | Reliable notification queue |
| Amazon SQS DLQ | Failed message handling |
| AWS IAM | Authentication and authorization |
| Terraform | Infrastructure as Code |
| Splunk Enterprise | SIEM and security analytics |
| Splunk Add-on for AWS | AWS log ingestion |
| PowerShell | Infrastructure validation |
| GitHub | Version control and documentation |

## 4. Terraform Infrastructure

The following Terraform files support the integration:

| File | Purpose |
|---|---|
| sns.tf | SNS topic, policy, and subscription |
| sqs.tf | SQS queue, DLQ, and queue policy |
| s3_notifications.tf | S3 event notification configuration |
| splunk_iam.tf | Dedicated IAM user and permissions |
| locals.tf | Reusable CloudTrail log prefix |
| outputs.tf | Integration resource identifiers |

### Deployment

```powershell
terraform fmt
terraform validate
terraform plan
terraform apply
```

The Phase 8 execution plan reported:

```text
Plan: 9 to add, 0 to change, 0 to destroy.
```

The integration was designed to extend the existing
CloudSentinel infrastructure without replacing existing
Terraform-managed resources.

## 5. SNS Configuration

| Setting | Value |
|---|---|
| Topic Name | cloudsentinel-splunk-ingestion |
| Topic Type | Standard |
| Subscription Protocol | SQS |
| Raw Message Delivery | Disabled |
| Publisher | Amazon S3 |

The SNS topic receives new-object notifications from the
CloudTrail S3 bucket and forwards them to the Splunk SQS queue.

The SNS topic policy restricts S3 publishing access using
the source bucket ARN and AWS account ID.

## 6. SQS Configuration

### Primary Queue

| Setting | Value |
|---|---|
| Queue Name | cloudsentinel-splunk-cloudtrail |
| Queue Type | Standard |
| Visibility Timeout | 300 seconds |
| Message Retention | 4 days |
| Long Polling | 20 seconds |
| Server-Side Encryption | Enabled |
| Maximum Receive Count | 5 |

The primary queue buffers incoming notifications, allowing
Splunk to process them independently of CloudTrail and S3.

### Dead-Letter Queue

| Setting | Value |
|---|---|
| Queue Name | cloudsentinel-splunk-dlq |
| Message Retention | 14 days |
| Server-Side Encryption | Enabled |

The dead-letter queue isolates messages that exceed the
configured receive limit.

This allows failed ingestion attempts to be investigated
without indefinitely retrying problematic messages.

## 7. IAM Security Configuration

A dedicated IAM user was provisioned for Splunk ingestion.

IAM username:

```text
cloudsentinel-splunk-ingestion
```

The integration follows the principle of least privilege.

The intended permission scope includes:

- Reading CloudTrail log files from the designated S3 bucket.
- Retrieving the required S3 bucket information.
- Receiving messages from the designated SQS queue.
- Deleting successfully processed SQS messages.
- Retrieving SQS queue attributes.
- Managing message visibility when required.

The exact IAM permissions are maintained in splunk_iam.tf.

The SQS resource policy restricts SNS publishing access
to the CloudSentinel Splunk ingestion topic.

Administrative permissions are not required for normal
Splunk log collection.

AWS access keys, secret access keys, passwords, and
Terraform state files must not be committed to GitHub.

## 8. S3 Event Notifications

| Setting | Value |
|---|---|
| Notification ID | cloudtrail-to-splunk |
| Event Type | s3:ObjectCreated:* |
| Destination | CloudSentinel Splunk SNS topic |
| Prefix | AWSLogs/<AWS_ACCOUNT_ID>/CloudTrail/ |
| Suffix | .json.gz |

The notification filters ensure that only compressed
CloudTrail log files within the intended collection
prefix generate ingestion notifications.

CloudTrail digest files stored outside this prefix
are excluded.

Terraform explicit dependencies ensure that the SNS
topic policy and SQS subscription are configured before
the S3 notification is created.

## 9. Splunk Input Configuration

Splunk Enterprise is hosted locally on Windows.

The Splunk Add-on for AWS is configured using the
SQS-Based S3 input.

| Setting | Value |
|---|---|
| Input Name | cloudsentinel_cloudtrail |
| AWS Account | cloudsentinel-aws |
| AWS Region | us-east-1 |
| SQS Queue | cloudsentinel-splunk-cloudtrail |
| SQS Batch Size | 10 |
| Force Using DLQ | Enabled |
| S3 File Decoder | CloudTrail |
| Signature Validation | Enabled |
| Source Type | aws:cloudtrail |
| Index | cloudsentinel_aws |
| Collection Interval | 300 seconds |
| Private Endpoints | Disabled |

A dedicated Splunk index separates real AWS security
events from previously generated synthetic test data.

## 10. Infrastructure Validation

### Retrieve the SQS Queue URL

```powershell
$queueUrl = terraform output -raw splunk_cloudtrail_queue_url
```

### Verify SQS Attributes

```powershell
aws sqs get-queue-attributes --queue-url $queueUrl --attribute-names All --region us-east-1
```

The queue attribute request completed successfully.

Observed results:

| Attribute | Observed Value |
|---|---|
| Available Messages | 0 |
| In-Flight Messages | 1 |
| Delayed Messages | 0 |
| Visibility Timeout | 300 seconds |
| Long Polling | 20 seconds |
| Encryption Enabled | True |

The in-flight message indicates that a consumer retrieved
a notification from SQS.

This observation alone does not confirm successful
CloudTrail event indexing.

### Generate AWS Test Activity

```powershell
aws sts get-caller-identity
aws s3 ls
aws ec2 describe-instances --region us-east-1
```

These read-only API requests can generate CloudTrail
management events for ingestion testing.

## 11. Splunk Ingestion Verification

### Search CloudTrail Events

```spl
index=cloudsentinel_aws sourcetype=aws:cloudtrail
```

### Display Recent AWS Activity

```spl
index=cloudsentinel_aws sourcetype=aws:cloudtrail
| table _time eventName eventSource userIdentity.type sourceIPAddress awsRegion
| sort - _time
```

### Count AWS API Operations

```spl
index=cloudsentinel_aws sourcetype=aws:cloudtrail
| stats count by eventName
| sort - count
```

### Identify Unauthorized API Requests

```spl
index=cloudsentinel_aws sourcetype=aws:cloudtrail
(errorCode="*AccessDenied*" OR errorCode="*UnauthorizedOperation")
| table _time eventName errorCode sourceIPAddress userIdentity.arn
| sort - _time
```

### Validation Results

- [x] Terraform execution plan reviewed.
- [x] SQS queue accessible through AWS CLI.
- [x] SQS queue attributes verified.
- [x] Dead-letter queue configuration verified.
- [x] SNS-to-SQS resource policy verified.
- [ ] Real CloudTrail events confirmed in Splunk.
- [ ] CloudTrail SPL searches successfully validated.

The remaining checks will be completed after confirming
successful end-to-end ingestion.

## 12. Troubleshooting

### Issue 1 — Terraform Undeclared Resource

Error:

```text
Error: Reference to undeclared resource
```

Root cause:

The SQS queue policy referenced an incorrect SNS
Terraform resource name.

Incorrect reference:

```hcl
aws_sns_topic.ingestion.arn
```

Corrected reference:

```hcl
aws_sns_topic.splunk_ingestion.arn
```

Resolution:

Updated the resource reference to match the SNS topic
declared in sns.tf and reran Terraform validation
and planning.

### Issue 2 — SNS Policy Action Out of Service Scope

An earlier CloudSentinel deployment failed because
the SNS topic policy used an overly broad SNS action.

```hcl
Action = "sns:*"
```

Resolution:

Replaced the wildcard with explicit SNS topic actions
supported by the resource policy.

Service-specific publishing statements were restricted
to sns:Publish.

### Ingestion Troubleshooting Procedure

If AWS events are not visible in Splunk:

1. Verify CloudTrail logging is enabled.
2. Verify new log files are arriving in S3.
3. Verify S3 event notification filters.
4. Verify the SNS subscription.
5. Inspect SQS available and in-flight messages.
6. Inspect the dead-letter queue.
7. Verify Splunk IAM credentials and permissions.
8. Review Splunk internal logs.

```spl
index=_internal "sqs_based_s3" (ERROR OR WARNING)
| table _time host source _raw
| sort - _time
```

## 13. Reliability and Operational Benefits

- Asynchronous event-driven log collection.
- Decoupled AWS services and Splunk ingestion.
- Message buffering during temporary ingestion failures.
- Retry handling and failed-message isolation.
- Centralized security event analysis.
- Encrypted SQS message storage.
- Restricted service-to-service permissions.
- Repeatable infrastructure deployments using Terraform.

## 14. Future Improvements

- Implement CloudWatch alarms for SQS backlog.
- Monitor age of the oldest unprocessed message.
- Alert when messages enter the dead-letter queue.
- Develop Splunk security detection rules.
- Build Splunk security operations dashboards.
- Map detections to MITRE ATT&CK techniques.
- Automate Terraform validation using GitHub Actions.
- Evaluate temporary credentials and IAM role-based access.

## 15. Conclusion

The AWS-to-Splunk integration extends CloudSentinel
with an event-driven security log collection pipeline.

The project demonstrates cloud infrastructure automation,
identity and access management, reliable message processing,
SIEM integration, and operational troubleshooting.

End-to-end ingestion validation establishes the foundation
for advanced security detection and incident investigation.