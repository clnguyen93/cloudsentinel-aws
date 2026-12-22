
# CloudSentinel - MITRE ATT&CK Integration

## Overview

CloudSentinel enriches AWS CloudTrail security detections
with MITRE ATT&CK technique and tactic classifications.

The implementation uses a centralized CSV lookup in Splunk
Enterprise to maintain consistent detection metadata.

## Detection Mapping

| Detection | MITRE ID | Technique | Primary Tactic |
|---|---|---|---|
| CS-001 | T1110 | Brute Force | Credential Access |
| CS-002 | T1110 | Brute Force | Credential Access |
| CS-003 | Unmapped | Requires Investigation | Unclassified |
| CS-004 | T1078.004 | Cloud Accounts | Initial Access |
| CS-005 | T1136.003 | Cloud Account | Persistence |
| CS-006 | T1098.001 | Additional Cloud Credentials | Persistence |
| CS-007 | T1098.003 | Additional Cloud Roles | Privilege Escalation |
| CS-008 | T1685.002 | Disable or Modify Cloud Log | Defense Impairment |

## Splunk Lookup

- CSV: splunk/lookups/cloudsentinel-mitre.csv
- Lookup definition: cloudsentinel_mitre
- Lookup key: detection_id
- Source index: aws_cloudtrail
- Sourcetype: aws:cloudtrail

## Detection Coverage

- Total detection rules: 8
- Mapped detection rules: 7
- Unique mapped techniques: 6
- Primary tactics represented: 5

These figures describe configured potential coverage,
not validated detection of every technique or confirmed attacks.

## Version Notes

T1685.002 is used for cloud logging modification instead
of the legacy T1562.008 identifier.

Mapping reference date: December 21, 2026.

## Limitations

- An ATT&CK match is not proof of malicious activity.
- Unauthorized API errors require contextual investigation.
- Single failed logins provide weak evidence of brute force.
- Root account monitoring does not establish account compromise.
- Some techniques are associated with multiple tactics.
- The dashboard uses a single primary tactic per mapped detection.

## References

- https://attack.mitre.org/
- https://attack.mitre.org/matrices/enterprise/
