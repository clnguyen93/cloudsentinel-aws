# INC-001 — AWS CloudTrail Ingestion Interruption

## 1. Incident summary

| Field | Details |
| --- | --- |
| Incident ID | INC-001 |
| Project | CloudSentinel — AWS Security Monitoring Platform |
| Incident type | Security telemetry ingestion interruption |
| Environment | AWS / Splunk Enterprise on Windows (portfolio lab) |
| Severity | SEV-2 / High — proposed for loss of security monitoring coverage |
| Detected | 2026-12-21, approximately 16:14 CST |
| Last known successful indexing before interruption | 2026-12-19, 21:16:08 CST |
| Collector restarted | 2026-12-21, 16:38:30 CST |
| Recovery verified | 2026-12-21, approximately 16:45–16:46 CST |
| Status | Mitigated — root cause and completeness validation pending |
| Affected components | Splunk Add-on for AWS, SQS-based S3 input, CloudTrail security detections |
| AWS region | us-east-1 (ingestion infrastructure) |
| Time zone | Central Standard Time (CST, UTC−06:00), unless specified |

### Executive summary

On December 21, 2026, an ingestion health check identified that AWS CloudTrail events had not been indexed by Splunk since December 19. AWS CloudTrail was still logging and delivering files to S3, but approximately 422 messages were waiting in the Splunk ingestion SQS queue, with no messages in flight at the time of inspection.

The configured Splunk input appeared active in the UI, although its internal logs showed that the modular input had exited on December 19 and had not recorded subsequent activity until recovery. The input was restarted by disabling and re-enabling it. Splunk resumed processing CloudTrail files, drained the visible SQS backlog and indexed 2,162 events within the recovery search window.

One message remained in the dead-letter queue (DLQ). Inspection identified it as an S3 test notification rather than a CloudTrail log-object notification. The underlying reason why the modular input stopped running remains unconfirmed.

## 2. Affected architecture

```mermaid
flowchart LR
    A[AWS CloudTrail] --> B[S3 security logs]
    B -->|ObjectCreated notification| C[SNS ingestion topic]
    C --> D[SQS ingestion queue]
    D -->|Receive failures| E[Dead-letter queue]
    D -->|Poll notification| F[Splunk AWS add-on]
    B -->|Retrieve log file| F
    F --> G[aws_cloudtrail index]
    G --> H[SOC detections and dashboard]
```

The main queue carries notifications identifying S3 objects, not the CloudTrail event records themselves. Splunk retrieves the referenced log files from S3 and indexes their records.

| Component | Configuration |
| --- | --- |
| CloudTrail trail | `cloudsentinel-trail` |
| S3 notification filter | CloudTrail object prefix ending in `AWSLogs/<AWS_ACCOUNT_ID>/CloudTrail/`; suffix `.json.gz` |
| SNS topic | `cloudsentinel-splunk-ingestion` |
| Main SQS queue | `cloudsentinel-splunk-cloudtrail` |
| Main queue retention | 345,600 seconds (4 days) |
| SQS visibility timeout | 300 seconds |
| SQS long polling | 20 seconds |
| SQS encryption | SQS-managed server-side encryption enabled |
| Maximum receive count | 5 before redrive under the configured policy |
| Dead-letter queue | `cloudsentinel-splunk-dlq`; configured retention 14 days |
| Splunk input | `cloudsentinel_cloudtrail` |
| Input type | SQS-Based S3 |
| File decoder | CloudTrail |
| Splunk polling interval setting | 300 seconds |
| SQS batch size | 10 |
| SNS signature validation / DLQ enforcement | Enabled |
| Splunk index / sourcetype | `aws_cloudtrail` / `aws:cloudtrail` |

## 3. Impact and scope

- CloudTrail security telemetry was unavailable for timely analysis in Splunk during an approximately 43-hour gap in observed indexing.
- CloudTrail-backed SOC dashboards and scheduled detections could have missed or delayed alerts for root account activity, authentication failures, unauthorized API activity, IAM changes and CloudTrail tampering.
- The main queue accumulated approximately 422 notifications. A notification count is not equivalent to an event count: one log object can contain multiple CloudTrail records.
- The AWS logging and delivery path remained operational at the time of inspection. No evidence of an AWS-wide outage or interruption in CloudTrail-to-S3 delivery was found.
- No malicious activity, permanent data loss or alert completeness was established by this investigation. Full reconciliation against the source logs is still required.

