# Stage 1: Build Flutter Web
FROM --platform=linux/amd64 ghcr.io/cirruslabs/flutter:3.22.2 AS build

WORKDIR /app

# Copy pubspec files first for caching
COPY pubspec.yaml pubspec.lock* ./
RUN flutter pub get

# Copy the rest of the source
COPY . .

# Build Flutter web with API URL pointing to Docker backend
RUN flutter build web --release --dart-define=API_BASE_URL=http://localhost:8000

# Stage 2: Serve with Nginx
FROM nginx:alpine

# Copy the built web app to nginx
COPY --from=build /app/build/web /usr/share/nginx/html

# Custom nginx config to handle SPA routing and API proxying
COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
