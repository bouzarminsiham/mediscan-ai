import pytest
from fastapi import HTTPException

from app.core.rate_limit import InMemoryRateLimiter


def test_sliding_window_expires_attempts_and_reports_retry_time():
    current_time = [100.0]
    limiter = InMemoryRateLimiter(clock=lambda: current_time[0])

    limiter.check("login", "192.0.2.1", limit=2, window_seconds=60)
    current_time[0] = 110.0
    limiter.check("login", "192.0.2.1", limit=2, window_seconds=60)

    with pytest.raises(HTTPException) as error:
        limiter.check("login", "192.0.2.1", limit=2, window_seconds=60)
    assert error.value.status_code == 429
    assert error.value.headers["Retry-After"] == "50"

    current_time[0] = 160.0
    limiter.check("login", "192.0.2.1", limit=2, window_seconds=60)
