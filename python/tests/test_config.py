import pytest

from masks.web.config import Config
from masks.web.credentials import FileCredentials, StaticCredentials

SECRET = "a-session-secret-of-at-least-thirty-two-bytes"


def test_the_environment_names_the_issuer_resource_and_secret(monkeypatch):
    monkeypatch.setenv("MASKS_ISSUER", "https://id.example")
    monkeypatch.setenv("MASKS_RESOURCE", "https://app.example")
    monkeypatch.setenv("MASKS_SECRET", f"{SECRET},{SECRET}-before")

    config = Config()

    assert config.issuer == "https://id.example"
    assert config.resource == "https://app.example"
    assert config.secret == [SECRET, f"{SECRET}-before"]
    assert isinstance(config.credentials, FileCredentials)


def test_arguments_win_over_the_environment(monkeypatch):
    monkeypatch.setenv("MASKS_ISSUER", "https://id.example")

    assert Config(issuer="https://other.example", secret=SECRET).issuer == "https://other.example"


def test_a_missing_issuer_names_the_variable(monkeypatch):
    monkeypatch.delenv("MASKS_ISSUER", raising=False)

    with pytest.raises(ValueError, match="MASKS_ISSUER"):
        Config(secret=SECRET)


def test_a_missing_secret_names_the_variable(monkeypatch):
    monkeypatch.delenv("MASKS_SECRET", raising=False)

    with pytest.raises(ValueError, match="MASKS_SECRET"):
        Config(issuer="https://id.example")


def test_client_credentials_come_from_the_environment(monkeypatch):
    monkeypatch.setenv("MASKS_CLIENT_ID", "app")
    monkeypatch.setenv("MASKS_CLIENT_SECRET", "hush")

    held = Config(issuer="https://id.example", secret=SECRET).credentials

    assert isinstance(held, StaticCredentials)
    assert held.read()["client_id"] == "app"
