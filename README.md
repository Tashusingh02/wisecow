# Wisecow on Kubernetes

Containerised deployment of [nyrahul/wisecow](https://github.com/nyrahul/wisecow) with TLS and a CI/CD pipeline, plus two Bash monitoring scripts.

## What's included

| Path | Purpose |
|---|---|
| `Dockerfile` | Builds the Wisecow image |
| `k8s/deployment.yaml` | 2 replicas, readiness probe, resource limits |
| `k8s/service.yaml` | ClusterIP Service (port 80 to 4499) |
| `k8s/ingress.yaml` | NGINX Ingress with TLS for `wisecow.local` |
| `kind-config.yaml` | kind cluster with ports 80/443 mapped |
| `.github/workflows/ci-cd.yml` | CI/CD pipeline |
| `scripts/` | Health monitor and application health checker |

## Dockerfile

Ubuntu 22.04 base with `fortune-mod`, `fortunes-min`, `cowsay` and `netcat-openbsd`. `fortunes-min` is needed because the quotes are a separate package. Line endings are stripped from `wisecow.sh` so it runs when built on Windows. The app listens on port 4499.

## Run locally

```
docker build -t wisecow:local .
kind create cluster --name wisecow --config kind-config.yaml
kind load docker-image wisecow:local --name wisecow
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
kubectl wait --namespace ingress-nginx --for=condition=ready pod --selector=app.kubernetes.io/component=controller --timeout=180s
openssl req -x509 -nodes -newkey rsa:2048 -days 365 -keyout tls.key -out tls.crt -subj "/CN=wisecow.local" -addext "subjectAltName=DNS:wisecow.local"
kubectl create secret tls wisecow-tls --cert=tls.crt --key=tls.key
kubectl apply -f k8s/
curl -k --resolve wisecow.local:443:127.0.0.1 https://wisecow.local
```

## TLS

TLS terminates at the NGINX Ingress using a self-signed certificate stored in the `wisecow-tls` Secret. The app is plain netcat and does not speak TLS itself, so terminating at the Ingress is the standard approach. The certificate and key are never committed. The pipeline generates a fresh certificate on every run.

## CI/CD

On every push to `main`, GitHub Actions:

1. **build**: builds the image and pushes it to GHCR (`ghcr.io/tashusingh02/wisecow`) tagged with the commit SHA and `latest`.
2. **deploy**: creates a temporary kind cluster, installs the Ingress controller, generates a certificate, deploys the manifests and tests HTTPS.

A cluster on a laptop is not reachable from GitHub's runners, so the deploy job uses a throwaway kind cluster to prove the deployment works. For a real cluster, store its `KUBECONFIG` as a GitHub secret and replace the kind step with `kubectl apply`.

## Scripts (Problem 2)

**System Health Monitor** (`scripts/health_monitor.sh`) checks CPU, memory, disk and process count. It logs an `ALERT` when a value passes its threshold. Thresholds are set through environment variables.

```
./scripts/health_monitor.sh
CPU_THRESHOLD=0 MEM_THRESHOLD=1 ./scripts/health_monitor.sh
```

**Application Health Checker** (`scripts/app_health_check.sh`) reports `UP` for HTTP 2xx/3xx and `DOWN` otherwise. It exits 0 when up and 1 when down.

```
./scripts/app_health_check.sh http://localhost:4499
```