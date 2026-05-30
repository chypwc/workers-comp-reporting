from datetime import date, datetime
import random


def parse_date(value: str) -> date:
    """Convert a YYYY-MM-DD string into a date object."""
    return datetime.strptime(value, "%Y-%m-%d").date()


def format_yyyymm(value: date) -> str:
    """Return a compact YYYYMM string for file names."""
    return value.strftime("%Y%m")


def format_yyyymmdd(value: date) -> str:
    """Return a compact YYYYMMDD string for file names."""
    return value.strftime("%Y%m%d")


def financial_year_from_date(value: date) -> str:
    """Return the Australian financial year label for a date."""
    if value.month >= 7:
        return f"{value.year}-{str(value.year + 1)[-2:]}"
    return f"{value.year - 1}-{str(value.year)[-2:]}"


def random_date_between(start_date: date, end_date: date) -> date:
    """Return a random date between two dates, inclusive."""
    days_between = (end_date - start_date).days
    random_offset = random.randint(0, days_between)
    return start_date.fromordinal(start_date.toordinal() + random_offset)


def add_days(value: date, days: int) -> date:
    """Return a date shifted by a number of days."""
    return value.fromordinal(value.toordinal() + days)
