def make_id(prefix: str, number: int, width: int = 6) -> str:
    """Create a stable source-style identifier such as W000001."""
    return f"{prefix}{number:0{width}d}"


def make_ids(prefix: str, count: int, width: int = 6) -> list[str]:
    """Create a list of sequential source-style identifiers."""
    return [make_id(prefix, number, width) for number in range(1, count + 1)]


def make_employee_number(number: int) -> str:
    """Create a synthetic employee number that looks source-system-like."""
    return f"E{number:06d}"


def make_claim_number(number: int) -> str:
    """Create a synthetic claim number used across claim extracts."""
    return f"CLM-{number:06d}"


def make_incident_number(number: int) -> str:
    """Create a synthetic incident number used across incident extracts."""
    return f"INC-{number:06d}"


def make_case_number(number: int) -> str:
    """Create a synthetic injury management case number."""
    return f"CASE-{number:06d}"


def make_request_reference(number: int) -> str:
    """Create a synthetic reporting request reference."""
    return f"REQ-2025-{number:04d}"
