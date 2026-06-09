"""
Unit tests for Platform Health Monitor API.
Run with: pytest tests/ -v --cov=app --cov-report=term-missing
"""

import json
import pytest
from app import app


@pytest.fixture
def client():
    """Create a test client for the Flask app."""
    app.config["TESTING"] = True
    with app.test_client() as client:
        yield client


# ── Index ──────────────────────────────────────────────────────────────────────

class TestIndex:
    def test_returns_200(self, client):
        res = client.get("/")
        assert res.status_code == 200

    def test_returns_service_name(self, client):
        data = json.loads(client.get("/").data)
        assert data["service"] == "Platform Health Monitor"

    def test_lists_endpoints(self, client):
        data = json.loads(client.get("/").data)
        assert "/health" in data["endpoints"]
        assert "/metrics" in data["endpoints"]
        assert "/status" in data["endpoints"]


# ── Health ─────────────────────────────────────────────────────────────────────

class TestHealth:
    def test_returns_200(self, client):
        res = client.get("/health")
        assert res.status_code == 200

    def test_status_is_healthy(self, client):
        data = json.loads(client.get("/health").data)
        assert data["status"] == "healthy"

    def test_has_uptime(self, client):
        data = json.loads(client.get("/health").data)
        assert "uptime_seconds" in data
        assert isinstance(data["uptime_seconds"], int)

    def test_has_timestamp(self, client):
        data = json.loads(client.get("/health").data)
        assert "timestamp" in data
        assert data["timestamp"].endswith("Z")

    def test_has_version(self, client):
        data = json.loads(client.get("/health").data)
        assert data["version"] == "1.0.0"


# ── Metrics ────────────────────────────────────────────────────────────────────

class TestMetrics:
    def test_returns_200(self, client):
        res = client.get("/metrics")
        assert res.status_code == 200

    def test_has_metrics_block(self, client):
        data = json.loads(client.get("/metrics").data)
        assert "metrics" in data

    def test_metrics_has_required_fields(self, client):
        data = json.loads(client.get("/metrics").data)
        m = data["metrics"]
        assert "requests_total" in m
        assert "errors_total" in m
        assert "latency_ms_avg" in m

    def test_error_rate_is_float(self, client):
        data = json.loads(client.get("/metrics").data)
        assert isinstance(data["metrics"]["error_rate_pct"], float)


# ── Status ─────────────────────────────────────────────────────────────────────

class TestStatus:
    def test_returns_200(self, client):
        res = client.get("/status")
        assert res.status_code == 200

    def test_has_components(self, client):
        data = json.loads(client.get("/status").data)
        assert "components" in data

    def test_api_server_running(self, client):
        data = json.loads(client.get("/status").data)
        assert data["components"]["api_server"]["status"] == "running"

    def test_has_deployment_info(self, client):
        data = json.loads(client.get("/status").data)
        assert "deployment" in data
        assert "build" in data["deployment"]
        assert "commit" in data["deployment"]
