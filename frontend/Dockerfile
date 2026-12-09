FROM --platform=linux/amd64 ubuntu:latest AS build

WORKDIR /root/flutter

RUN apt-get update && apt-get install -y curl xz-utils git

ARG FLUTTER_SDK_LINK=https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.44.0-stable.tar.xz
RUN curl $FLUTTER_SDK_LINK --output flutter.tar.xz
RUN tar -xf flutter.tar.xz
ENV PATH="$PATH:/root/flutter/flutter/bin"
RUN git config --global --add safe.directory /root/flutter/flutter

WORKDIR /app

COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

COPY ./ ./
RUN flutter build web -t lib/main_prod.dart --release

FROM nginx:1.25.2-alpine

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/build/web /app
# Copied explicitly: the web build doesn't reliably carry dot-directories over.
COPY --from=build /app/web/.well-known /app/.well-known

EXPOSE 8080

LABEL name="frontend"
