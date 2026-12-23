import configparser
import os
from datetime import datetime, timezone
from flask import Flask, jsonify

app = Flask(__name__)

CONFIG_PATH = os.getenv("APP_CONFIG_PATH", "/etc/devops-app/app.conf")
APP_ENV = os.getenv("APP_ENV", "production")
APP_PORT = int(os.getenv("APP_PORT", "8000"))

config = configparser.ConfigParser()
config.read(CONFIG_PATH)

APP_NAME = os.getenv(
    "APP_NAME",
    config.get("application", "name", fallback="devops-company-infrastructure"),
)
APP_TITLE = config.get("application", "title", fallback="DevOps Infrastructure Project")


@app.route("/")
def home():
    return f"""
    <!DOCTYPE html>
    <html>
    <head>
        <title>{APP_TITLE}</title>
    </head>
    <body>
        <h1>DevOps Company Infrastructure</h1>
        <p>Application: {APP_NAME} ({APP_ENV})</p>
        <p>Application deployed successfully.</p>
        <p>Built using Python and Flask.</p>
        <p>Managed through DevOps practices.</p>
        <a href="/health">Check Application Health</a>
    </body>
    </html>
    """


@app.route("/health")
def health():
    return jsonify({
        "status": "healthy",
        "application": APP_NAME,
        "environment": APP_ENV,
        "timestamp": datetime.now(timezone.utc).isoformat()
    }), 200


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=APP_PORT, debug=False)
