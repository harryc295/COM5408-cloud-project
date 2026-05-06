# Technical Logbook for ACME Project

**Author:** Harry Corcoran  
**Module:** COM5408 Cloud Technologies  
**Date:** 02/05/2026

## Week 1 - Baseline Build and Environment

### App Analysis (No Containers)
* I cloned the repository from `https://github.com/MAhmedSaeedi/app`.
* I installed the dependencies using `npm install`. This flagged 4 vulnerabilities (1 low, 1 moderate, 2 high). I intend to address these later using `npm audit fix`.
* Started the application with `node index.js`. It began listening on port 8080.
* Verified behavior via `localhost:8080`, which displayed a blank screen with the text "Hello".
* **Analysis:** The app is stateless with no database, file writes, or memory persistence. It simply uses a GET request to send "Hello". I will likely need to integrate a database for scalable ACME data later.

### Why Containerisation?
* **Isolation:** Each service (web, database, backend) runs in its own container to prevent dependency conflicts.
* **Portability:** The container will run identically on any machine equipped with Docker.
* **Consistency:** The `Dockerfile` and `docker-compose.yml` define the environment, ensuring it works the same for everyone.
* **Efficiency:** Containers share the host OS kernel, using significantly less memory and storage than traditional Virtual Machines.

---

## Week 2 - Containerisation with Docker

### Multi-stage Dockerfile
I wrote a multi-stage Dockerfile to improve functionality and security:
1.  **Base Stage:** Built on `node:22-slim` for a small footprint.
2.  **Dependencies Stage:** Copies `package*.json` and runs `npm ci`. I chose `npm ci` over `npm install` because it is faster and ensures a clean build based on the `package-lock.json`.
3.  **Production Stage:** * Created a non-root user (`NodeJS`) to limit the impact of a potential breach.
    * Only production dependencies and source code are copied.
    * Exposed port 8080 and set the entry point to `node index.js`.

### Docker Compose Configuration
* Defined two services: `app` and `db`.
* **Networking:** Created a custom network called `network-docker` to isolate containers from the default host network.
* **Volumes:** Created a named volume `harryc-app` for persistent PostgreSQL data.
* **Health Checks:** Added a health check to the database using `pg_isready` with the `service_healthy` condition to ensure the app doesn't attempt to connect before the DB is ready.
* **Resource Limits:** Implemented limits on CPU and Memory to control OpEx costs and prevent a single container from starving the host.
* **Logging:** Configured rotating logs (max 10MB, 3 files) to prevent disk exhaustion.

### Problem 1: PostgreSQL 18+ Incompatibility
**Issue:** Originally used `image: postgres:latest`. `docker compose up` failed due to a change in directory formation in version 18.
**Fix:** Downgraded the image to `postgres:17-alpine`. This allowed me to keep the standard `/var/lib/postgresql/data` mount point without overcomplicating the volume logic.

### Testing
* `docker compose up --build`: Successfully built images and started containers.
* `docker compose ps`: Confirmed both services are "Up".
* `http://localhost:8080`: Confirmed "Hello" is visible.
* **Database Check:** `docker exec -it acme-db pg_isready -U acme -d acmedb` confirmed the DB is accepting connections.

---

## Week 3 - Kubernetes Orchestration

### Minikube Setup
Installed Minikube and initialized the cluster using `minikube start --driver=docker`. Verified the environment using `minikube status` and `kubectl cluster-info`.

### Manifest Development (k8s directory)
* `app-deployment.yaml`: Defined the Node.js deployment with 2 replicas and `imagePullPolicy: Never`.
* `app-service.yaml`: A NodePort service (Port 8080 / NodePort 30080) to expose the app.
* `db-pvc.yaml`: Requested 1Gi of storage for the database.
* `db-deployment.yaml`: PostgreSQL deployment (1 replica) utilizing the PVC and environment variables.
* `db-service.yaml`: ClusterIP service to allow internal communication between the app and the DB.

### Verification
* `kubectl apply -f k8s/`: All resources built successfully.
* `kubectl get pods`: Confirmed 2 app pods and 1 DB pod running.
* `kubectl port-forward service/acme-app-service 8080:8080`: Verified "Hello" is reachable through the cluster.

---

## Week 4 - Security and Monitoring

### Zero Trust Network Policies
Implemented three policies for isolation:
1.  `default-deny-all.yaml`: Blocked all traffic by default.
2.  `allow-app-ingress.yaml`: Allowed traffic to pods with the `app: acme-app` label.
3.  `allow-app-to-db.yaml`: Specifically allowed only the app pods to connect to the DB on port 5432.

### RBAC (Least Privilege)
* Created a ServiceAccount (`acme-app-sa`).
* Created a Role (`acme-app-role`) granting `get`, `list`, and `watch` permissions on pods/services (no modify/delete access).
* Linked them via a `RoleBinding`.
* Updated `app-deployment.yaml` to use the new `serviceAccountName`.

### Prometheus + Grafana Monitoring
**The Challenge:** After installing the stack via Helm, the Grafana dashboard showed no data.
**The Fix:** * I manually configured a new data source with the URL: `http://monitoring-kube-prometheus-prometheus.monitoring:9090`.
* Created a custom panel using "Code Mode" with the query: `container_cpu_usage_seconds_total{namespace="default"}`.
* This successfully visualized CPU usage for the `acme-app` and `acme-db` pods.

---

## Week 5 - Advanced Architecture (Serverless & Edge)

### OpenFaaS (Serverless)
1.  Installed OpenFaaS via Helm and port-forwarded the gateway.
2.  Retrieved the admin password from the `basic-auth` secret.
3.  Deployed the `figlet` function from the store.
4.  **Verification:** `echo "Serverless works" | faas-cli invoke figlet` returned the ASCII art confirmation.
* **Reflection:** Unlike traditional services, OpenFaaS scales to zero when not in use, matching a cost-effective OpEx model.

### K3s Edge Simulation
* Ran a lightweight K3s cluster inside a container.
* Extracted the `kubeconfig` to manage the edge cluster from my host.
* Deployed an Nginx service as an "edge app."
* **Reflection:** Edge computing reduces latency by moving compute closer to the data. Using K3s proves that lightweight Kubernetes can run on low-resource IoT gateways.

---

## Conclusion and Reflections
The biggest challenges were the PostgreSQL 18+ directory changes and the Prometheus data source configuration. These taught me the importance of:
1.  **Image Pinning:** Never use `latest` in production; always pin to a specific version.
2.  **Raw Data Verification:** When Grafana fails, check the raw data in Prometheus first.

The final architecture is scalable, resilient, and follows the "Zero Trust" security model. By utilizing resource limits, replicas, and serverless components, the system is optimized for the ACME business case.

### Referenced Screenshots (See Appendix)
* `actual data prometheus.png`
* `faas works.png`
* `open faas.png`
* `promethusquery.png`
* `dashboard 1 & 2.png`
* `welcome to nginx.png`