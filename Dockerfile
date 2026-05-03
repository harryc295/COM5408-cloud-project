# ---- base setup ---
# use a small version of node.js for better security and smaller base 
# I will be using slim as its a good mix of size as well as having the tools needed 

FROM node:22-slim AS base
WORKDIR /app

# ---- dependencies ---
# to install dependencies needed for this
# it uses docker layer caching to make building faster and efficient
FROM base AS deps
# copy only the dependency manifest files that would be needed first 
COPY package*.json ./

# install all needed dependencies e.g. including dev ones needed such as nodemon
# npm cli is very fast and probably more ideal for automated services / environments such as docker
RUN npm ci

# ---- builder stage ---
# this is a placeholder for now e.g. for typescript or just for assets for more complicated apps etc
FROM deps AS builder
# if my app had a build step e.g. 'npm run build' youd run it here
# for this im going to use it to copy the source code
COPY . .

# ---- production stage ---
# this is the image that will actually work / run
FROM base AS production
# this will make a decicated non root user ( which is best for security and is important)
RUN addgroup --system --gid 1001 nodejs && \
    adduser --system --uid 1001 nodejs

# you can only copy whats needed from the things before this 
# 1. production dependencies e.g. without dev ones 
COPY --from=deps --chown=nodejs:nodejs /app/node_modules ./node_modules
# 2. the rest of the application source code
COPY --chown=nodejs:nodejs . .

# switch user from root to now non root user
USER nodejs

# Tell docker to listen to container on port 8080
EXPOSE 8080

# define the command to run on application 
CMD ["node", "index.js"]