"""
API Key Authentication Middleware for ML Service
"""
import os
from functools import wraps
from flask import request, jsonify, current_app

def require_api_key(f):
    """
    Decorator function to require API key for certain routes
    """
    @wraps(f)
    def decorated_function(*args, **kwargs):
        # Skip authentication for health check
        if request.path == '/health':
            return f(*args, **kwargs)
            
        api_key = request.headers.get('X-API-Key') or request.args.get('api_key')
        expected_api_key = os.getenv('API_KEY', 'default-dev-api-key')
        
        if not api_key:
            return jsonify({'error': 'API key is missing'}), 401
            
        if api_key != expected_api_key:
            return jsonify({'error': 'Invalid API key'}), 403
            
        return f(*args, **kwargs)
    return decorated_function