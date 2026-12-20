# Reverse Proxy Setup

Discord **requires** a publicly reachable HTTPS URL for the Interactions Endpoint (`http-gateway`). If you want people to access the web dashboard remotely, expose all three endpoints:

| Domain | Upstream | Notes |
| :--- | :--- | :--- |
| `dashboard.example.com` | `http://127.0.0.1:5000` | Static React SPA |
| `api.example.com` | `http://127.0.0.1:8082` | REST API **+ WebSockets** |
| `gateway.example.com` | `http://127.0.0.1:8080` | Discord Interactions webhook |

Make sure your `.env` matches your public HTTPS domains:

```env
DASHBOARD_URL=https://dashboard.example.com
API_URL=https://api.example.com
WS_URL=wss://api.example.com
```

> **Important:** Whenever you change `DASHBOARD_URL`, `API_URL`, or `WS_URL` in `.env`, rebuild the dashboard container because Vite compiles those values into the frontend bundle:
> ```bash
> docker compose up -d --build --force-recreate dashboard
> ```

---

## Caddy (Easiest — automatic HTTPS)

```caddyfile
dashboard.example.com {
    reverse_proxy 127.0.0.1:5000
}

api.example.com {
    reverse_proxy 127.0.0.1:8082
}

gateway.example.com {
    reverse_proxy 127.0.0.1:8080
}
```

Caddy handles TLS certificates and WebSocket upgrades automatically.

---

## Nginx

```nginx
server {
    listen 443 ssl http2;
    server_name dashboard.example.com;
    # ssl_certificate ...;
    # ssl_certificate_key ...;

    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}

server {
    listen 443 ssl http2;
    server_name api.example.com;
    # ssl_certificate ...;
    # ssl_certificate_key ...;

    location / {
        proxy_pass http://127.0.0.1:8082;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}

server {
    listen 443 ssl http2;
    server_name gateway.example.com;
    # ssl_certificate ...;
    # ssl_certificate_key ...;

    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

---

## Cloudflare Tunnel (`cloudflared`)

If you're hosting at home without port forwarding, create a Cloudflare Tunnel and add three Public Hostname routes:

- `dashboard.example.com` → `HTTP` → `localhost:5000`
- `api.example.com` → `HTTP` → `localhost:8082`
- `gateway.example.com` → `HTTP` → `localhost:8080`

If your proxy runs behind Cloudflare, you can also set `REAL_IP_HEADERS=CF-Connecting-IP,X-Forwarded-For` in `.env` so the API sees real client IPs for rate limiting.
