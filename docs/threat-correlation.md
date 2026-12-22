
# CloudSentinel - Threat Correlation

## Correlation Rule

ID: CS-CORR-001

Name: New IAM User and Access Key Creation

Severity: High

## Objective

Identify potentially related IAM account creation and
access key creation activity involving the same actor
and target user.

## Detection Logic

1. Identify CreateUser activity.
2. Identify subsequent CreateAccessKey activity.
3. Require the same actor and target user.
4. Require no observed API error.
5. Require both events to occur within 30 minutes.

## MITRE ATT&CK Mapping

- T1136.003 - Cloud Account
- T1098.001 - Additional Cloud Credentials

## Validation

- [x] Positive test: matching actor and user within 10 minutes.
- [x] Negative test: events separated by 55 minutes.
- [x] Negative test: different target users.

## Investigation Workflow

1. Review the correlated actor and target user.
2. Review source addresses and event timestamps.
3. Verify whether both operations were authorized.
4. Review associated IAM permissions.
5. Determine whether the activity requires escalation.
6. Document findings.

## Limitations

Authorized provisioning can generate matching events.
Correlation does not establish malicious intent.

The initial implementation compares the earliest matching
events within the selected search range. More advanced
rolling sequence correlation is required for production use.
