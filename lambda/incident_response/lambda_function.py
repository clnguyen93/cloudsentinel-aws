import json
import os
import re

import boto3


SUPPORTED_FINDINGS = {
    "CredentialAccess:IAMUser/CompromisedCredentials",
    "Impact:IAMUser/AnomalousBehavior",
}

MIN_SEVERITY = 7.0


def lambda_handler(event, context):
    # Fail closed if dry-run mode is not explicitly enabled.
    if os.environ.get("DRY_RUN") != "true":
        raise RuntimeError("Only dry-run mode is supported")

    account_id = os.environ["EXPECTED_ACCOUNT_ID"]
    allowed_user = os.environ["ALLOWED_IAM_USER"]

    detail = event.get("detail") or {}
    resource = detail.get("resource") or {}
    access_key = resource.get("accessKeyDetails") or {}

    finding_id = detail.get("id", "unknown")
    finding_type = detail.get("type", "unknown")
    severity = detail.get("severity", 0)

    username = access_key.get("userName", "")
    user_type = access_key.get("userType", "")
    access_key_id = access_key.get("accessKeyId", "")

    result = {
        "application": "CloudSentinel",
        "playbook": "iam_access_key_containment",
        "mode": "DRY_RUN",
        "finding_id": finding_id,
        "finding_type": finding_type,
        "severity": severity,
        "username": username,
        "user_type": user_type,
        "remediation_executed": False,
        "proposed_action": "NONE",
    }

    def finish(status, reason):
        result["status"] = status
        result["reason"] = reason
        print(json.dumps(result))
        return result

    # Validate the event.
    if (
        event.get("source") != "aws.guardduty"
        or event.get("detail-type") != "GuardDuty Finding"
    ):
        return finish("SKIPPED", "Unsupported event source")

    # Prevent cross-account processing.
    if (
        event.get("account") != account_id
        or detail.get("accountId") != account_id
    ):
        return finish("SKIPPED", "Unexpected AWS account")

    # Only handle selected high-severity findings.
    if (
        not isinstance(severity, (int, float))
        or severity < MIN_SEVERITY
    ):
        return finish("SKIPPED", "Severity below threshold")

    if finding_type not in SUPPORTED_FINDINGS:
        return finish("SKIPPED", "Unsupported finding type")

    # IAM roles and root accounts require different playbooks.
    if (
        resource.get("resourceType") != "AccessKey"
        or user_type != "IAMUser"
    ):
        return finish("MANUAL_REVIEW", "Unsupported identity type")

    # Restrict inspection to a dedicated lab IAM user.
    if username != allowed_user:
        return finish("MANUAL_REVIEW", "User is not allowlisted")

    # Only inspect long-term IAM access keys.
    if (
        not isinstance(access_key_id, str)
        or not re.fullmatch(r"AKIA[A-Z0-9]{16}", access_key_id)
    ):
        return finish("MANUAL_REVIEW", "Invalid or temporary access key")

    # Do not log the complete access key ID.
    result["access_key_suffix"] = access_key_id[-4:]

    # Read-only AWS API call.
    iam = boto3.client("iam")

    try:
        response = iam.list_access_keys(UserName=username)

    except iam.exceptions.NoSuchEntityException:
        return finish("MANUAL_REVIEW", "IAM user does not exist")

    except Exception as error:
        finish("ERROR", type(error).__name__)
        raise

    matching_key = next(
        (
            item
            for item in response["AccessKeyMetadata"]
            if item["AccessKeyId"] == access_key_id
        ),
        None,
    )

    if matching_key is None:
        return finish("MANUAL_REVIEW", "Access key not found")

    result["current_key_status"] = matching_key["Status"]

    if matching_key["Status"] != "Active":
        return finish("NO_ACTION", "Access key is not active")

    # Simulate remediation. No write API is called.
    result["proposed_action"] = "DISABLE_ACCESS_KEY"

    return finish(
        "DRY_RUN_SUCCESS",
        "Active access key identified for containment",
    )