## 4. Incident timeline

All times below use CST. Times are from screenshots and log entries; where only an approximate time was available, the timeline says so.

| Date | Time | Observation or action |
| --- | --- | --- |
| Dec 19 | 21:15:09 | Most recent pre-interruption CloudTrail event timestamp found in Splunk. |
| Dec 19 | 21:16:08 | Last known pre-interruption event indexing; collector also logged successful submission for indexing. |
| Dec 19 | 21:21:49 | Last recorded input activity: `Modular input exited.` No subsequent collector activity was found before recovery. |
| Dec 21 | ~16:14 | A last-four-hours CloudTrail search returned zero events. All-time search returned 528 events. |
| Dec 21 | ~16:15 | Freshness search reported 2,579.20 minutes since the last indexing activity (about 43 hours). |
| Dec 21 | ~16:17 | CloudTrail status confirmed logging was enabled; recent S3 delivery at 16:13:20 and CloudWatch Logs delivery at 16:15:29. |
| Dec 21 | ~16:17 | SQS inspection returned approximately 422 visible messages, zero in flight and zero delayed. |
| Dec 21 | ~16:18–16:33 | Verified input was active in UI, reviewed AWS add-on and splunkd logs, and checked KV Store (ready). |
| Dec 21 | 16:38:30 | After input restart, collector acquired its lock and logged `Modular input started.` |
| Dec 21 | 16:38:32 | Collector logged `Data input started.` |
| Dec 21 | 16:38:37 | Collector began processing CloudTrail files from S3. |
| Dec 21 | 16:41:11 | Collector logged `Sent data for indexing.` for a recent log file. |
| Dec 21 | ~16:44 | Main queue reported zero visible and zero in-flight messages. |
| Dec 21 | 16:45:43 | Recovery search found 2,162 indexed event rows and 2,161 distinct event IDs. |
| Dec 21 | 16:46:14 | All-time count reached 2,690; latest index time was 16:45:18 and freshness was 0.92 minutes. |
| Dec 21 | After recovery | DLQ inspection found one message containing an S3 test notification. |

**Duration:** Approximately 43 hours and 22 minutes elapsed between the last known pre-interruption indexing and collector restart. Recovery was verified approximately 32 minutes after detection. These represent observed timing, not a confirmed exact failure onset or detection SLA.

## 5. Detection and troubleshooting

### 5.1 Verify ingestion freshness in Splunk

Run in Search & Reporting with the time picker set to **All time**:

```spl
index=aws_cloudtrail sourcetype=aws:cloudtrail
| stats count AS total_events
    max(_time) AS last_event
    max(_indextime) AS last_indexed
| eval minutes_since_ingestion=round((now()-last_indexed)/60,2)
| convert ctime(last_event) ctime(last_indexed)
```

Before recovery, Splunk contained 528 events and reported a freshness gap of 2,579.20 minutes. This established that no additional matching events had recently been indexed.

### 5.2 Verify the upstream AWS logging and notification path

Run from the Terraform repository in PowerShell:

```powershell
aws cloudtrail get-trail-status --name cloudsentinel-trail --region us-east-1

$queueUrl = terraform output -raw splunk_cloudtrail_queue_url
aws sqs get-queue-attributes --queue-url $queueUrl --attribute-names All --region us-east-1
```

CloudTrail reported `IsLogging: true` with recent delivery timestamps. SQS reported approximately 422 visible messages and no in-flight messages. Together, these observations indicated that the upstream pipeline was delivering notifications but that the downstream consumer was not draining the queue.

### 5.3 Inspect Splunk internal logs

Search the input-specific logs:

```spl
index=_internal source="*splunk_ta_aws_aws_sqs_based_s3_cloudsentinel_cloudtrail.log*"
| table _time _raw
| sort - _time
| head 20
```

The last pre-recovery entry was:

```text
2026-12-19 21:21:49,013 level=INFO ... message="Modular input exited."
```

Search Splunk's process and input scheduling logs:

```spl
index=_internal source="*splunkd.log*"
(component=ModularInputs OR component=ExecProcessor)
("aws_sqs_based_s3" OR "cloudsentinel_cloudtrail" OR "Splunk_TA_aws")
| table _time log_level component _raw
| sort - _time
```

Other findings:

