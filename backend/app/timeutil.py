from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

from .config import settings


def local_now() -> datetime:
    """Current time in the app's time zone, as a naive datetime.
    food_logs.logged_at / water_logs.logged_at are stored as local (naive) times,
    so "today" for a Singapore user starts at local midnight, not UTC midnight."""
    return datetime.now(ZoneInfo(settings.app_timezone)).replace(tzinfo=None)


def local_today() -> date:
    return local_now().date()


def day_bounds(start: date, end: date) -> tuple[datetime, datetime]:
    """[start 00:00, end+1 day 00:00) so `end` is inclusive."""
    return (
        datetime(start.year, start.month, start.day),
        datetime(end.year, end.month, end.day) + timedelta(days=1),
    )
