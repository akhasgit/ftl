FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive
ENV PATH="/root/.local/bin:${PATH}"

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    bash \
    ca-certificates \
    curl \
    docker.io \
    git \
    openssh-client \
  && rm -rf /var/lib/apt/lists/*

# Browser automation dependencies are intentionally skipped for the gateway
# container; add them later if FTL needs browser-backed Hermes tools.
RUN curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh \
  | bash -s -- --skip-browser

WORKDIR /opt/ftl-hermes

CMD ["./scripts/start-gateway.sh"]
