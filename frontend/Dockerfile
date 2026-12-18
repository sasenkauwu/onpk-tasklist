# TaskList frontend (webove rozhranie + proxy na /api)

# Oficialny Node.js image. Alpine = maly Linux, konkretna hlavna verzia namiesto latest.
FROM node:24-alpine

# Priecinok v kontajneri, v ktorom sa vykonaju vsetky dalsie kroky.
WORKDIR /app

# 1. najprv IBA zoznam zavislosti. Kym sa nezmeni, Docker pouzije vrstvu z cache
#    a balicky pri zmene kodu neinstaluje znova.
COPY package.json package-lock.json ./

# 2. npm ci = instalacia presne podla package-lock.json, --omit=dev = iba produkcne balicky.
RUN npm ci --omit=dev && npm cache clean --force

# 3. az potom zdrojovy kod, ktory sa meni najcastejsie.
COPY server.js ./
COPY public ./public

# Aplikacia nebezi ako root. 1000 je pouzivatel "node" z oficialneho image.
# Cislo namiesto mena, aby ho Kubernetes vedel overit cez runAsNonRoot.
USER 1000

# Dokumentuje port, na ktorom aplikacia pocuva.
EXPOSE 3000

# Prikaz, ktory sa spusti pri starte kontajnera.
CMD ["node", "server.js"]
