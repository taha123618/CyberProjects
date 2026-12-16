import unittest

from app import app


class ApiLabTests(unittest.TestCase):
    def setUp(self):
        self.client = app.test_client()

    def login(self, username="alice", password="alice-lab-password"):
        response = self.client.post("/login", json={"username": username, "password": password})
        self.assertEqual(response.status_code, 200)
        return response.json["access_token"]

    def test_login_rejects_bad_password(self):
        response = self.client.post(
            "/login", json={"username": "alice", "password": "wrong"}
        )
        self.assertEqual(response.status_code, 401)

    def test_token_signature_is_required(self):
        token = self.login()
        header, payload, _ = token.split(".")
        response = self.client.get(
            "/api/users/202", headers={"Authorization": f"Bearer {header}.{payload}.invalid"}
        )
        self.assertEqual(response.status_code, 401)

    def test_cross_tenant_object_read_is_exposed_for_training(self):
        token = self.login()
        response = self.client.get(
            "/api/users/202", headers={"Authorization": f"Bearer {token}"}
        )
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json["tenant"], "beta")

    def test_cross_tenant_order_read_is_exposed_for_training(self):
        token = self.login()
        response = self.client.get(
            "/api/tenants/beta/orders",
            headers={"Authorization": f"Bearer {token}"},
        )
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json["tenant"], "beta")
        self.assertEqual(response.json["records"][0]["order_id"], "LAB-001")

    def test_failed_logins_have_no_rate_limit_in_training_fixture(self):
        statuses = [
            self.client.post(
                "/login", json={"username": "alice", "password": "wrong"}
            ).status_code
            for _ in range(5)
        ]
        self.assertEqual(statuses, [401] * 5)


if __name__ == "__main__":
    unittest.main()
