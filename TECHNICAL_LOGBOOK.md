# Technical logbook for ACME project

**Harry Corcoran**
**Module** COM5408 Cloud technologies
**Date** 02/05/2026

## Week 1 - Baseline build and environment

## app analysis without using containers

- I cloned the repo from `https://github.com/MAhmedSaeedi/app`

- I installed the dependencies using `npm install` which flagged 4 vulnerabilities (1 low, 1 moderate, 2 high) ill cover these later when running npm audit fix 

- started the app `node index.js` which then was listening on port 8080 

- checked its behaviour via local host :8080 which showed a blank screen with Hello on it

- checked how it worked e.g. in this case there was no database no write files and no memory data it just uses a get request which sends out Hello on each attempt I will likely need to add a database to this later for ACME data that can be scalable


## Why Containerisation 

- isolation is majorly important , each service (web, database and backend) runs it its own container to stop conflicts within dependencies 

- portability is another thing I considered as the fact that the same container will run on every machine with docker regardless of it

- another thing that’s majorly useful is the fact that dockerfile and docker-compose.yml set the environment so it will work the same on anyone’s machines that use it

- it’s very resource efficient as the container shares the hosts os kernel which means it will use less memory and storage than your typical virtual machine 



( simple diagram showing the initial build saved in  " app\screenshots\for techincal logbook\initial-architectuer.png .png" )


## Week 2 -  containerisation with docker 

## I wrote a dockerfile with multiple parts / stages to it for easier debugging and functionality

- the base stage was just built around node:22 slim as it just was small and had everything needed for this build

- the dependencies stage was to copy package* .Json  and then run npm ci as its faster than npm install and uses the actual dependences needed from package-lock. Json so it can be rebuilt whenever 

- the building stage  will be just a placeholder if needed for future stuff like typescript or anything else

-  the production stage I made a non-root user (NodeJS) for security to limit breaches / other problems if the container is breached etc its just good security habits , another thing was just only to copy production dependencies and source codes . After that expose the port 8080 and then running node index.js  

## Docker compose configuration - I made docker-compose.yml with two services being app and db 

- the custom network I built isolated the container from default host network and other docker networks I called this network-docker

- the named volume in this case called harryc-app uses persistent postgresql data even when the containers are removed 

- the health check on the database uses pg_isready to make sure the database is ready before the app would run to make sure it would work in this case condition: service_healthy 

- the resource limits added within deploy.resources was to limit cpu and memory to make sure OpEx costs etc and making sure that the container doesn’t use too many resources and starve other containers or the host  
 
-  the logging I used was rotating logs which were max 10mb and only 3 at one time to make sure I didn’t overuse my disk or use too much storage that can damage host etc

## problem 1. PostgreSQL 18+ incompatibility 
I originally used image:postgres:latest in my initial code/ build but when I ran docker compose up –build it would just fail with a error in regards to a unused mount point after checking it over and over for a while and researching the issue I found that PostGreSQL 18+ changed its directory formation so instead I just downgraded it to postgres:17-alpine as it fixed the issue and also meant I could keep the same volume mount as /var/lib/postgresql/data instead of overcomplicating it figuring it out

## Testing 

(docker compose up --) build built the image and got both containers running

(docker compose ps )  showed both services as up / running

http://localhost:8080 showed Hello which also showed it was working 

I tested the database as well with (docker exec -it acme-db pg_isready -U acme -d acmedb) and that returned that it was accepting connections 

## Week 3 Kubernets orchestration 

## Minukube setup 

- I installed minikube and started it with the command (minikube start –driver=docker) and then the cluster came up no issues occurred thankfully and then I verified it with minikube status and kubectl cluster-info 

## manifests built – I put all yaml files in the k8s directory

- app-deployment.yaml defined the node.js deployment that states 2 replicas and other resource limits that would be needed imagePullPolicy: Never as the image is in minikube .
- app-service.yaml the nodeport service in this case port 8080 and nodeport 30080 to expose the app to other things  / externally 
- db-pvc.yaml  PersistanceVolumeClaim requesting at least 1gi of storage for the database on the host machine
- db-deployment.yaml PostgreSQL deployment pushes 1 replica, sets environment variables etc and also uses the pvc
- db-service.yaml is the ClusterIp service so the app can reach the database inside 

##Verification 
-  kubectl apply -f k8s/ built all the resources
- kubectl get pods showed the acme-app pods ( 2 pods in this case) and acme-db-* showed 1 pod running
- kubectl get svc showed the Nodeport and ClusterIp services that were working / running 
- kubectl port-forward service/acme-app-service 8080:8080 made it so I can see hello on local host 8080 to prove it was working.

## Week 4 security and building monitoring system

- Network policies I built using a zero trust model ideology I built 3 policies 
1. default-deny-all.yaml blocks all traffic to any pod by default
2. allow-app-ingress.yaml allows external traffic from pods labelled app: acme-app 
3. allow-app-to-db.yaml only allows pods labelled as app: acme-app to connect pods that have the same label app: acme-db on port 5432 
After setting this policy it meant the db remained only accessible only within the app and isolated from everything else so nothing else could communicate with it.