- Splunk's UI showed the input as active, which did not establish that the collector process was running.
- The AWS add-on inspector had reported an HTTP 503 while reading checkpoint information.
- A subsequent KV Store status check returned `ready`:

  ```powershell
  & "C:\Program Files\Splunk\bin\splunk.exe" show kvstore-status
  ```

- OpenTelemetry metrics export reported `StatusCode.UNAVAILABLE` for a local endpoint. Similar messages were present while CloudTrail ingestion was working, so they were not established as the cause of the interruption.

### 5.4 Restore the input

The Splunk SQS-Based S3 input was disabled and re-enabled to restart its collector. No AWS infrastructure or IAM changes were required for the observed recovery.

The input logs subsequently showed:

```text
2026-12-21 16:38:30,993 ... Acquired lock
2026-12-21 16:38:30,994 ... Modular input started.
2026-12-21 16:38:32,477 ... Data input started.
2026-12-21 16:41:11,341 ... Sent data for indexing.
```

## 6. Root cause analysis

| Category | Finding |
| --- | --- |
| Confirmed failure mode | Splunk stopped indexing CloudTrail events while SQS notifications accumulated. The collector's logs ended with a modular input exit and resumed after the input restart. |
| Affected layer | Downstream collection / ingestion on the Splunk host. |
| Root cause | Undetermined. The available evidence does not establish why the modular input exited or failed to resume. |
| Recovery mechanism | Restarting the configured Splunk input restored processing. |
| Unconfirmed contributing factors | Windows host sleep or interruption, Splunk service lifecycle, modular input scheduling or add-on runtime behavior. Investigate before assigning causality. |
| Separate observations | KV Store checkpoint errors and OpenTelemetry export failures were observed, but no causal connection was demonstrated. |

An INFO-level exit message alone does not prove the process crashed. The important failure symptom was the absence of subsequent successful collection while notifications continued accumulating.

## 7. Recovery validation

### 7.1 Compare before and after

| Metric | Before mitigation | After mitigation |
| --- | ---: | ---: |
| Total indexed CloudTrail event rows | 528 | 2,690 |
| Main SQS messages visible (approx.) | 422 | 0 |
| Main SQS messages in flight (approx.) | 0 | 0 |
| Recently indexed rows during recovery | — | 2,162 |
| Distinct event IDs in recovery search | — | 2,161 |
| Minutes since last indexing activity | 2,579.20 | 0.92 |

Recovery search (time picker: All time):

```spl
index=aws_cloudtrail sourcetype=aws:cloudtrail
_index_earliest=-30m _index_latest=now
| stats count AS recovered_events
    dc(eventID) AS unique_events
    min(_time) AS oldest_event
    max(_time) AS newest_event
| convert ctime(oldest_event) ctime(newest_event)
```

At approximately 16:45 CST this search returned:

- Oldest event: December 19, 2026, 21:19:01 CST
- Newest event: December 21, 2026, 16:40:10 CST
- Indexed rows: 2,162
- Distinct event IDs: 2,161

The search includes both backfilled events and newly generated events indexed during recovery. The one-row difference warrants checking for duplicates or missing event IDs; it is not proof of a duplicate by itself.

### 7.2 Historical latency baseline

Before recovery, an all-time search of the initial 528 events produced these results:

| Metric | Delay |
| --- | ---: |
| Median event-to-index latency | 245 seconds (4m 5s) |
| P95 event-to-index latency | 3,006 seconds (50m 6s) |
| Maximum event-to-index latency | 3,120 seconds (52m) |

```spl
index=aws_cloudtrail sourcetype=aws:cloudtrail
| eval delay_seconds=_indextime-_time
| stats count median(delay_seconds) AS median_delay
    perc95(delay_seconds) AS p95_delay
    max(delay_seconds) AS max_delay
```

These measurements represent end-to-end event-to-index latency, including upstream delivery and collection delays, not SQS-only processing time. The 0.92-minute post-recovery metric is ingestion freshness, not per-event latency. Measure steady-state latency again after the backlog has cleared.

### 7.3 Dead-letter queue validation

```powershell
$dlqUrl = terraform output -raw splunk_dlq_url
aws sqs get-queue-attributes --queue-url $dlqUrl --attribute-names ApproximateNumberOfMessages ApproximateNumberOfMessagesNotVisible --region us-east-1
```

The DLQ reported one visible message and no messages in flight. Inspection of its nested SNS message revealed the following sanitized payload excerpt:

```json
{
  "Service": "Amazon S3",
  "Event": "s3:TestEvent",
  "Time": "2026-12-19T23:45:04.495Z"
}
```

