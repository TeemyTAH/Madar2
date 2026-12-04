from __future__ import annotations

from concurrent.futures import ThreadPoolExecutor
from threading import Lock
from time import sleep
from types import SimpleNamespace

import ai_engine.htr.engine
from backend.app.services.htr_runtime import get_htr_engine


def test_concurrent_htr_requests_initialize_one_engine(monkeypatch):
    calls = 0
    calls_lock = Lock()

    class FakeEngine:
        def __init__(self):
            nonlocal calls
            with calls_lock:
                calls += 1
            sleep(0.02)

    monkeypatch.setattr(ai_engine.htr.engine, "ArabicHTREngine", FakeEngine)
    app = SimpleNamespace(state=SimpleNamespace())

    with ThreadPoolExecutor(max_workers=8) as pool:
        engines = list(pool.map(lambda _: get_htr_engine(app), range(8)))

    assert calls == 1
    assert all(engine is engines[0] for engine in engines)
