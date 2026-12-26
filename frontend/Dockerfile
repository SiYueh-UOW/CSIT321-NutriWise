# Build Flutter Web from the /frontend directory on Railway.
FROM ghcr.io/cirruslabs/flutter:stable AS builder
WORKDIR /app

COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .

# These public, compile-time settings come from the FRONTEND Railway service variables.
ARG API_BASE_URL
ARG GOOGLE_CLIENT_ID
RUN test -n "$API_BASE_URL" && test -n "$GOOGLE_CLIENT_ID" && \
    flutter build web --release \
      --dart-define=API_BASE_URL="$API_BASE_URL" \
      --dart-define=GOOGLE_CLIENT_ID="$GOOGLE_CLIENT_ID"

# Serve compiled files; support Flutter's SPA deep links.
FROM nginx:stable-alpine
COPY nginx.conf /etc/nginx/templates/default.conf.template
COPY --from=builder /app/build/web /usr/share/nginx/html
ENV PORT=8080
EXPOSE 8080
CMD ["nginx", "-g", "daemon off;"]
