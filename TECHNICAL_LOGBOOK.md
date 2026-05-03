# Technical logbook for ACME project

**Harry Corcoran**
**Module** COM5408 Cloud technologies
**Date** 02/05/2026

## Week 1 - Baseline build and environment

## app analysis without using countainers

- I cloned the repo from `https://github.com/MAhmedSaeedi/app`

- I installed the dependencies using `npm install` which flagged 4 vulnerabilities (1 low, 1 moderate, 2 high) ill cover these later when running npm audit fix 

- started the app `node index.js` which then was listening on port 8080 

- checked its behaviour via local host :8080 which showed a blank screen with Hello on it

- checked how it worked e.g. in this case there was no database no write files and no memory data it just uses a get request which sends out Hello on each attempt I will likely need to add a database to this later for ACME data that can be scaleable


## Containerisation 

- the app works as intended but it doesn't actually do anything has no isolation no scalability and no persistence at all considering the fact it has no databse or no write or no memory etc. 

- containerising it via docker will allow for multiple things to be ran as well as intergrating a database and managing configuration via environment variables within docker 

- I need to make a dockerfile that uses the same source and then runs `npm install` and puts it out on port 8080
 
