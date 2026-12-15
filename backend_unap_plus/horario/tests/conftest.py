import pytest


@pytest.fixture(autouse=True)
def _silenciar_log_admin(monkeypatch):
    monkeypatch.setattr("django.utils.log.AdminEmailHandler.emit", lambda self, record: None)
