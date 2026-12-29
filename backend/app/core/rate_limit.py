from collections import OrderedDict, deque
from math import ceil
from threading import Lock
from time import monotonic
from typing import Callable

from fastapi import HTTPException, Request

_AUTH_LIMITS = {
    "login": (10, 60),
    "register": (5, 60 * 60),
}


class InMemoryRateLimiter:
    def __init__(
        self,
        clock: Callable[[], float] = monotonic,
        max_buckets: int = 10_000,
    ) -> None:
        self._clock = clock
        self._max_buckets = max_buckets
        self._buckets: OrderedDict[tuple[str, str], deque[float]] = OrderedDict()
        self._lock = Lock()

    def check(
        self,
        scope: str,
        client_ip: str,
        limit: int,
        window_seconds: int,
    ) -> None:
        now = self._clock()
        key = (scope, client_ip)
        with self._lock:
            attempts = self._buckets.pop(key, deque())
            cutoff = now - window_seconds
            while attempts and attempts[0] <= cutoff:
                attempts.popleft()

            if len(attempts) >= limit:
                retry_after = max(1, ceil(window_seconds - (now - attempts[0])))
                self._buckets[key] = attempts
                raise HTTPException(
                    status_code=429,
                    detail="Too many requests",
                    headers={"Retry-After": str(retry_after)},
                )

            attempts.append(now)
            self._buckets[key] = attempts
            if len(self._buckets) > self._max_buckets:
                self._buckets.popitem(last=False)

    def reset(self) -> None:
        with self._lock:
            self._buckets.clear()


auth_rate_limiter = InMemoryRateLimiter()


def enforce_auth_rate_limit(request: Request, scope: str) -> None:
    limit, window_seconds = _AUTH_LIMITS[scope]
    client_ip = request.client.host if request.client is not None else "unknown"
    auth_rate_limiter.check(scope, client_ip, limit, window_seconds)
