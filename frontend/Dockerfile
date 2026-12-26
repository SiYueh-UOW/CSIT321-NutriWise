# NutriWise Flutter Web build for Railway.
# Pin the Flutter SDK to an official release, avoiding stale third-party image tags.
FROM debian:bookworm-slim AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl git unzip xz-utils zip \
    && rm -rf /var/lib/apt/lists/*

ARG FLUTTER_VERSION=3.50.4
RUN git clone --depth 1 --branch "${FLUTTER_VERSION}" \
      https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
RUN flutter config --no-analytics && flutter precache --web && flutter --version

WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .

# Public frontend values are supplied by the Railway frontend service at build time.
ARG API_BASE_URL
ARG GOOGLE_CLIENT_ID
RUN test -n "$API_BASE_URL" && test -n "$GOOGLE_CLIENT_ID" && \
    flutter build web --release \
      --dart-define=API_BASE_URL="$API_BASE_URL" \
      --dart-define=GOOGLE_CLIENT_ID="$GOOGLE_CLIENT_ID"

# Serve built Flutter files using the existing nginx.conf configuration.
FROM nginx:stable-alpine
COPY nginx.conf /etc/nginx/templates/default.conf.template
COPY --from=builder /app/build/web /usr/share/nginx/html
ENV PORT=8080
EXPOSE 8080
CMD ["nginx", "-g", "daemon off;"]
