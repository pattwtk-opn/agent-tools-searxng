# Optional: bake settings into an image (rebuild after every settings.yml change).
# Typical dev workflow: use docker-compose.yml with bind mount instead.
#
# Build & run:
#   docker build -t searxng-ray-local .
#   docker run -d -p 8888:8080 -v searxng_cache:/var/cache/searxng searxng-ray-local
#
FROM searxng/searxng:latest
COPY settings.yml /etc/searxng/settings.yml