-RBAC least privilege 
ServiceAccount in this case is acme-app-sa which is a set exclusive name for the app, the point of this is that acme-app-role grants only get list watch on pods and services but no delete and create and modify so no one can destroy or add unless needed . And Rolebinding would link the role to the ServiceAccount

I then also updated app-deployment.yaml to include the serviceAccountName for these rules so after this I restarted the pods and yet again the Hello message showed kubectl describe pod proved the service account was used 

-Prometheus + Grafana Monitoring
I first installed the Prometheus stack using helm 
(helm repo add prometheus-community https://prometheus-community.github.io/helm-charts/
helm install monitoring prometheus-community/kube-prometheus-stack --namespace monitoring) 
and then I waited for all the pods to start running which took about 4 minutes and then I got the admin password via this command ( kubectl get secret -n monitoring monitoring-grafana -o jsonpath="{.data.admin-password}" | base64 -- decode) after this I portforwarded granfana with this command ( kubectl port-forward -n monitoring service/monitoring-grafana 3000:80)  after that the dashboard actually showed nothing and just didn’t work as it said no data so due to this I had to make a new data source with the URL http://monitoring-kube-prometheus-prometheus.monitoring:9090 which took me a while and then after that I had to research indepth about building a custom panel with a set query in this case I switched it to code mode instead of build mode and set the query as 
(  container_cpu_usage_seconds_total{namespace="default"}    ) which then showed the CPU usage for acme-app and acme-db pods which helped . After this I took screenshots of the query and panel which are needed in appendix c to show that it was working which I will reference in these files 

" \app\screenshots\practical screenshots\actual data promotehus.png"
" \app\screenshots\practical screenshots\promethusquery.png"

" \app\screenshots\practical screenshots\dashboard 1.png"
" \app\screenshots\practical screenshots\dashboard 2.png"











## Week 5 advanced architecture ( with serverless and edge computing) 

OpenFaaS which is Serverless 

1.  first I installed OpenFaaS using helm
2.  then portforwarded the gateway using (kubectl port-forward -n openfaas svc/gateway 8080:8080) 
3. Then I got the admin password from basic_auth secret that I could use later
4. after that I installed the faas-cli from github 
5. then I logged in faas-cli login --gateway http://127.0.0.1:8080 --password <password>
6. then I deployed it as a sample function just to check it worked from the store using ( faas-cli store deploy figlet --gateway http://127.0.0.1:8080)
7. checked it was working by echo "Serverless works" | faas-cli invoke figlet --gateway http://127.0.0.1:8080 to get the ascii confirmation message / art

Screenshots of this 
"app\screenshots\practical screenshots\faas works.png"
“app\screenshots\practical screenshots\open faas.png"

A note on serverless is that most legacy / traditional services waste a lot of resources where as openfaas doesn’t when its not being used it just simply wont use / waste any resources which is matching the OpEx model that is super ideal for this as it doesn’t matter if the workload isn’t predictable or if its up and down it can just scale to fit which is amazing 

K3s edge simulation 

I ran a lightweight K3s cluster in the container using 
( docker run -d --name k3s-edge -p 8081:80 -p 6443:6443 --privileged rancher/k3s:latest server)

And then I extracted the kubeconfig using
(docker exec k3s-edge cat /etc/rancher/k3s/k3s.yaml > edge-kubeconfig.yaml)

after that I setup / build / deployed nginx using  and then pushed it out a NodePort service
(kubectl --kubeconfig edge-kubeconfig.yaml create deployment edge-app --image=nginx:alpine)

Then I accessed the edge service using the port that was mapped out already in this case to http://localhost:8081 and then I could see the nginx welcome page which meant it worked well as can be seen in " app\screenshots\practical screenshots\welcome to nginx.png"

















A note on edge computing is that edge computing will always help reduce latency and bandwidth as it moves the data and the computer closer , k3s is good for this as low  resource devices e.g. IOT based gateways etc can still run , this shows that a lightweight service can be ran on the edge while still being managed with Kubernetes 

The biggest challenge for me during this was the PostgreSQL 18+ as it wouldn’t work I had to then research and learn how to pin container image versions while building  and test fixes and improvements in a staging environment rather than pushing it and figuring out it doesn’t work, another problem I had was with the granfana which showed no data which made me then work around the Prometheus datasource url and then have to build my own panel and dashboard which took time , next time I will likely check the raw data first on Prometheus than anything else as I initially belived it was a problem with docker less so than a problem with the Prometheus so next time id check that first. 

This project was interesting and gave me a very good understanding of cloud based technology in this case Docker, Kubernets , monitoring software, serverless, edge computing and security policies that I implemented. The architecture I built in this case was built around the ACME business case example that we had , I did it this way so its scaleable and resilient and even then doesn’t waste resources ( replicas, healthchecks and restart policies and resource limits that can be scaled up and down) 

All screenshots referenced and used / additional ones 

" \screenshots\practical screenshots\actual data promotehus.png"
" \app\screenshots\practical screenshots\faas works.png"
" \app\screenshots\practical screenshots\open faas.png"
" \app\screenshots\practical screenshots\promethusquery.png"
" \app\screenshots\practical screenshots\dashboard 1.png"
" \app\screenshots\practical screenshots\dashboard 2.png"
"\dapp\screenshots\practical screenshots\welcome to nginx.png"
