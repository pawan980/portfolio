# Stage 1: Build Tailwind CSS assets
FROM node:20-slim AS node-builder
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY static ./static
COPY templates ./templates
COPY apps ./apps
COPY tailwind.config.js ./
RUN npm run build:css

# Stage 2: Python environment & final image
FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8000

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    libpq-dev \
    && rm -rf /var/lib/apt/lists/*

# Install Python requirements
COPY requirements/ ./requirements/
RUN pip install --no-cache-dir -r requirements/prod.txt

# Copy project files
COPY . .

# Copy compiled CSS from node-builder
COPY --from=node-builder /app/static/css/output.css ./static/css/output.css

# Collect static files into staticfiles/
RUN python manage.py collectstatic --no-input

EXPOSE 8000

# Run migrations and start Gunicorn server
CMD ["sh", "-c", "python manage.py migrate --no-input && gunicorn config.wsgi:application --bind 0.0.0.0:8000"]
