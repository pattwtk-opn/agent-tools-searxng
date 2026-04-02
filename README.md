# SearXNG (local meta-search)

This directory holds **`settings.yml`** for [SearXNG](https://github.com/searxng/searxng) **2026.x**. The file uses **`use_default_settings`** so the image’s default config is merged with our overrides (`formats` including **JSON**, engine allowlist, instance name).

## Test SearXNG only (this directory)

Use the standalone [docker-compose.yml](docker-compose.yml) so you do not need the repo-root stack.

```bash
cd infrastructure/searxng
docker compose up -d
```

- Host URL: **`http://127.0.0.1:8888`** (override with `SEARXNG_HOST_PORT=8080 docker compose up -d`).
- Container name: **`searxng-local`** (avoids clashing with a container named `searxng` from root compose).
- Set **`SEARXNG_URL=http://127.0.0.1:8888`** in `ray-core/.env` when running ray-core on the host.

### Optional: image with baked-in config

[Dockerfile](Dockerfile) copies [settings.yml](settings.yml) into the image. Rebuild after each config change.

```bash
cd infrastructure/searxng
docker build -t searxng-ray-local .
docker run -d --name searxng-local -p 8888:8080 \
  -v searxng_cache:/var/cache/searxng \
  searxng-ray-local
```

Or uncomment `build: .` / `image: searxng-local:latest` in [docker-compose.yml](docker-compose.yml) and run `docker compose build && docker compose up -d`.

## Docker Compose (repo root)

The `searxng` service in [docker-compose.yml](../../docker-compose.yml) maps **8080:8080** and mounts:

- `./infrastructure/searxng/settings.yml` → `/etc/searxng/settings.yml`

Compose sets **`SEARXNG_URL=http://searxng:8080`** for `ray-core` on the same network. Start:

```bash
docker compose up -d searxng
```

## Standalone `docker run`

Mount this file (or the whole directory as `/etc/searxng`). Avoid **`:ro`** on `/etc/searxng` if the image entrypoint runs `chown` and logs noisy errors (read-only bind).

Example (host port **8888** → container **8080**):

```bash
docker run --name searxng -d \
  -p 8888:8080 \
  -v "$(pwd)/infrastructure/searxng/settings.yml:/etc/searxng/settings.yml" \
  -v searxng_cache:/var/cache/searxng \
  searxng/searxng:latest
```

Use **`SEARXNG_URL=http://127.0.0.1:8888`** in `ray-core/.env` when ray-core runs on the host. Inside Compose, use **`http://searxng:8080`**.

## Verification

1. **Config is mounted** (should show `RAY SearXNG` and `json` under `formats`):

   ```bash
   docker exec searxng-local grep -E 'instance_name|formats' -A6 /etc/searxng/settings.yml
   ```

   If you use root compose or another container name, replace `searxng-local` with that name.

2. **JSON API** (standalone compose uses **8888**; root compose uses **8080**):

   ```bash
   curl -sS 'http://127.0.0.1:8888/search?q=test&format=json' | head -c 200
   ```

   You should see JSON (e.g. `"query"` / `"results"`), not HTML `403 Forbidden`.

3. If you get **403** on `format=json` while HTML works, the running container is probably **not** using this file (check mount), or bot-detection is blocking bare `curl`. Try browser-like headers (`Accept`, `Sec-Fetch-*`, `User-Agent`) or adjust [bot detection](https://docs.searxng.org/src/searx.botdetection.html) for local dev.

## Troubleshooting

| Symptom | Likely cause |
|--------|----------------|
| **`Invalid settings.yml` / schema errors** | Hand-edited YAML that omits required structure; keep using **`use_default_settings`** merges (see [settings.yml](settings.yml)). |
| **`403 Forbidden`** for `format=json` | `json` not in effective `search.formats` (wrong mount / default config only). |
| **`chown: Read-only file system`** | Bind mount used **`:ro`**. Remove `:ro` or ignore if the process still runs. |
| **ray-core `searxng_raw: null`** | Wrong **`SEARXNG_URL`**, request failure, or non-JSON response (fix URL and SearXNG first). |

## Secret key

Change **`server.secret_key`** in [settings.yml](settings.yml) for any shared or production deployment.
