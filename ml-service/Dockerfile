FROM python:3.9-slim

# Set working directory
WORKDIR /app

# Install wget for health checks
RUN apt-get update && apt-get install -y wget && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Copy requirements
COPY requirements.txt .

# Install dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Install flask-cors (missing in requirements)
RUN pip install --no-cache-dir flask-cors

# Copy source code
COPY . .

# Create models directory
RUN mkdir -p models

# Expose port
EXPOSE 5001

# Command to run the app with Gunicorn (4 workers, timeout 120s)
CMD ["gunicorn", "--workers=4", "--timeout=120", "--bind=0.0.0.0:5001", "app:app"]