from flask import Flask, jsonify
from datetime import datetime, timezone

app = Flask(__name__)


@app.route("/")
def home():
    return """
    <!DOCTYPE html>
    <html>
    <head>
        <title>DevOps Infrastructure Project</title>
    </head>
    <body>
        <h1>DevOps Company Infrastructure</h1>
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
        "application": "devops-company-infrastructure",
        "timestamp": datetime.now(timezone.utc).isoformat()
    }), 200


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5000, debug=False)

