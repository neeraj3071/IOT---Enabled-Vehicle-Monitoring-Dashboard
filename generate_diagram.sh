#!/bin/bash

# This script creates a diagram showing the architecture of the IoT-Enabled Vehicle Monitoring Dashboard

# Check if Graphviz is installed
if ! command -v dot &> /dev/null; then
    echo "Error: This script requires Graphviz to generate the architecture diagram."
    echo "Please install Graphviz first:"
    echo "  - macOS: brew install graphviz"
    echo "  - Ubuntu/Debian: sudo apt-get install graphviz"
    echo "  - Windows: choco install graphviz"
    exit 1
fi

# Create docs directory if it doesn't exist
mkdir -p docs

# Create the DOT file for the architecture diagram
cat > docs/architecture.dot << 'EOL'
digraph G {
  rankdir=LR;
  fontname="Arial";
  node [shape=box, style=rounded, fontname="Arial", fontsize=10, width=2, height=1, color="#4285F4", fillcolor="#E1F5FE", style="filled,rounded"];
  edge [fontname="Arial", fontsize=9, color="#78909C"];
  
  subgraph cluster_core {
    label="Core Services";
    style=filled;
    color="#ECEFF1";
    
    simulator [label="Vehicle Simulator\n(Python)", fillcolor="#C8E6C9", color="#2E7D32"];
    backend [label="Backend API\n(Node.js/Express)", fillcolor="#BBDEFB", color="#1976D2"];
    frontend [label="Frontend Dashboard\n(React.js/Vite)", fillcolor="#FFECB3", color="#FF8F00"];
    mlservice [label="ML Service\n(Python/Flask/Gunicorn)", fillcolor="#E1BEE7", color="#7B1FA2"];
  }
  
  subgraph cluster_infrastructure {
    label="Infrastructure";
    style=filled;
    color="#ECEFF1";
    
    mqtt [label="MQTT Broker\n(Mosquitto)", fillcolor="#FFE0B2", color="#E65100"];
    mongodb [label="Database\n(MongoDB)", fillcolor="#D1C4E9", color="#4527A0"];
    kubernetes [label="Kubernetes\n(Optional)", fillcolor="#FFCDD2", color="#B71C1C"];
  }
  
  simulator -> mqtt [label="Publishes telemetry"];
  mqtt -> backend [label="Forwards messages"];
  simulator -> backend [label="REST API fallback"];
  
  backend -> mongodb [label="Stores data"];
  mongodb -> backend [label="Retrieves data"];
  
  backend -> mlservice [label="Requests predictions"];
  mlservice -> backend [label="Returns predictions"];
  
  frontend -> backend [label="API requests"];
  backend -> frontend [label="Sends data"];
  
  kubernetes -> simulator [style=dashed, label="Orchestrates"];
  kubernetes -> backend [style=dashed];
  kubernetes -> frontend [style=dashed];
  kubernetes -> mlservice [style=dashed];
  kubernetes -> mqtt [style=dashed];
  kubernetes -> mongodb [style=dashed];
}
EOL

# Generate PNG image from the DOT file
dot -Tpng docs/architecture.dot -o docs/architecture.png

# Check if the image was created successfully
if [ -f docs/architecture.png ]; then
    echo "Architecture diagram created successfully: docs/architecture.png"
else
    echo "Error: Failed to create the architecture diagram."
    exit 1
fi