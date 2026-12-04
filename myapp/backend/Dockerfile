FROM dart:stable

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends default-mysql-client \
    && rm -rf /var/lib/apt/lists/*

COPY pubspec.* ./
RUN dart pub get

COPY . .
RUN mkdir -p /backups

EXPOSE 8080
CMD ["dart", "run", "bin/server.dart"]
