# Build stage
FROM node:18-alpine AS build

# Set working directory
WORKDIR /app

# Copy package.json files
COPY package*.json ./

# Install dependencies
RUN npm install

# Copy source files
COPY . .

# Create .env file with appropriate environment variables
RUN echo "VITE_API_URL=${VITE_API_URL:-http://localhost:3000/api}" > .env && \
    echo "VITE_ML_SERVICE_URL=${VITE_ML_SERVICE_URL:-http://localhost:5000}" >> .env && \
    echo "VITE_UPDATE_INTERVAL=${VITE_UPDATE_INTERVAL:-5000}" >> .env

# Build the application
RUN npm run build

# Production stage
FROM nginx:alpine

# Copy built assets from the build stage
COPY --from=build /app/dist /usr/share/nginx/html

# Copy nginx config
COPY --from=build /app/nginx.conf /etc/nginx/conf.d/default.conf

# Expose port
EXPOSE 80

# Start Nginx
CMD ["nginx", "-g", "daemon off;"]