The message was an S3 test notification, not a CloudTrail log-object notification. It contained no normal log-object reference for Splunk to retrieve. Its format is a plausible reason for the failed processing, although the specific rejection reason was not verified.

Retain sanitized evidence before removing the identified test message. No deletion or redrive was verified, and the DLQ should not be purged indiscriminately.

## 8. Corrective and preventive actions

| Priority | Action | Status |
| --- | --- | --- |
| P0 | Restart the Splunk collector and confirm ingestion resumes. | Complete |
| P0 | Verify the visible main queue backlog drains and recent events reach Splunk. | Complete |
| P1 | Reconcile S3 source records against indexed CloudTrail event IDs for the affected period; investigate duplicates and missing IDs. | Pending |
| P1 | Review the affected period using all eight CloudSentinel detection searches; investigate any missed or delayed security findings. | Pending |
| P1 | Inspect Windows uptime, System event logs, power/sleep history, Splunk service restarts and modular input scheduling around the interruption. | Pending |
| P1 | Add external CloudWatch alarms for SQS backlog, oldest message age and non-empty DLQ; route to the operational alerts SNS topic. | Proposed |
| P1 | Add a Splunk freshness monitor for the CloudTrail index and monitor collector activity. | Proposed |
| P2 | Document the test notification and safely dispose of only that message if appropriate. | Pending |
| P2 | Observe queue depth and ingestion over several polling intervals and ideally 24–48 hours; recalculate steady-state latency. | Pending |
| P2 | Investigate local OpenTelemetry export and checkpoint warnings separately. | Pending |

Suggested initial monitoring thresholds for this lab (tune to normal event volume and measured latency):

| Signal | Proposed condition |
| --- | --- |
| SQS `ApproximateAgeOfOldestMessage` | Greater than 900 seconds for two consecutive 5-minute periods |
| SQS `ApproximateNumberOfMessagesVisible` | Greater than 50 for two consecutive 5-minute periods |
| DLQ `ApproximateNumberOfMessagesVisible` | Greater than zero |
| CloudTrail ingestion freshness | No new indexing for 15 minutes when telemetry is expected |
| Steady-state latency objective | At least 95% of events indexed within 15 minutes (proposed, not yet demonstrated) |

Use external AWS monitoring as well as Splunk monitoring so a failure of the Splunk host cannot suppress every ingestion-health alert.

### Detection coverage after backfill

The seven event-based alerts configured in Phase 9 use index-time constraints and a 24-hour event-time search range. Backfilled events older than that event-time range may therefore escape scheduled detection even when recently indexed.

For the incident review, run **separate ad hoc copies** of CS-001 through CS-008 over a custom event-time range covering December 19–21. Remove the short index-time constraints from those copies only, retain the actual detection logic (including the repeated-login-failures threshold for CS-002), and review the results. Do not overwrite the saved alerts merely to perform the historical investigation.

## 9. Lessons learned

- An enabled input does not guarantee a healthy ingestion process.
- Monitoring event freshness, queue depth and downstream collector activity together makes it easier to isolate a pipeline failure.
- SQS provides buffering during downstream interruptions, subject to message retention. The observed queue recovery does not independently prove that every source record was recovered.
- Index time and event time serve different purposes: both are necessary when evaluating delays and recovering missed detections.
- A successful mitigation is not the same as a confirmed root cause.

## 10. Closure criteria

The incident may be closed after:

- [x] Splunk collector restarts and processes CloudTrail files.
- [x] The visible SQS backlog drains.
- [x] Newly indexed CloudTrail events are verified.
- [x] Remaining DLQ message is identified.
- [ ] Source-to-index completeness is reconciled.
- [ ] Potentially missed security detections are reviewed.
- [ ] Sustained ingestion health is verified.
- [ ] Root cause is documented or formally accepted as undetermined after investigation.
- [ ] Preventive monitoring actions are implemented or tracked.

**Current disposition:** Mitigated; RCA and follow-up actions remain open.

## 11. Evidence and publication notes

This report is based on the December 21 troubleshooting session: AWS CLI queue and trail status output, Splunk internal logs, KV Store status, recovery searches and DLQ inspection. AWS account identifiers, credentials, receipt handles, SNS signatures, unsubscribe URLs and full S3 object paths have been omitted for public portfolio use. Severity and proposed thresholds are recommendations, not measured or formally approved production SLAs.
