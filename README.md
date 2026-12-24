# DevOps Company Infrastructure

## Project Overview

A DevOps engineering project demonstrating the deployment,
security, monitoring, automation, and version control of
a web application on an Ubuntu Linux environment.

## Objectives

- Prepare and configure a Linux server environment.
- Deploy a Python web application.
- Configure Gunicorn and systemd for process management.
- Configure Nginx as a reverse proxy.
- Implement SSH security and firewall rules.
- Monitor system resources and application health.
- Automate server setup using Bash.
- Demonstrate professional Git and GitHub workflows.

## Technology Stack

- Ubuntu 24.04 LTS
- Python and Flask
- Gunicorn
- Nginx
- systemd
- Bash
- Git and GitHub

## Repository Structure

- app/: Application source code
- config/: Application and Nginx configuration
- systemd/: Service configuration
- scripts/: Automation and monitoring scripts
- docs/: Architecture, troubleshooting and evidence


## Deployment Architecture

The application is deployed using the following components:

1. Nginx listens for incoming HTTP requests on port 80.
2. Nginx forwards requests to Gunicorn on 127.0.0.1:8000.
3. Gunicorn runs the Flask application using two worker processes.
4. systemd manages the application as the devops-app service.
5. The application runs under a dedicated Linux service account named devopsapp.

## Deployment Commands

Check application service:

```bash
sudo systemctl status devops-app
```

Check Nginx:

```bash
sudo systemctl status nginx
```

Test application health:

```bash
curl -k -i http://localhost/health
```

Run automated setup:

```bash
sudo ./scripts/setup.sh
```

## Monitoring

Application monitoring and automated health checks
are implemented and operational.

The monitoring script records CPU, memory, disk usage,
and application health with timestamped logs.


## Author
Aryan Kumbhar
