FROM node:18-alpine

# Create app directory
WORKDIR /usr/src/app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN npm install --omit=dev

# Copy app source
COPY . .

# Create logs directory
RUN mkdir -p logs

# Expose API port
EXPOSE 3000

# Command to run the server
CMD ["node", "server.js"]