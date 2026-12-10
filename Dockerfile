# Serves the prebuilt Flutter web app (run `flutter build web` first).
FROM nginx:1.27-alpine

LABEL org.opencontainers.image.title="Travel Buddy" \
      org.opencontainers.image.description="Open-source travel companion: plan trips, split expenses, track budgets and pack smarter." \
      org.opencontainers.image.source="https://github.com/vaibhavhariramani/Travel-Buddy-App" \
      org.opencontainers.image.licenses="MIT"

COPY docker/nginx.conf /etc/nginx/conf.d/default.conf
COPY build/web /usr/share/nginx/html

EXPOSE 80
HEALTHCHECK CMD wget -q --spider http://localhost/ || exit 1
