# Production container for the Samatva Dart shelf API.
FROM dart:stable AS build
WORKDIR /app
COPY pubspec.* ./
RUN dart pub get
COPY . .
RUN dart compile exe bin/server.dart -o /app/server

FROM debian:bookworm-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends libsqlite3-0 ca-certificates \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /app/server /app/server
# SQLite database lives here; mount a persistent disk in production for durability.
RUN mkdir -p /app/data
ENV HOST=0.0.0.0
ENV PORT=8787
ENV SAMATVA_DB=/app/data/samatva.db
EXPOSE 8787
CMD ["/app/server"]
